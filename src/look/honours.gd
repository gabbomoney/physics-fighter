class_name Honours
extends RefCounted
## What a man has won and everybody can see: crown on the head, cloak on the shoulders.
## Neither touches the physics of the fight.

const Seg := BodyProfile.Seg
const GOLD := Color("d8a531")


static func wear(v: BodyVisual) -> void:
	if v.build.crown > 0:
		var c := Crown.new()
		c.v = v
		v.add_child(c)
	if v.build.cloak > 0:
		var k := Cloak.new()
		k.v = v
		v.add_child(k)


## Where a part of the body is drawn: the menus turn the figure, not the ragdoll.
static func place(v: BodyVisual, seg: int) -> Transform3D:
	return v.transform * v.fighter.rig.bodies[seg].get_global_transform_interpolated()


static func _gold() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = GOLD
	m.metallic = 0.45
	m.roughness = 0.34
	m.emission_enabled = true
	m.emission = GOLD * 0.16
	return m


## A laurel, green and then gold, and at the very end the rays of the sun. Also used for the statue.
static func crown_mesh(kind: int, room := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	var rx := 0.114 + room
	var rz := 0.094 + room
	var add := func(mesh: Mesh, at: Transform3D) -> void: st.append_from(mesh, 0, at)
	if kind == 3:
		add.call(MeshKit.loft([[-0.014, rx, rz], [0.016, rx + 0.002, rz + 0.002]], 2.0, 28), Transform3D.IDENTITY)
		var ray := MeshKit.loft([[0.0, 0.012, 0.0045], [0.055, 0.0075, 0.0035], [0.115, 0.0008, 0.0008]], 2.0, 6)
		for i in 13:
			var a := lerpf(-2.45, 2.45, i / 12.0)
			var out := Vector3(cos(a), 0, sin(a))
			var up := (Vector3.UP + out * 0.42).normalized()
			var side := up.cross(out).normalized()
			add.call(ray, Transform3D(Basis(side, up, side.cross(up)).scaled_local(Vector3.ONE * lerpf(1.12, 0.72, absf(a) / 2.45)), Vector3(cos(a) * rx, 0.012, sin(a) * rz)))
		return st.commit()
	var leaf := MeshKit.loft([[0.0, 0.002, 0.001], [0.014, 0.0095, 0.0028], [0.030, 0.0085, 0.0026], [0.050, 0.0006, 0.0006]], 2.0, 6)
	for s: float in [-1.0, 1.0]:
		for i in 13:
			var a := s * lerpf(2.95, 0.22, i / 12.0)          # From the nape to the forehead, open in front.
			var out := Vector3(cos(a), 0, sin(a))
			var ahead := Vector3(sin(a), 0, -cos(a)) * s
			for row: float in [-1.0, 1.0]:
				var up := (ahead + Vector3.UP * row * 0.42 + out * 0.34).normalized()
				var side := up.cross(out).normalized()
				add.call(leaf, Transform3D(Basis(side, up, side.cross(up)), Vector3(cos(a) * rx, row * 0.006, sin(a) * rz)))
	return st.commit()


class Crown extends Node3D:
	var v: BodyVisual

	func _ready() -> void:
		top_level = true
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var hair: StringName = Build.HAIRS[v.build.hair]
		var room: float = {&"riccio": 0.016, &"mosso": 0.010, &"rasato": -0.004, &"calvo": -0.007, &"cresta": -0.003}.get(hair, 0.003)
		var paint: Material = Honours._gold() if v.build.crown > 1 else MeshKit.matte(Color("5d7a2e"))
		MeshKit.add(self, Honours.crown_mesh(v.build.crown, room), paint, Vector3(-0.004, 0.055, 0), Vector3(0, 0, 7))
		_process(0.0)

	func _process(_dt: float) -> void:
		var s := v.fighter.profile.scale
		var at := Honours.place(v, Seg.HEAD)
		var seat := Vector3(0.0, BodyMesh.HEAD_Y * s - v.fighter.rig.segments[Seg.HEAD].center.y, 0.0)
		global_transform = at * Transform3D(Basis.from_scale(Vector3.ONE * s * (1.0 + 0.30 * v.build.head)), Vector3(0, seat.y, 0))


## A sheet hung from the shoulders: a small grid of points that keep their distance.
class Cloak extends MeshInstance3D:
	const WIDE := 5
	const TALL := 8
	const STEP := 1.0 / 40.0           ## Drawn in between, so it never looks jerky.
	const LONG := 1.10
	const COLORS := [[Color("8c1a18"), Color("5e0f10")], [Color("4b1748"), Color("d8a531")], [Color("e9e2d2"), Color("d8a531")]]
	var v: BodyVisual
	var _p := PackedVector3Array()
	var _q := PackedVector3Array()
	var _before := PackedVector3Array()      ## Where it was a step ago.
	var _shown := PackedVector3Array()
	var _normals := PackedVector3Array()
	var _arrays := []
	var _left := 0.0
	var _sheet := ArrayMesh.new()
	var _index := PackedInt32Array()
	var _uv := PackedVector2Array()
	var _pins: MeshInstance3D
	var _balls := []                 ## [from, to, radius] of what it rests on.

	func _ready() -> void:
		top_level = true
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		custom_aabb = AABB(Vector3(-12, -1, -6), Vector3(24, 6, 12))
		mesh = _sheet
		var look: Array = COLORS[v.build.cloak - 1]
		var m := StandardMaterial3D.new()
		m.albedo_texture = _cloth(look[0], look[1])
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.95
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		material_override = m
		for y in TALL:
			for x in WIDE:
				_uv.append(Vector2(float(x) / (WIDE - 1), float(y) / (TALL - 1)))
				if x < WIDE - 1 and y < TALL - 1:
					var i := y * WIDE + x
					_index.append_array([i, i + 1, i + WIDE, i + 1, i + WIDE + 1, i + WIDE])
		_pins = MeshInstance3D.new()
		_pins.top_level = true
		var st := SurfaceTool.new()
		for s: float in [-1.0, 1.0]:
			st.append_from(MeshKit.blob(0.027, 0.027, 0.012, 12, 6), 0, Transform3D(Basis(Vector3.UP, -PI * 0.5 + s * 0.9), Vector3(0.062, 1.512 + 0.008 * v.build.muscle, s * 0.150)))
		_pins.mesh = st.commit()
		_pins.material_override = Honours._gold()
		add_child(_pins)
		_rest()
		_process(0.0)

	## The hem on the shoulders: from one collarbone, behind the neck, to the other.
	func _pin(x: int, chest: Transform3D) -> Vector3:
		var s := v.fighter.profile.scale
		var a := lerpf(-1.0, 1.0, x / (WIDE - 1.0))
		var q := Vector3(lerpf(-0.142 - 0.018 * v.build.muscle, 0.045, pow(absf(a), 2.4)), 1.492 + 0.030 * a * a + 0.012 * v.build.muscle, a * 0.168)
		return chest * (q * s - v.fighter.rig.segments[Seg.CHEST].center)

	func _rest() -> void:
		var chest := Honours.place(v, Seg.CHEST)
		var back := -chest.basis.x
		_p.clear()
		for y in TALL:
			for x in WIDE:
				_p.append(_pin(x, chest) + Vector3.DOWN * _link() * y + back * 0.03 * y)
		_q = _p.duplicate()
		_before = _p.duplicate()
		_shown = _p.duplicate()

	func _link() -> float:
		return LONG * v.fighter.profile.scale / (TALL - 1)

	func _process(dt: float) -> void:
		var chest := Honours.place(v, Seg.CHEST)
		var s := v.fighter.profile.scale
		if _pin(2, chest).distance_to(_p[2]) > 0.8:
			_rest()
		_left = minf(_left + dt, 0.05)
		if _left >= STEP:
			var hip := Honours.place(v, Seg.PELVIS)
			_balls = [[chest * Vector3(0.005, 0.10 * s, 0), hip.origin + chest.basis.y * -0.04, (0.158 + 0.03 * v.build.muscle + 0.05 * v.build.fat) * s, 0.055 * s]]
			for side in 2:
				var thigh := Honours.place(v, Seg.THIGH_L + side * 3)
				_balls.append([thigh * Vector3(0, 0.16 * s, 0), thigh * Vector3(0, -0.20 * s, 0), 0.142 * s, 0.0])
		while _left >= STEP:
			_left -= STEP
			_before = _p.duplicate()
			_step(chest)
		var part := _left / STEP
		for i in _p.size():
			_shown[i] = _before[i].lerp(_p[i], part) if i >= WIDE else _pin(i, chest)
		_pins.global_transform = chest * Transform3D(Basis.from_scale(Vector3.ONE * s), -v.fighter.rig.segments[Seg.CHEST].center)
		_draw_sheet()

	func _step(chest: Transform3D) -> void:
		var link := _link()
		var side := absf(_pin(0, chest).distance_to(_pin(WIDE - 1, chest))) / (WIDE - 1) * 1.22
		var wide_z := chest.basis.z.normalized()
		for i in range(WIDE, _p.size()):
			var move := (_p[i] - _q[i]) * 0.935
			_q[i] = _p[i]
			_p[i] += move + Vector3.DOWN * 9.0 * STEP * STEP
		for x in WIDE:
			_p[x] = _pin(x, chest)
		for turn in 2:
			for y in range(1, TALL):
				for x in WIDE:
					var i := y * WIDE + x
					var d := _p[i] - _p[i - WIDE]
					var fix := d * (1.0 - link / maxf(d.length(), 1e-4))
					if y == 1:
						_p[i] -= fix
					else:
						_p[i] -= fix * 0.5
						_p[i - WIDE] += fix * 0.5
					if x > 0:
						var e := _p[i] - _p[i - 1]
						var far := e.length()
						var want := side * (1.0 + 0.045 * y)
						if far > want or far < want * 0.62:          # It folds, it does not stretch.
							var keep := e * (1.0 - clampf(far, want * 0.62, want) / maxf(far, 1e-4)) * 0.5
							_p[i] -= keep
							_p[i - 1] += keep
			for i in range(WIDE, _p.size()):
				var at := _p[i]
				for b: Array in _balls:
					var axis: Vector3 = b[1] - b[0]
					var t := clampf((at - b[0]).dot(axis) / maxf(axis.length_squared(), 1e-5), 0.0, 1.0)
					var out: Vector3 = at - (b[0] + axis * t)
					var flat: Vector3 = out - wide_z * out.dot(wide_z) * (b[3] / b[2])      # The trunk is wider than deep.
					var reach: float = flat.length()
					if reach < b[2]:
						at += (flat / reach if reach > 0.004 else -chest.basis.x) * (b[2] - reach)
						_q[i] = _q[i].lerp(at, 0.35)
				if at.y < 0.012:
					at.y = 0.012
					_q[i] = _q[i].lerp(at, 0.5)
				_p[i] = at

	func _draw_sheet() -> void:
		if _arrays.is_empty():
			_arrays.resize(Mesh.ARRAY_MAX)
			_normals.resize(_p.size())
			_arrays[Mesh.ARRAY_TEX_UV] = _uv
			_arrays[Mesh.ARRAY_INDEX] = _index
		for y in TALL:
			for x in WIDE:
				var i := y * WIDE + x
				var dx := _shown[i + (1 if x < WIDE - 1 else 0)] - _shown[i - (1 if x > 0 else 0)]
				var dy := _shown[i + (WIDE if y < TALL - 1 else 0)] - _shown[i - (WIDE if y > 0 else 0)]
				_normals[i] = dy.cross(dx).normalized()
		_arrays[Mesh.ARRAY_VERTEX] = _shown
		_arrays[Mesh.ARRAY_NORMAL] = _normals
		_sheet.clear_surfaces()
		_sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays)

	static var _cloths := {}

	static func _cloth(color: Color, hem: Color) -> ImageTexture:
		var key := color.to_html()
		if not _cloths.has(key):
			var img := Image.create(64, 96, false, Image.FORMAT_RGB8)
			for y in 96:
				for x in 64:
					var u := (x + 0.5) / 64.0
					var w := (y + 0.5) / 96.0
					var fold := 0.86 + 0.14 * sin(u * 31.0 + sin(w * 5.0) * 0.9)
					var c := color * fold
					var edge := minf(minf(u, 1.0 - u) * 1.0, (1.0 - w) * 1.5)
					if edge < 0.055 or edge > 0.075 and edge < 0.088:
						c = hem * (0.9 + 0.1 * fold)
					img.set_pixel(x, y, Color(c.r, c.g, c.b))
			img.generate_mipmaps()
			_cloths[key] = ImageTexture.create_from_image(img)
		return _cloths[key]
