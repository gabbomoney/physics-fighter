class_name Dangle
extends Node3D
## Something soft that hangs from the body and lags behind it: braids, sash ends.
## A short verlet rope; purely visual, it never touches the physics of the fight.

const STEP := 1.0 / 90.0

var fighter: Fighter
var seg := 0
var root := Vector3.ZERO           ## In the bind pose of the body, metres.
var links := 7
var link := 0.055
var strands := 1
var spread := 0.0
var thick := Vector2(0.012, 0.012)
var color := Color.BLACK
var away := Vector3.ZERO           ## Rest direction added to gravity, body axes.
var stiffness := 0.0
var flat := false                  ## A strip of cloth instead of a braid.

var _p := PackedVector3Array()
var _q := PackedVector3Array()
var _mesh: MultiMesh
var _left := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	_mesh = MultiMesh.new()
	_mesh.transform_format = MultiMesh.TRANSFORM_3D
	var bead := CapsuleMesh.new()
	bead.radius = 0.5
	bead.height = 1.6
	bead.radial_segments = 6
	bead.rings = 2
	_mesh.mesh = bead
	if flat:
		var strip := BoxMesh.new()
		strip.size = Vector3(1.0, 1.45, 1.0)
		_mesh.mesh = strip
	_mesh.instance_count = strands * (links - 1)
	var node := MultiMeshInstance3D.new()
	node.multimesh = _mesh
	node.custom_aabb = AABB(Vector3(-12, -1, -6), Vector3(24, 6, 12))
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	node.material_override = m
	add_child(node)
	var at := _anchor()
	for i in links:
		_p.append(at + Vector3.DOWN * link * i)
	_q = _p.duplicate()


func _anchor() -> Vector3:
	return Honours.place(fighter.visual, seg) * (root * fighter.profile.scale - fighter.rig.segments[seg].center)


func _process(dt: float) -> void:
	var at := _anchor()
	if at.distance_to(_p[0]) > 1.0:            # Teleported: a new round.
		for i in links:
			_p[i] = at + Vector3.DOWN * link * i
		_q = _p.duplicate()
	_left = minf(_left + dt, 0.05)
	var pull := Vector3.DOWN * 9.0 + Honours.place(fighter.visual, seg).basis * away
	var body := Honours.place(fighter.visual, BodyProfile.Seg.CHEST)
	while _left >= STEP:
		_left -= STEP
		for i in range(1, links):
			var v := (_p[i] - _q[i]) * 0.945
			_q[i] = _p[i]
			_p[i] += v + pull * STEP * STEP
		_p[0] = at
		for pass_index in 4:
			for i in range(1, links):
				var d := _p[i] - _p[i - 1]
				var fix := d * (1.0 - link / maxf(d.length(), 1e-4))
				if i == 1:
					_p[i] -= fix
				else:
					_p[i] -= fix * 0.5
					_p[i - 1] += fix * 0.5
			_p[0] = at
			# Keep out of the chest.
			for i in range(1, links):
				var local := body.affine_inverse() * _p[i]
				var flat := Vector2(local.x, local.z)
				if absf(local.y) < 0.24 and flat.length() < 0.155:
					flat = (flat if flat.length() > 0.01 else Vector2(-1, 0)).normalized() * 0.155
					var out := body * Vector3(flat.x, local.y, flat.y)
					_q[i] += out - _p[i]          # Resting on the back adds no speed.
					_p[i] = out
	_draw()


func _draw() -> void:
	var k := 0
	for s in strands:
		var turn := TAU * s / strands
		for i in links - 1:
			var a := _p[i]
			var b := _p[i + 1]
			var y := (b - a)
			var length := maxf(y.length(), 0.001)
			y /= length
			var x := y.cross(Vector3.BACK)
			x = x.normalized() if x.length_squared() > 1e-5 else Vector3.RIGHT
			var z := x.cross(y)
			var open := spread * sin(PI * (i + 0.6) / links) if strands > 1 else 0.0
			var off := (x * cos(turn) + z * sin(turn)) * open
			var taper := 1.0 if flat else lerpf(1.0, 0.45, float(i) / links)
			_mesh.set_instance_transform(k, Transform3D(Basis(x * thick.x * taper, y * length * 0.80, z * thick.y * taper), (a + b) * 0.5 + off))
			k += 1
