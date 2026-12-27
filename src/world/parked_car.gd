class_name ParkedCar
extends Node3D
## A small old hatchback left across the alley. It rocks when somebody lands on it; hard
## enough, and the window cracks and the alarm goes off. No make: it is nobody's car.

const LONG := 3.9
const HALF := 0.80
## Side view: along (tail to nose), up.
const BODY: Array[Vector2] = [Vector2(0.16, 0.22), Vector2(0.02, 0.36), Vector2(0.0, 0.80), Vector2(0.08, 0.93), Vector2(0.40, 1.39), Vector2(0.72, 1.46),
	Vector2(1.90, 1.45), Vector2(2.58, 1.00), Vector2(3.50, 0.88), Vector2(3.80, 0.74), Vector2(3.88, 0.42), Vector2(3.74, 0.22)]

var _rock := 0.0
var _age := 9.0
var _alarm := 0.0
var _blinkers: Array[MeshInstance3D] = []
var _cracks: Node3D
var _t := 0.0
var _shell: Node3D


func _ready() -> void:
	_shell = Node3D.new()
	add_child(_shell)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("7d3b32")
	paint.roughness = 0.34
	paint.metallic = 0.10
	var dark := MeshKit.matte(Color("111216"))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("141b26")
	glass.roughness = 0.08
	glass.metallic_specular = 0.9
	MeshKit.add(_shell, _extrude(BODY, 0.0), paint)
	# Glass: two windows on each side, one behind, one in front.
	for s: float in [-1.0, 1.0]:
		for pane: Array in [[Vector2(0.60, 0.97), Vector2(1.30, 0.97), Vector2(1.30, 1.36), Vector2(0.76, 1.36)], [Vector2(1.38, 0.97), Vector2(2.40, 0.97), Vector2(1.90, 1.35), Vector2(1.38, 1.36)]]:
			MeshKit.add(_shell, _pane(pane, s, 0.006), glass)
		for x: float in [0.44, 1.34, 2.46]:
			_part(Vector3(0.010, 0.62, 0.006), Vector3(x, 0.62, s * (HALF + 0.001)), dark)
		_part(Vector3(LONG - 0.7, 0.035, 0.012), Vector3(LONG * 0.5, 0.56, s * (HALF + 0.004)), dark)
		_part(Vector3(0.15, 0.028, 0.022), Vector3(1.50, 0.86, s * (HALF + 0.010)), dark)
		_part(Vector3(0.13, 0.10, 0.07), Vector3(2.34, 1.02, s * (HALF - 0.01)), dark)
		for x: float in [0.72, 3.12]:
			MeshKit.add(self, MeshKit.cylinder(0.345, 0.345, 0.02, 24), dark, Vector3(x, 0.33, s * (HALF - 0.008)), Vector3(90, 0, 0))
			MeshKit.add(self, MeshKit.cylinder(0.29, 0.29, 0.19, 24), MeshKit.matte(Color("1b1b1d")), Vector3(x, 0.29, s * (HALF - 0.09)), Vector3(90, 0, 0))
			MeshKit.add(self, MeshKit.cylinder(0.17, 0.17, 0.20, 12), MeshKit.matte(Color("8c8f94")), Vector3(x, 0.29, s * (HALF - 0.09)), Vector3(90, 0, 0))
		# Lamps: red behind, white in front, and the four that blink.
		_part(Vector3(0.05, 0.20, 0.20), Vector3(0.005, 0.74, s * 0.66), MeshKit.glow(Color("8f1512"), 0.9))
		_part(Vector3(0.10, 0.14, 0.26), Vector3(3.80, 0.68, s * 0.60), MeshKit.matte(Color("cfd3d6")))
		for x: float in [-0.012, 3.84]:
			var lamp := _part(Vector3(0.06, 0.07, 0.17), Vector3(x, 0.59 if x < 1.0 else 0.55, s * 0.67), MeshKit.glow(Color("ff9a2a"), 2.4))
			lamp.visible = false
			_blinkers.append(lamp)
	var back := MeshKit.add(_shell, MeshKit.box(Vector3(0.012, 0.50, 1.08)), glass, Vector3(0.225, 1.165, 0))
	back.rotation.z = -0.608
	var front := MeshKit.add(_shell, MeshKit.box(Vector3(0.012, 0.70, 1.12)), glass, Vector3(2.255, 1.225, 0))
	front.rotation.z = 0.985
	_part(Vector3(0.10, 0.15, 1.56), Vector3(0.0, 0.40, 0), dark)
	_part(Vector3(0.10, 0.16, 1.56), Vector3(3.86, 0.38, 0), dark)
	_part(Vector3(0.012, 0.11, 0.46), Vector3(-0.055, 0.42, 0), MeshKit.matte(Color("d8d6cc")))
	var plate := Label3D.new()
	plate.text = "PF 025"
	plate.font = Style.display_font()
	plate.font_size = 64
	plate.outline_size = 0
	plate.pixel_size = 0.0014
	plate.modulate = Color("20222a")
	plate.position = Vector3(-0.063, 0.42, 0)
	plate.rotation_degrees.y = -90
	_shell.add_child(plate)
	_crack()


