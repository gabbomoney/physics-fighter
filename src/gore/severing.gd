class_name Severing
extends RefCounted
## Cuts a finished body mesh in two just above the elbow. Triangles crossing the cut are
## really split, and both open ends get flesh: skin edge, fat, muscle, bone.

const Seg := BodyProfile.Seg
const CUT := 1.195                 ## Height of the cut in the bind pose (unscaled metres).


var v: PackedVector3Array
var n: PackedVector3Array
var uv: PackedVector2Array
var c: PackedColorArray
var b: PackedInt32Array
var w: PackedFloat32Array
var out := PackedInt32Array()
var rim: Array[Vector3] = []


static func arm(mesh: ArrayMesh, side: int, size: float) -> ArrayMesh:
	return Severing.new()._cut(mesh, side, size)


func _cut(mesh: ArrayMesh, side: int, size: float) -> ArrayMesh:
	var src := mesh.surface_get_arrays(0)
	v = src[Mesh.ARRAY_VERTEX]
	n = src[Mesh.ARRAY_NORMAL]
	uv = src[Mesh.ARRAY_TEX_UV]
	c = src[Mesh.ARRAY_COLOR]
	b = src[Mesh.ARRAY_BONES]
	w = src[Mesh.ARRAY_WEIGHTS]
	var idx: PackedInt32Array = src[Mesh.ARRAY_INDEX]
	var upper := Seg.UPPER_ARM_L + side * 3
	var axis := Vector2(0.0, (-1.0 if side == 0 else 1.0) * 0.19 * size)
	var noise := FastNoiseLite.new()
	noise.frequency = 1.1
	var count := v.size()
	var is_arm := PackedByteArray()
	is_arm.resize(count)
	var over := PackedFloat32Array()        ## Signed height above the ragged cut.
	over.resize(count)
	for i in count:
		var bone := b[i * 4]
		is_arm[i] = 1 if bone >= upper and bone <= upper + 2 else 0
		if is_arm[i]:
			var a := atan2(v[i].z - axis.y, v[i].x)
			over[i] = v[i].y - (CUT + 0.0065 * noise.get_noise_2d(cos(a) * 2.0, sin(a) * 2.0) * 2.0) * size - 0.22 * v[i].x
	for t in range(0, idx.size(), 3):
		var tri := [idx[t], idx[t + 1], idx[t + 2]]
		if not is_arm[tri[0]]:
			out.append_array(tri)
			continue
		var high: Array = tri.filter(func(i: int) -> bool: return over[i] >= 0.0)
		if high.size() == 0 or high.size() == 3:
			out.append_array(tri)
			continue
		# Rotate so that the lonely vertex comes first; winding is kept.
		var alone_high := high.size() == 1
		var k := 0
		while (over[tri[k]] >= 0.0) != alone_high:
			k += 1
		var a: int = tri[k]
		var p: int = tri[(k + 1) % 3]
		var q: int = tri[(k + 2) % 3]
		var ap: Vector2i = _split(a, p, over, upper)
		var aq: Vector2i = _split(a, q, over, upper)
		var near := 0 if alone_high else 1
		out.append_array([a, ap[near], aq[near]])
		var far := 1 - near
		out.append_array([ap[far], p, q, ap[far], q, aq[far]])
	for i in count:
		if not is_arm[i]:
			continue
		if over[i] >= 0.0:
			if b[i * 4] != upper:
				b[i * 4] = upper
				b[i * 4 + 1] = 0
				w[i * 4] = 1.0
				w[i * 4 + 1] = 0.0
		elif b[i * 4] != upper + 2:
			b[i * 4] = upper + 1
			b[i * 4 + 1] = 0
			w[i * 4] = 1.0
			w[i * 4 + 1] = 0.0
	_flesh(upper, -1.0, size)
	_flesh(upper + 1, 1.0, size)
	src[Mesh.ARRAY_VERTEX] = v
	src[Mesh.ARRAY_NORMAL] = n
	src[Mesh.ARRAY_TEX_UV] = uv
	src[Mesh.ARRAY_COLOR] = c
	src[Mesh.ARRAY_BONES] = b
	src[Mesh.ARRAY_WEIGHTS] = w
	src[Mesh.ARRAY_INDEX] = out
	src[Mesh.ARRAY_TANGENT] = null           # Read back although nobody asked for them.
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src)
	return result


## A vertex on the cut exists twice: one goes with the stump, one with the limb.
func _split(p: int, q: int, over: PackedFloat32Array, upper: int) -> Vector2i:
	var t := clampf(over[p] / (over[p] - over[q]), 0.0, 1.0)
	var at := v[p].lerp(v[q], t)
	rim.append(at)
	for k in 2:
		v.append(at)
		n.append(n[p].lerp(n[q], t).normalized())
		uv.append(uv[p].lerp(uv[q], t))
		c.append(Color(0.30, 0.035, 0.030, 0.6))
		b.append_array(PackedInt32Array([upper if k == 0 else upper + 1, 0, 0, 0]))
		w.append_array(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
	return Vector2i(v.size() - 2, v.size() - 1)


## Closes one end. facing: -1 looks down (stump), +1 looks up (limb), in the bind pose.
func _flesh(bone: int, facing: float, size: float) -> void:
	var middle := Vector3.ZERO
	for p in rim:
		middle += p
	middle /= rim.size()
	var ring := rim.duplicate()
	ring.sort_custom(func(p: Vector3, q: Vector3) -> bool: return atan2(p.z - middle.z, p.x - middle.x) < atan2(q.z - middle.z, q.x - middle.x))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5 + bone
	# radius, depth beyond the cut (m), colour. Muscle retracts, bone stays.
	var layers := [[1.0, 0.0, Color(0.34, 0.040, 0.034)], [0.93, 0.002, Color(0.74, 0.46, 0.30)], [0.84, 0.003, Color(0.62, 0.30, 0.20)], [0.80, -0.004, Color(0.40, 0.030, 0.028)],
		[0.56, 0.006, Color(0.50, 0.050, 0.042)], [0.36, -0.005, Color(0.28, 0.018, 0.018)], [0.27, 0.000, Color(0.42, 0.05, 0.04)],
		[0.26, 0.017, Color(0.83, 0.74, 0.60)], [0.15, 0.018, Color(0.88, 0.79, 0.65)], [0.13, 0.010, Color(0.34, 0.060, 0.045)], [0.0, 0.008, Color(0.30, 0.04, 0.03)]]
	var start := v.size()
	var m := ring.size()
	for li in layers.size():
		var layer: Array = layers[li]
		for i in m + 1:
			var p: Vector3 = ring[i % m]
			var rough := rng.randf_range(-1.0, 1.0) if i < m and li > 0 and li < 7 else 0.0
			var at := middle.lerp(p, clampf(layer[0] + rough * 0.035, 0.0, 1.0))
			at.y += facing * (layer[1] + rough * 0.0030) * size
			v.append(at)
			n.append((Vector3(rough * 0.5, facing, rng.randf_range(-0.4, 0.4))).normalized())
			uv.append(Vector2(0.985, 0.012))
			var tone: Color = layer[2]
			var k := 1.0 + rough * 0.22
			c.append(Color(tone.r * k, tone.g * k, tone.b * k, 0.6))
			b.append_array(PackedInt32Array([bone, 0, 0, 0]))
			w.append_array(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
	for li in layers.size() - 1:
		for i in m:
			var a := start + li * (m + 1) + i
			var d := a + m + 1
			var quad := [a, a + 1, d + 1, a, d + 1, d] if facing > 0.0 else [a, d + 1, a + 1, a, d, d + 1]
			out.append_array(quad)
