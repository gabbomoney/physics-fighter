class_name DebugOverlay
extends MeshInstance3D
## World-space debug lines drawn on top of everything. Each layer can be toggled.

const Seg := BodyProfile.Seg

var fighters: Array[Fighter] = []
var tracker: ImpactTracker
var show_shapes := false
var show_joints := false
var show_balance := false
var show_targets := false
var show_forces := false
var _im := ImmediateMesh.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mesh = _im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 20, 40))
	material_override = _line_material()


static func _line_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.no_depth_test = true
	m.render_priority = 10
	return m


func _process(_dt: float) -> void:
	_im.clear_surfaces()
	if not (show_shapes or show_joints or show_balance or show_targets or show_forces):
		return
	_im.surface_begin(Mesh.PRIMITIVE_LINES)
	# Degenerate line keeps the surface valid when nothing else is drawn.
	_line(Vector3.ZERO, Vector3.ZERO, Color.BLACK)
	for f in fighters:
		if show_shapes: _draw_shapes(f)
		if show_joints: _draw_joints(f)
		if show_balance: _draw_balance(f)
		if show_targets: _draw_targets(f)
		if show_forces: _draw_forces(f)
	if show_forces and tracker and tracker.last_hit:
		var h := tracker.last_hit
		_cross(h.point, 0.05, Color.RED)
		_line(h.point, h.point + h.normal * clampf(h.impulse * 0.03, 0.05, 1.0), Color.RED)
	_im.surface_end()


func _draw_joints(f: Fighter) -> void:
	for s in range(1, Seg.COUNT):
		var p := f.rig.joint_position(s)
		_line(p, f.rig.pos[f.rig.joint_defs[s].parent], Color(1, 0.85, 0.3))
		_line(p, f.rig.pos[s], Color(1, 0.85, 0.3))
		var b := f.rig.rot[s]
		_line(p, p + b.x * 0.05, Color.RED)
		_line(p, p + b.y * 0.05, Color.GREEN)
		_line(p, p + b.z * 0.05, Color.DODGER_BLUE)


func _draw_balance(f: Fighter) -> void:
	var com := f.rig.com
	_cross(com, 0.07, Color.WHITE)
	_line(com, Vector3(com.x, 0.01, com.z), Color(1, 1, 1, 0.6))
	for s in Seg.COUNT:
		_cross(f.rig.pos[s], 0.018, Color(0.8, 0.8, 0.8))
	var pts := f.balance.support_corners()
	if pts.size() >= 3:
		var hull := Geometry2D.convex_hull(pts)
		for i in hull.size() - 1:
			_line(Vector3(hull[i].x, 0.012, hull[i].y), Vector3(hull[i + 1].x, 0.012, hull[i + 1].y), Color.LIME_GREEN)
	_cross(f.balance.cop + Vector3.UP * 0.012, 0.05, Color.CYAN)
	_cross(f.balance.capture_point + Vector3.UP * 0.012, 0.05,
		Color.LIME_GREEN if f.balance.capture_offset < 0.02 else Color.ORANGE_RED)
	for side in 2:
		_cross(f.steps.ideal[side] + Vector3.UP * 0.01, 0.03, Color.MAGENTA)


func _draw_targets(f: Fighter) -> void:
	for side in 2:
		var hand := f.rig.pos[Seg.HAND_L + side * 3]
		var c := Color(0.3, 0.8, 1.0) if side == 0 else Color(1.0, 0.5, 0.2)
		_cross(f.arms.hand_target[side], 0.06, c)
		_line(hand, f.arms.hand_target[side], c)
		_line(hand, hand + f.rig.vel[Seg.HAND_L + side * 3] * 0.05, Color.YELLOW)


func _draw_forces(f: Fighter) -> void:
	var g := f.balance.ground_force
	if g.length_squared() > 1.0:
		_line(f.balance.cop, f.balance.cop + g * 0.001, Color.CYAN)


func _line(a: Vector3, b: Vector3, c: Color) -> void:
	_im.surface_set_color(c)
	_im.surface_add_vertex(a)
	_im.surface_set_color(c)
	_im.surface_add_vertex(b)


func _cross(p: Vector3, r: float, c: Color) -> void:
	_line(p - Vector3.RIGHT * r, p + Vector3.RIGHT * r, c)
	_line(p - Vector3.UP * r, p + Vector3.UP * r, c)
	_line(p - Vector3.BACK * r, p + Vector3.BACK * r, c)


## Wireframe of the real collision shape at its simulated pose.
func _draw_shapes(f: Fighter) -> void:
	var c := Color(0.3, 1.0, 0.8)
	for i in Seg.COUNT:
		var t := Transform3D(f.rig.rot[i], f.rig.pos[i])
		var shape := f.rig.segments[i].shape
		if shape is BoxShape3D:
			var h: Vector3 = shape.size * 0.5
			for a: float in [-1.0, 1.0]:
				for b: float in [-1.0, 1.0]:
					_line(t * Vector3(-h.x, a * h.y, b * h.z), t * Vector3(h.x, a * h.y, b * h.z), c)
					_line(t * Vector3(a * h.x, -h.y, b * h.z), t * Vector3(a * h.x, h.y, b * h.z), c)
					_line(t * Vector3(a * h.x, b * h.y, -h.z), t * Vector3(a * h.x, b * h.y, h.z), c)
			continue
		var r: float = shape.radius
		var half: float = shape.height * 0.5 - r if shape is CapsuleShape3D else 0.0
		var up := Vector3(0, half, 0)
		for k in 16:
			var a := TAU * k / 16.0
			var b := TAU * (k + 1) / 16.0
			for y: float in [-half, half] if half > 0.0 else [0.0]:
				_line(t * Vector3(cos(a) * r, y, sin(a) * r), t * Vector3(cos(b) * r, y, sin(b) * r), c)
			var shift := up if k < 8 else -up
			_line(t * (Vector3(cos(a) * r, sin(a) * r, 0) + shift), t * (Vector3(cos(b) * r, sin(b) * r, 0) + shift), c)
			_line(t * (Vector3(0, sin(a) * r, cos(a) * r) + shift), t * (Vector3(0, sin(b) * r, cos(b) * r) + shift), c)
		for side: Vector3 in [Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, 0, r), Vector3(0, 0, -r)]:
			_line(t * (side - up), t * (side + up), c)
