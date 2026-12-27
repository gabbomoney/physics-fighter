class_name FightCamera
extends Camera3D
## Side-view camera that frames both fighters. Can also focus one of them (selection
## screen) or pull back (location screen), and shakes on heavy hits.

enum Shot { FIGHT, PORTRAIT, WIDE, DRESS, GYM }

@export var min_distance := 4.75
@export var max_distance := 9.0
@export var side_margin := 0.80
@export var follow_time := 0.20

var fighters: Array[Fighter] = []
var shot := Shot.FIGHT
var side_shift := 0.0           ## Metres the scene moves right, to clear menu text.
var panel := 0.0                ## DRESS: width of the menu on the left, canvas pixels.
var frame := Vector2(0.90, 3.95) ## DRESS: height looked at, distance.
var subject := 0                ## Fighter shown by PORTRAIT.
var _focus := Vector3(0, 1.0, 0)
var _eye := Vector3(0, 1.3, 4.0)
var drama := 0.0                ## 0..1: a man is down. The eye sinks and starts to circle.
var _drama := 0.0
var _push := 0.0                ## Short push toward a heavy blow.
var _push_at := Vector3.ZERO
var _shake := 0.0
var _kick := Vector3.ZERO         ## The blow, felt by whoever is watching: along it and back.
var _kick_v := Vector3.ZERO
var _t := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	fov = 30.0                 # A longer lens and a low eye: cinema, not security camera.
	near = 0.1
	far = 60.0
	current = true
	snap()


func snap() -> void:
	_update(1.0)


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


## way: where the blow was going. In the direction of the fist, then back in place.
func kick(way: Vector3, amount: float) -> void:
	_kick_v += Vector3(way.x, way.y * 0.6, 0.0).limit_length(1.0) * amount * 26.0


## The camera leans into a heavy blow for a moment; the fight never stops.
func push_in(at: Vector3, amount: float) -> void:
	_push = maxf(_push, clampf(amount, 0.0, 1.0))
	_push_at = at


func _process(dt: float) -> void:
	# Frame in real time even during slow motion.
	var real_dt := minf(dt / maxf(Engine.time_scale, 0.01), 0.1)
	_t += real_dt
	_shake = move_toward(_shake, 0.0, real_dt * 0.28)
	_push = move_toward(_push, 0.0, real_dt * 1.9)
	if _kick != Vector3.ZERO or _kick_v != Vector3.ZERO:
		_kick_v += (-_kick * 420.0 - _kick_v * 26.0) * minf(real_dt, 0.033)
		_kick += _kick_v * minf(real_dt, 0.033)
		if _kick.length_squared() + _kick_v.length_squared() * 0.001 < 1e-8:
			_kick = Vector3.ZERO
			_kick_v = Vector3.ZERO
	_drama = move_toward(_drama, drama, real_dt * 0.8)
	_update(1.0 - exp(-real_dt / (follow_time if shot == Shot.FIGHT else 0.28)))


func _update(blend: float) -> void:
	var focus := _focus
	var eye := _eye
	match shot:
		Shot.FIGHT:
			var lo := Vector3(INF, INF, INF)
			var hi := -lo
			var tall := 1.0
			for f in fighters:
				tall = maxf(tall, f.profile.scale)
				for seg: int in [BodyProfile.Seg.PELVIS, BodyProfile.Seg.HEAD]:
					var p := f.rig.bodies[seg].get_global_transform_interpolated().origin
					lo = lo.min(p)
					hi = hi.max(p)
			if not lo.is_finite():
				return
			var size := get_viewport().get_visible_rect().size
			var half_width := tan(deg_to_rad(fov) * 0.5) * size.x / maxf(size.y, 1.0)
			var distance := clampf((hi.x - lo.x + side_margin * 2.0) / (2.0 * half_width), min_distance, max_distance) * (1.0 + 0.6 * maxf(tall - 1.05, 0.0))      # A giant keeps his head in the picture.
			var x := (lo.x + hi.x) * 0.5
			focus = Vector3(x, 1.02, 0.0)
			eye = Vector3(x * 0.96, 1.12, distance)
			if _drama > 0.0:
				var k := smoothstep(0.0, 1.0, _drama)
				var around := 0.42 * k * sin(_t * 0.45)
				eye = Vector3(x + sin(around) * distance * 0.9, lerpf(1.12, 0.45, k), cos(around) * distance * lerpf(1.0, 1.10, k))
				focus.y = lerpf(1.02, 0.93, k)
			if _push > 0.0:
				var k := smoothstep(0.0, 1.0, _push)
				focus = focus.lerp(_push_at, 0.42 * k)
				eye = eye.lerp(_push_at, 0.20 * k)
				blend = maxf(blend, 0.22)
		Shot.PORTRAIT:
			if subject < fighters.size():
				var p := fighters[subject].rig.bodies[BodyProfile.Seg.PELVIS].get_global_transform_interpolated().origin
				var toward := 1.0 if subject == 0 else -1.0
				focus = Vector3(p.x - toward * 0.62, 1.08, 0.0)
				eye = Vector3(p.x + toward * 1.45 + sin(_t * 0.4) * 0.12, 1.42, 3.5)
		Shot.DRESS:
			if subject < fighters.size():
				var p := fighters[subject].rig.bodies[BodyProfile.Seg.PELVIS].get_global_transform_interpolated().origin
				focus = Vector3(p.x, frame.x, 0.0)
				eye = Vector3(p.x, frame.x + 0.09 * frame.y, frame.y)
				side_shift = panel * 0.5 * Platform.metres_per_pixel
		Shot.GYM:
			var p := fighters[0].rig.bodies[BodyProfile.Seg.PELVIS].get_global_transform_interpolated().origin
			focus = Vector3(p.x, 0.98, 0.0)
			eye = Vector3(p.x + 2.8, 1.38, 4.0)
		Shot.WIDE:
			focus = Vector3(sin(_t * 0.25) * 0.35, 1.25, -0.8)
			eye = Vector3(sin(_t * 0.25) * 1.7, 1.75, 8.0)
	# Never on the other side of a wall.
	eye.x = clampf(eye.x, -Arena.limit + 0.45, Arena.limit - 0.45)
	h_offset = lerpf(h_offset, -side_shift, blend)
	_focus = _focus.lerp(focus, blend)
	_eye = _eye.lerp(eye, blend)
	var jolt := Vector3(sin(_t * 91.0), sin(_t * 77.0 + 1.3), 0.0) * _shake + _kick
	global_position = _eye + jolt
	Platform.metres_per_pixel = 2.0 * _eye.z * tan(deg_to_rad(fov) * 0.5) / maxf(get_viewport().get_visible_rect().size.y, 1.0)
	look_at(_focus + jolt * 0.4 + _kick * 0.5, Vector3(-_kick.x * 0.35, 1.0, 0.0))
