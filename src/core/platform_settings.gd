extends Node
## Autoload "Platform": device detection, safe area, physics quality, input scaling.

signal quality_applied(ticks: int)

## Physics rate per quality level. All controller gains are derived from the
## timestep, so behaviour stays close between levels; higher = crisper contacts.
const QUALITY_TICKS: Array[int] = [90, 120, 180]

var is_mobile := false
var show_touch_controls := false
## Metres on the fighting plane per canvas pixel. The camera keeps it up to date, so
## the fist covers on screen the same distance as the finger.
var metres_per_pixel := 0.0035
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
	if is_mobile:
		RenderingServer.directional_shadow_atlas_set_size(2048, true)      # From the first frame, for good.
	apply_quality()
	apply_gravity.call_deferred()


## Watches the real frame rate and gives up a little sharpness at a time, too little to be
## noticed. It never touches the physics, and never the light: in a browser a sun without
## shadows is drawn in another way, and the whole picture goes dark in the middle of a fight.
func _process(dt: float) -> void:
	if not is_mobile or get_tree().paused:
		return
	_watch += dt
	if _watch < 3.0:
		return
	_slow_time = _slow_time + dt if Engine.get_frames_per_second() < 46 else maxf(_slow_time - dt * 0.5, 0.0)
	if _slow_time > 1.5 and get_viewport().scaling_3d_scale > 0.62:
		_slow_time = 0.0
		get_viewport().scaling_3d_scale -= 0.04


## iPads present themselves as Macs, but no Mac has a touchscreen.
func _is_phone_browser() -> bool:
	return OS.has_feature("web_android") or OS.has_feature("web_ios") \
		or OS.has_feature("web_macos") and DisplayServer.is_touchscreen_available()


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


## Converts pointer motion (canvas pixels) into hand motion. Thumbs draw wide gestures,
## so the whole range of the arm is spread over roughly 220 pixels each way.
func canvas_to_hand_metres(canvas_delta: Vector2) -> Vector2:
	return canvas_delta * clampf(metres_per_pixel, 0.0031, 0.0037) * 0.76 * Tuning.arm_sensitivity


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