func _part(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	return MeshKit.add(_shell, MeshKit.box(size), material, at)


## The cabin is narrower than the doors.
static func _wide(y: float) -> float:
	return HALF - 0.17 * smoothstep(0.90, 1.46, y) - 0.05 * smoothstep(0.45, 0.20, y)


static func _extrude(outline: Array[Vector2], grow: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var tris := Geometry2D.triangulate_polygon(PackedVector2Array(outline))
	for s: float in [-1.0, 1.0]:
		for i in range(0, tris.size(), 3):
			var t := [outline[tris[i]], outline[tris[i + 1]], outline[tris[i + 2]]]
			var area: float = (t[1] - t[0]).cross(t[2] - t[0])
			if area * s > 0.0:
				t.reverse()
			for p: Vector2 in t:
				st.add_vertex(Vector3(p.x, p.y, s * (_wide(p.y) + grow)))
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var q := [Vector3(a.x, a.y, -_wide(a.y)), Vector3(b.x, b.y, -_wide(b.y)), Vector3(b.x, b.y, _wide(b.y)), Vector3(a.x, a.y, _wide(a.y))]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(q[k])
	st.generate_normals()
	return st.commit()


static func _pane(corners: Array, s: float, out: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in ([0, 1, 2, 0, 2, 3] if s < 0.0 else [0, 2, 1, 0, 3, 2]):
		var p: Vector2 = corners[k]
		st.add_vertex(Vector3(p.x, p.y, s * (_wide(p.y) + out)))
	st.generate_normals()
	return st.commit()


## A star of white lines on the window that takes the blow.
func _crack() -> void:
	_cracks = Node3D.new()
	_shell.add_child(_cracks)
	var white := MeshKit.glow(Color("aebccb"), 0.7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var c := Vector2(1.72, 1.13)
	for i in 13:
		var a := TAU * i / 13.0 + rng.randf_range(-0.15, 0.15)
		var from := c
		for k in 3:
			var to := from + Vector2.from_angle(a + rng.randf_range(-0.35, 0.35)) * rng.randf_range(0.05, 0.10)
			to.x = clampf(to.x, 1.40, 2.26)
			to.y = clampf(to.y, 0.99, 1.33)
			var mid := (from + to) * 0.5
			var line := MeshKit.add(_cracks, MeshKit.box(Vector3(maxf(from.distance_to(to), 0.004), 0.0035, 0.002)), white, Vector3(mid.x, mid.y, -(_wide(mid.y) + 0.012)))
			line.rotation.z = (to - from).angle()
			line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			from = to
	_cracks.visible = false


func struck(power: float) -> bool:
	_rock = maxf(power, 0.25)
	_age = 0.0
	if power > 0.45:
		_cracks.visible = true
		if _alarm <= 0.0:
			_alarm = 5.0
			return true
	return false


func _process(dt: float) -> void:
	_t += dt
	if _age < 2.5:
		_age += dt
		_shell.rotation.x = 0.055 * _rock * sin(_age * 15.0) * exp(-_age * 2.6)
		_shell.position.y = -0.03 * _rock * absf(sin(_age * 15.0)) * exp(-_age * 2.6)
	if _alarm > 0.0:
		_alarm -= dt
		var on := _alarm > 0.0 and fposmod(_t * 2.6, 1.0) < 0.5
		for lamp in _blinkers:
			lamp.visible = on
