class_name MeshKit
extends RefCounted
## Small procedural modelling kit: smooth lofted shapes, comic materials, outlines.

static var _materials := {}


## sections: [y, radius_x, radius_z, offset_x, offset_z] from bottom to top.
## power 2 = ellipse, higher = boxier.
static func loft(sections: Array, power := 2.0, sides := 16) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in sections.size() - 1:
		for k in sides:
			var a := _point(sections[i], k + 1, sides, power)
			var b := _point(sections[i + 1], k + 1, sides, power)
			var c := _point(sections[i + 1], k, sides, power)
			var d := _point(sections[i], k, sides, power)
			for p: Vector3 in [a, b, c, a, c, d]:
				st.add_vertex(p)
	for cap in 2:
		var s: Array = sections[0] if cap == 0 else sections[-1]
		var center := Vector3(s[3] if s.size() > 3 else 0.0, s[0], s[4] if s.size() > 4 else 0.0)
		for k in sides:
			var p := _point(s, k, sides, power)
			var q := _point(s, k + 1, sides, power)
			for v: Vector3 in ([center, q, p] if cap == 0 else [center, p, q]):
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	return st.commit()


static func _point(s: Array, k: int, sides: int, power: float) -> Vector3:
	var a := TAU * k / sides
	var c := cos(a)
	var n := sin(a)
	var x := signf(c) * pow(absf(c), 2.0 / power) * float(s[1])
	var z := signf(n) * pow(absf(n), 2.0 / power) * float(s[2])
	return Vector3(x + (s[3] if s.size() > 3 else 0.0), s[0], z + (s[4] if s.size() > 4 else 0.0))


## Ellipsoid as a loft, so every body part shares one look.
static func blob(rx: float, ry: float, rz: float, sides := 14, rings := 8) -> ArrayMesh:
	var s: Array = []
	for i in rings + 1:
		var t := -PI * 0.5 + PI * i / rings
		s.append([sin(t) * ry, maxf(cos(t) * rx, 0.001), maxf(cos(t) * rz, 0.001)])
	return loft(s, 2.0, sides)


static func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func cylinder(top: float, bottom: float, height: float, sides := 14) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return m


## Flat comic shading; outline in metres (0 = none).
static func toon(color: Color, outline := 0.0065) -> StandardMaterial3D:
	var key := "%s|%.4f" % [color.to_html(), outline]
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if outline > 0.0:
		var line := StandardMaterial3D.new()
		line.albedo_color = Color(0.05, 0.045, 0.06)
		line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		line.cull_mode = BaseMaterial3D.CULL_FRONT
		line.grow = true
		line.grow_amount = outline
		m.next_pass = line
	_materials[key] = m
	return m


static func matte(color: Color) -> StandardMaterial3D:
	return toon(color, 0.0)


static func glow(color: Color, energy := 1.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy)
	return m


static func add(parent: Node3D, mesh: Mesh, material: Material, at := Vector3.ZERO, degrees := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = at
	mi.rotation_degrees = degrees
	parent.add_child(mi)
	return mi
