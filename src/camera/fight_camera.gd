class_name FightCamera
extends Camera3D
## Side-view camera that frames both fighters and keeps the 2.5D plane readable.

@export var min_distance := 3.4
@export var max_distance := 8.0
@export var side_margin := 0.85
@export var follow_time := 0.22

var fighters: Array[Fighter] = []
var _focus := Vector3(0, 1.0, 0)
var _distance := 4.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	fov = 38.0
	near = 0.1
	far = 60.0
	current = true
	snap()


func snap() -> void:
	_update(1.0)


func _process(dt: float) -> void:
	# Frame in real time even during slow motion.
	var real_dt := dt / maxf(Engine.time_scale, 0.01)
	_update(1.0 - exp(-real_dt / follow_time))


func _update(blend: float) -> void:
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
	var aspect := size.x / maxf(size.y, 1.0)
	var half_tan := tan(deg_to_rad(fov) * 0.5)
	var width := hi.x - lo.x + side_margin * 2.0
	var wanted := clampf(maxf(width / (2.0 * half_tan * aspect), min_distance), min_distance, max_distance)
	_focus = _focus.lerp(Vector3((lo.x + hi.x) * 0.5, 0.98, 0.0), blend)
	_distance = lerpf(_distance, wanted, blend)
	global_position = _focus + Vector3(0, 0.32, _distance)
	look_at(_focus - Vector3(0, 0.08, 0))
