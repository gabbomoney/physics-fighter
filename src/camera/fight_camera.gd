class_name FightCamera
extends Camera3D
## Side-view camera that frames both fighters. Can also focus one of them (selection
## screen) or pull back (location screen), and shakes on heavy hits.

enum Shot { FIGHT, PORTRAIT, WIDE, DRESS }

@export var min_distance := 3.65
@export var max_distance := 7.0
@export var side_margin := 0.80
@export var follow_time := 0.20

var fighters: Array[Fighter] = []
var shot := Shot.FIGHT
var side_shift := 0.0           ## Metres the scene moves right, to clear menu text.
var panel := 0.0                ## DRESS: width of the menu on the left, canvas pixels.
var frame := Vector2(0.90, 3.1) ## DRESS: height looked at, distance.
var subject := 0                ## Fighter shown by PORTRAIT.
var _focus := Vector3(0, 1.0, 0)
var _eye := Vector3(0, 1.3, 4.0)
var _shake := 0.0
var _t := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	fov = 38.0
	near = 0.1
	far = 60.0
	current = true
	snap()


func snap() -> void:
	_update(1.0)


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func _process(dt: float) -> void:
	# Frame in real time even during slow motion.
	var real_dt := minf(dt / maxf(Engine.time_scale, 0.01), 0.1)
	_t += real_dt
	_shake = move_toward(_shake, 0.0, real_dt * 0.28)
	_update(1.0 - exp(-real_dt / (follow_time if shot == Shot.FIGHT else 0.28)))


func _update(blend: float) -> void:
	var focus := _focus
	var eye := _eye
	match shot:
		Shot.FIGHT:
			var lo := Vector3(INF, INF, INF)
			var hi := -lo
			for f in fighters:
				for seg: int in [BodyProfile.Seg.PELVIS, BodyProfile.Seg.HEAD]:
					var p := f.rig.bodies[seg].get_global_transform_interpolated().origin
					lo = lo.min(p)
					hi = hi.max(p)
			if not lo.is_finite():
				return
			var size := get_viewport().get_visible_rect().size
			var half_width := tan(deg_to_rad(fov) * 0.5) * size.x / maxf(size.y, 1.0)
			var distance := clampf((hi.x - lo.x + side_margin * 2.0) / (2.0 * half_width), min_distance, max_distance)
			var x := (lo.x + hi.x) * 0.5
			focus = Vector3(x, 1.03, 0.0)
			eye = Vector3(x * 0.96, 1.46, distance)
		Shot.PORTRAIT:
			if subject < fighters.size():
				var p := fighters[subject].rig.bodies[BodyProfile.Seg.PELVIS].get_global_transform_interpolated().origin
				var toward := 1.0 if subject == 0 else -1.0
				focus = Vector3(p.x - toward * 0.62, 1.08, 0.0)
				eye = Vector3(p.x + toward * 1.15 + sin(_t * 0.4) * 0.12, 1.42, 2.75)
		Shot.DRESS:
			if subject < fighters.size():
				var p := fighters[subject].rig.bodies[BodyProfile.Seg.PELVIS].get_global_transform_interpolated().origin
				focus = Vector3(p.x, frame.x, 0.0)
				eye = Vector3(p.x, frame.x + 0.12 * frame.y, frame.y)
				side_shift = panel * 0.5 * Platform.metres_per_pixel
		Shot.WIDE:
			focus = Vector3(sin(_t * 0.25) * 0.35, 1.25, -0.8)
			eye = Vector3(sin(_t * 0.25) * 1.5, 1.9, 6.3)
	h_offset = lerpf(h_offset, -side_shift, blend)
	_focus = _focus.lerp(focus, blend)
	_eye = _eye.lerp(eye, blend)
	var jolt := Vector3(sin(_t * 91.0), sin(_t * 77.0 + 1.3), 0.0) * _shake
	global_position = _eye + jolt
	Platform.metres_per_pixel = 2.0 * _eye.z * tan(deg_to_rad(fov) * 0.5) / maxf(get_viewport().get_visible_rect().size.y, 1.0)
	look_at(_focus + jolt * 0.4)
