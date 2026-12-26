class_name Sculptor
extends RefCounted
## Builds one skinned mesh out of sculpted tubes. A tube is a grid (height x angle);
## muscles and facial features are smooth bumps added along the surface.
## Angles: 0 = front, +90 = the fighter's right, 180 = back.

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var uvs := PackedVector2Array()
var colors := PackedColorArray()
var bones := PackedInt32Array()
var weights := PackedFloat32Array()
var indices := PackedInt32Array()
var mirror := 1.0               ## -1 while sculpting a mirrored limb: normals point the other way.


## Smoothly interpolated row from a table of [y, a, b, c...].
static func lookup(table: Array, y: float) -> PackedFloat32Array:
	var n := table.size()
	var i := 0
	while i < n - 2 and y > table[i + 1][0]:
		i += 1
	var a: Array = table[i]
	var b: Array = table[i + 1]
	var t := clampf((y - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	var out := PackedFloat32Array()
	var before: Array = table[maxi(i - 1, 0)]
	var after: Array = table[mini(i + 2, n - 1)]
	for k in range(1, a.size()):
		out.append(cubic_interpolate(a[k], b[k], before[k], after[k], t))
	return out


## bump = [angle, y, angular width, height width, amount]; optional 6th: 1 = sharp lower edge.
static func bumps_at(bumps: Array, angle: float, y: float) -> float:
	var sum := 0.0
	for b: Array in bumps:
		var dy: float = (y - b[1]) / b[3]
		if dy > 3.0 or dy < -3.0:
			continue
		var da := absf(angle - b[0])
		if da > 180.0:
			da = 360.0 - da
		da /= b[2]
		if da > 3.0:
			continue
		if b.size() > 5 and dy < 0.0:
			dy *= 2.4
		sum += b[4] * exp(-0.5 * (da * da + dy * dy))
	return sum


## point(y, angle_deg, inflate) -> Vector3, weigh(y) -> [bone_a, bone_b, weight_b],
## tint(y, angle_deg, shade) -> Color. region = atlas rectangle.
func tube(y0: float, y1: float, rings: int, sides: int, point: Callable, weigh: Callable, tint: Callable,
		region: Rect2, v_range := Vector2.ZERO, close_top := false, close_bottom := false) -> void:
	var start := verts.size()
	var vr := v_range if v_range != Vector2.ZERO else Vector2(y0, y1)
	var grid := PackedVector3Array()
	grid.resize((rings + 1) * (sides + 1))
	for r in rings + 1:
		var y := lerpf(y0, y1, float(r) / rings)
		for s in sides + 1:
			var angle := -180.0 + 360.0 * s / sides
			grid[r * (sides + 1) + s] = point.call(y, angle if s < sides else -180.0)
	for r in rings + 1:
		var y := lerpf(y0, y1, float(r) / rings)
		var w: Array = weigh.call(y)
		for s in sides + 1:
			var angle := -180.0 + 360.0 * s / sides
			var here := grid[r * (sides + 1) + s]
			var up := grid[mini(r + 1, rings) * (sides + 1) + s]
			var down := grid[maxi(r - 1, 0) * (sides + 1) + s]
			var right := grid[r * (sides + 1) + (s + 1 if s < sides else 1)]
			var left := grid[r * (sides + 1) + (s - 1 if s > 0 else sides - 1)]
			var n := (up - down).cross(right - left)
			n = n.normalized() * mirror if n.length_squared() > 1e-14 else Vector3.UP * (1.0 if r > 0 else -1.0)
			# Hollows get darker: a baked hint of ambient occlusion that sells the muscles.
			var around := (up + down + left + right) * 0.25
			var hollow := clampf((around - here).dot(n) * 260.0, -0.5, 0.75)
			verts.append(here)
			normals.append(n)
			uvs.append(region.position + Vector2(float(s) / sides, clampf((y - vr.x) / (vr.y - vr.x), 0.0, 1.0)) * region.size)
			colors.append(tint.call(y, angle, hollow))
			bones.append_array([w[0], w[1], 0, 0])
			weights.append_array([1.0 - w[2], w[2], 0.0, 0.0])
	for r in rings:
		for s in sides:
			var a := start + r * (sides + 1) + s
			var b := a + sides + 1
			indices.append_array([a, b + 1, b, a, a + 1, b + 1])
	if close_top:
		_cap(start + rings * (sides + 1), sides, true)
	if close_bottom:
		_cap(start, sides, false)


func _cap(first: int, sides: int, top: bool) -> void:
	var center := Vector3.ZERO
	for s in sides:
		center += verts[first + s]
	center /= sides
	var c := verts.size()
	verts.append(center)
	normals.append(Vector3.UP if top else Vector3.DOWN)
	uvs.append(uvs[first])
	colors.append(colors[first])
	for k in 4:
		bones.append(bones[first * 4 + k])
		weights.append(weights[first * 4 + k])
	for s in sides:
		indices.append_array([first + s, first + s + 1, c] if top else [first + s, c, first + s + 1])


## Rigid ellipsoid-like piece on a single bone, placed with a transform.
func lump(bone: int, at: Transform3D, radius: Vector3, color: Color, uv: Vector2, rings := 8, sides := 12, power := 2.0) -> void:
	var start := verts.size()
	for r in rings + 1:
		var lat := -PI * 0.5 + PI * r / rings
		for s in sides + 1:
			var lon := TAU * s / sides
			var d := Vector3(_soft(cos(lat), power) * _soft(cos(lon), power), _soft(sin(lat), power), _soft(cos(lat), power) * _soft(sin(lon), power))
			var n := Vector3(d.x / radius.x, d.y / radius.y, d.z / radius.z).normalized()
			verts.append(at * (d * radius))
			normals.append((at.basis * n).normalized())
			uvs.append(uv)
			colors.append(color)
			bones.append_array([bone, 0, 0, 0])
			weights.append_array([1.0, 0.0, 0.0, 0.0])
	for r in rings:
		for s in sides:
			var a := start + r * (sides + 1) + s
			var b := a + sides + 1
			indices.append_array([a, b + 1, b, a, a + 1, b + 1])


static func _soft(v: float, power: float) -> float:
	return signf(v) * pow(absf(v), 2.0 / power)


func commit(material: Material) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if material:
		mesh.surface_set_material(0, material)
	return mesh
