extends Node
## Autoload "Platform": device detection, safe area, physics quality, input scaling.

signal quality_applied(ticks: int)

## Physics rate per quality level. All controller gains are derived from the
## timestep, so behaviour stays close between levels; higher = crisper contacts.
const QUALITY_TICKS: Array[int] = [90, 120, 180]
## Finger travel (cm) that maps to one metre of hand travel at sensitivity 1.
const FINGER_CM_PER_METRE := 3.8

var is_mobile := false
var show_touch_controls := false
var shadows := true               ## Dropped automatically when the frame rate suffers.
var _slow_time := 0.0
var _watch := 0.0


func _ready() -> void:
	is_mobile = OS.has_feature("mobile") or _is_phone_browser()
	show_touch_controls = is_mobile or DisplayServer.is_touchscreen_available()
	# Every pointer sample is delivered as it arrives instead of once per frame.
	Input.use_accumulated_input = false
	Tuning.changed.connect(_on_tuning_changed)
	if is_mobile:
		DisplayServer.screen_set_keep_on(true)
	if OS.has_feature("web") and is_mobile:
		# WebAssembly on one thread is several times slower than a native build.
		Tuning.physics_quality = 0.0
	apply_quality()
	apply_gravity.call_deferred()


## Watches the real frame rate and gives up the expensive things first: shadows, then
## internal resolution. It never touches the physics.
func _process(dt: float) -> void:
	if not is_mobile or get_tree().paused:
		return
	_watch += dt
	if _watch < 3.0:
		return
	_slow_time = _slow_time + dt if Engine.get_frames_per_second() < 46 else maxf(_slow_time - dt * 0.5, 0.0)
	if _slow_time > 3.5:
		_slow_time = 0.0
		if shadows:
			shadows = false
			quality_applied.emit(Engine.physics_ticks_per_second)
		elif get_viewport().scaling_3d_scale > 0.65:
			get_viewport().scaling_3d_scale -= 0.15


## iPads present themselves as Macs, but no Mac has a touchscreen.
func _is_phone_browser() -> bool:
	return OS.has_feature("web_android") or OS.has_feature("web_ios") \
		or OS.has_feature("web_macos") and DisplayServer.is_touchscreen_available()


## Real pixels per inch. Browsers only expose the pixel ratio; phones are designed
## around 160 logical pixels per inch.
func _screen_dpi() -> float:
	if OS.has_feature("web"):
		return 160.0 * DisplayServer.screen_get_scale()
	return float(clampi(DisplayServer.screen_get_dpi(), 120, 640))


func _on_tuning_changed(param: StringName) -> void:
	match param:
		&"physics_quality": apply_quality()
		&"gravity": apply_gravity()
		&"time_scale": Engine.time_scale = Tuning.time_scale


func apply_quality() -> void:
	var level := clampi(roundi(Tuning.physics_quality), 0, 2)
	Engine.physics_ticks_per_second = QUALITY_TICKS[level]
	var viewport := get_viewport()
	if viewport:
		viewport.msaa_3d = Viewport.MSAA_DISABLED if level == 0 else Viewport.MSAA_2X
		viewport.scaling_3d_scale = 0.9 if level == 0 and is_mobile else 1.0
	quality_applied.emit(QUALITY_TICKS[level])


func apply_gravity() -> void:
	var space := get_viewport().find_world_3d().space
	PhysicsServer3D.area_set_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY, Tuning.gravity)


## Converts a displacement in viewport (canvas) pixels into metres of hand travel.
## On phones/tablets it uses the real screen density so the gesture has the same
## physical size on every device; on desktop it uses a fraction of window height.
func canvas_to_hand_metres(canvas_delta: Vector2) -> Vector2:
	var canvas_height := get_viewport().get_visible_rect().size.y
	var metres_per_px := 1.35 / canvas_height
	if is_mobile:
		var dpi := _screen_dpi()
		var device_px := canvas_delta * (float(DisplayServer.window_get_size().y) / canvas_height)
		return device_px / dpi * 2.54 / FINGER_CM_PER_METRE * Tuning.arm_sensitivity
	return canvas_delta * metres_per_px * Tuning.arm_sensitivity


## Safe area (notch, rounded corners, home bar) in canvas coordinates.
func safe_rect() -> Rect2:
	var full := get_viewport().get_visible_rect()
	# In a browser the page itself is already laid out inside the safe area.
	if not is_mobile or OS.has_feature("web"):
		return full
	var window := Vector2(DisplayServer.window_get_size())
	if window.x <= 0.0 or window.y <= 0.0:
		return full
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var to_canvas := full.size / window
	return Rect2(safe.position * to_canvas, safe.size * to_canvas).intersection(full)
