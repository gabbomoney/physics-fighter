class_name LimbIK
## Analytic two-bone IK. Returns world orientations for both bones; the physical
## joints then *try* to reach them, so IK never moves a body directly.


## pole: world direction the middle joint (elbow/knee) should point to.
## hinge_sign: +1 for elbows (flex about +Z), -1 for knees (flex about -Z).
## Returns [upper_basis, lower_basis].
static func solve(root: Vector3, target: Vector3, l1: float, l2: float, pole: Vector3,
		hinge_sign: float) -> Array[Basis]:
	var to_target := target - root
	var dist := clampf(to_target.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.9995)
	var d := to_target.normalized() if to_target.length_squared() > 1e-8 else Vector3.DOWN
	var e := pole - d * pole.dot(d)
	if e.length_squared() < 1e-5:
		e = Vector3.UP - d * d.y
		if e.length_squared() < 1e-5:
			e = Vector3.RIGHT
	e = e.normalized()
	var cos_a := clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
	var sin_a := sqrt(1.0 - cos_a * cos_a)
	var upper_dir := d * cos_a + e * sin_a
	var lower_dir := ((d * dist - upper_dir * l1) / l2).normalized()
	var hinge := e.cross(d) * hinge_sign
	var result: Array[Basis] = [_bone_basis(upper_dir, hinge), _bone_basis(lower_dir, hinge)]
	return result


## Bone hangs along local -Y, hinge axis is local +Z.
static func _bone_basis(dir: Vector3, hinge: Vector3) -> Basis:
	var y := -dir
	return Basis(y.cross(hinge), y, hinge)
