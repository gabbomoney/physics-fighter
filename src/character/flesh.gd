class_name Flesh
extends RefCounted
## The volume of a heavy man. His skeleton is the same as everybody's: what changes is how
## far the skin is from it, and arms and fists have to go around that. Same numbers as the
## torso of BodyMesh; heights and distances are those of the bind pose, before scaling.

const Seg := BodyProfile.Seg
const LEAST := 0.28                ## Below this much fat arms and body never meet.
const LOW := 0.90
const TOP := 1.42

## height, front, back, half width; the last three grow with the fat by the next three.
const ROWS: Array[Array] = [
	[0.90, 0.098, 0.105, 0.150, 0.020, 0.012, 0.034],
	[0.97, 0.104, 0.112, 0.158, 0.050, 0.014, 0.052],
	[1.05, 0.098, 0.096, 0.145, 0.108, 0.034, 0.094],
	[1.13, 0.092, 0.088, 0.134, 0.138, 0.042, 0.104],
	[1.22, 0.102, 0.096, 0.150, 0.120, 0.036, 0.076],
	[1.31, 0.116, 0.112, 0.176, 0.078, 0.026, 0.026],
	[1.42, 0.104, 0.112, 0.186, 0.026, 0.020, 0.010]]


## Front, back and half width at this height.
static func at(y: float, fat: float) -> Vector3:
	var i := 0
	while i < ROWS.size() - 2 and y > ROWS[i + 1][0]:
		i += 1
	var a: Array = ROWS[i]
	var b: Array = ROWS[i + 1]
	var k := clampf((y - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	return Vector3(lerpf(a[1], b[1], k) + fat * lerpf(a[4], b[4], k), lerpf(a[2], b[2], k) + fat * lerpf(a[5], b[5], k), lerpf(a[3], b[3], k) + fat * lerpf(a[6], b[6], k))


## Moves a point of the bind pose to the surface, plus margin, if it is inside.
static func outside(p: Vector3, fat: float, margin: float, outward: float) -> Vector3:
	if p.y <= LOW - 0.04 or p.y >= TOP + 0.04:
		return p
	var r := at(p.y, fat)
	var ease := smoothstep(LOW - 0.04, LOW + 0.03, p.y) * smoothstep(TOP + 0.04, TOP - 0.05, p.y)
	var dx := (r.x if p.x > 0.0 else r.y) + margin
	var dz := r.z + margin
	var e := Vector2(p.x / dx, p.z / dz)
	var far := e.length()
	if far >= 1.0:
		return p
	# In front the way out is forward; beside and behind it is to his own side.
	var beside := Vector3(p.x, p.y, outward * dz * sqrt(maxf(1.0 - e.x * e.x, 0.0)))
	var ahead := Vector3(p.x / maxf(far, 0.05), p.y, p.z / maxf(far, 0.05))
	return p.lerp(beside.lerp(ahead, smoothstep(0.35, 0.75, e.x)), ease)


## The same for a point of the world, seen from the part of the torso it is next to.
static func clear(rig: RagdollRig, point: Vector3, margin: float, outward: float) -> Vector3:
	var p := rig.profile
	var seg := Seg.ABDOMEN
	var q := (rig.rot[seg].transposed() * (point - rig.pos[seg]) + rig.segments[seg].center) / p.scale
	if q.y > 1.27:
		seg = Seg.CHEST
		q = (rig.rot[seg].transposed() * (point - rig.pos[seg]) + rig.segments[seg].center) / p.scale
	var r := outside(q, p.fat, margin, outward)
	return point if r == q else point + rig.rot[seg] * ((r - q) * p.scale)


## What a fist finds when it gets there: a belly, a little inside the skin. It gives.
static func shape(fat: float, scale: float, center: Vector3) -> ConvexPolygonShape3D:
	var points := PackedVector3Array()
	for y: float in [0.96, 1.05, 1.13, 1.22, 1.30]:
		var r := at(y, fat)
		for i in 12:
			var a := TAU * i / 12.0
			points.append(Vector3(cos(a) * ((r.x if cos(a) > 0.0 else r.y) - 0.022), y, sin(a) * (r.z - 0.022)) * scale - center)
	var s := ConvexPolygonShape3D.new()
	s.points = points
	return s
