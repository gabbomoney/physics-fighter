class_name BodyProfile
extends Resource
## Anatomy of a fighter: proportions, mass distribution, joint limits and muscles.
##
## Bind pose convention (used by the whole character code): standing straight,
## arms hanging, all segments with identity rotation. Local axes: +X forward,
## +Y up, +Z to the fighter's right. New characters are new BodyProfile resources.

enum Seg {
	PELVIS, ABDOMEN, CHEST, NECK, HEAD,
	UPPER_ARM_L, FOREARM_L, HAND_L, UPPER_ARM_R, FOREARM_R, HAND_R,
	THIGH_L, SHIN_L, FOOT_L, THIGH_R, SHIN_R, FOOT_R,
	COUNT,
}

const SEGMENT_NAMES: Array[String] = [
	"Bacino", "Addome", "Petto", "Collo", "Testa",
	"Braccio sx", "Avambraccio sx", "Mano sx", "Braccio dx", "Avambraccio dx", "Mano dx",
	"Coscia sx", "Gamba sx", "Piede sx", "Coscia dx", "Gamba dx", "Piede dx",
]

## Adult anthropometric mass fractions (normalised when building).
const MASS_FRACTION: Array[float] = [
	0.140, 0.125, 0.235, 0.016, 0.062,
	0.028, 0.018, 0.012, 0.028, 0.018, 0.012,
	0.100, 0.044, 0.016, 0.100, 0.044, 0.016,
]

@export var display_name := "Mannequin"
@export var total_mass := 78.0        ## kg
@export var scale := 1.0              ## Uniform size scale (1 = 1.81 m tall).
@export var strength := 1.0           ## Per-character muscle multiplier.
@export var power := 1.0              ## Damage multiplier.
@export var quickness := 1.0          ## Arm speed multiplier.
@export var toughness := 1.0          ## Divides damage and shock received.
@export var wind := 1.0               ## Stamina recovery multiplier.
var fat := 0.0                        ## Of the Build he wears: how much there is around the skeleton (see Flesh).
@export var color := Color(0.62, 0.66, 0.72)
@export var accent := Color(0.30, 0.46, 0.68)

@export_group("Lengths (m)")
@export var upper_arm := 0.29
@export var forearm := 0.26
@export var hand := 0.08              ## Wrist to fist centre.
@export var thigh := 0.44
@export var shin := 0.42
@export var ankle_height := 0.08
## What each limb is worth against the rest of the man: left arm, right arm, left leg, right leg.
var limbs: Array[float] = [1.0, 1.0, 1.0, 1.0]
@export var hip_half_width := 0.095
@export var shoulder_half_width := 0.19

@export_group("Stance")
## Feet offsets from the centre of the stance, (forward, right) in metres.
@export var lead_foot_offset := Vector2(0.25, -0.13)
@export var rear_foot_offset := Vector2(-0.24, 0.14)
@export var stance_drop := 0.085       ## How much the pelvis sits below straight legs.


class SegmentDef:
	var shape: Shape3D
	var center: Vector3       ## Bind-pose centre.
	var mass: float
	var inertia: Vector3
	var shape_basis := Basis.IDENTITY


## Joint connecting a segment to its parent. Index = child segment.
class JointDef:
	var parent: int
	var anchor: Vector3       ## Bind-pose pivot.
	var frame_a: Basis        ## Limit frame on the parent (X = twist axis).
	var frame_b: Basis        ## Limit frame on the child.
	var lower: Vector3        ## Natural-sign limits (rad) around frame X, Y, Z.
	var upper: Vector3
	var stiffness: float      ## Nm/rad
	var damping: float        ## Nm·s/rad
	var max_torque: float     ## Nm


func leg_length() -> float:
	return (thigh + shin) * scale


func arm_length() -> float:
	return (upper_arm + forearm + hand) * scale


## Muscles were tuned on a man of 78 kg. A heavier one needs that much more force to move
## the same way (heft), and more still to turn, because he is also bigger (bulk).
func heft() -> float:
	return maxf(total_mass / 78.0, 1.0)


func bulk() -> float:
	return maxf(heft() * scale * scale, 1.0)


## Pelvis centre height above the ground with perfectly straight legs.
func straight_pelvis_height() -> float:
	return (ankle_height + shin + thigh + 0.05) * scale


func build_segments() -> Array[SegmentDef]:
	var s: Array[SegmentDef] = []
	s.resize(Seg.COUNT)
	var hip_y := ankle_height + shin + thigh
	var shoulder_y := hip_y + 0.52
	s[Seg.PELVIS] = _box(Vector3(0.20, 0.17, 0.30), Vector3(0, hip_y + 0.05, 0))
	s[Seg.ABDOMEN] = _box(Vector3(0.19, 0.17, 0.27), Vector3(0, hip_y + 0.21, 0))
	s[Seg.CHEST] = _box(Vector3(0.22, 0.29, 0.34), Vector3(0, hip_y + 0.43, 0))
	s[Seg.NECK] = _capsule(0.055, 0.13, Vector3(0, hip_y + 0.62, 0))
	s[Seg.HEAD] = _capsule(0.10, 0.25, Vector3(0.015, hip_y + 0.77, 0))
	for side in 2:
		var z := (-1.0 if side == 0 else 1.0)
		var a := Seg.UPPER_ARM_L + side * 3
		var sz := z * shoulder_half_width
		s[a] = _capsule(0.05, upper_arm + 0.06, Vector3(0, shoulder_y - upper_arm * 0.5, sz))
		s[a + 1] = _capsule(0.042, forearm + 0.05, Vector3(0, shoulder_y - upper_arm - forearm * 0.5, sz))
		s[a + 2] = _sphere(0.062, Vector3(0, shoulder_y - upper_arm - forearm - hand, sz))
		var l := Seg.THIGH_L + side * 3
		var hz := z * hip_half_width
		s[l] = _capsule(0.075, thigh + 0.06, Vector3(0, hip_y - thigh * 0.5, hz))
		s[l + 1] = _capsule(0.055, shin + 0.04, Vector3(0, ankle_height + shin * 0.5, hz))
		s[l + 2] = _box(Vector3(0.27, 0.08, 0.10), Vector3(0.055, 0.04, hz))
	var fraction_sum := 0.0
	for f in MASS_FRACTION:
		fraction_sum += f
	for i in Seg.COUNT:
		s[i].mass = total_mass * MASS_FRACTION[i] / fraction_sum
		s[i].inertia = _inertia(s[i].shape, s[i].mass)
	# Very light extremities next to heavy ones are what makes joint solvers
	# jitter; a slightly larger inertia is invisible and much more stable.
	for i: int in [Seg.FOOT_L, Seg.FOOT_R]:
		s[i].inertia *= 3.0
	for i: int in [Seg.HAND_L, Seg.HAND_R, Seg.NECK]:
		s[i].inertia *= 2.0
	return s


func build_joints() -> Array[JointDef]:
	var j: Array[JointDef] = []
	j.resize(Seg.COUNT)
	var hip_y := ankle_height + shin + thigh
	var shoulder_y := hip_y + 0.52
	# Torso: twist axis up, frame Z = flexion axis.
	var up := Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK)
	j[Seg.ABDOMEN] = _joint(Seg.PELVIS, Vector3(0, hip_y + 0.13, 0), up, up,
		Vector3(-0.5, -0.35, -0.65), Vector3(0.5, 0.35, 0.35), 1100, 75, 420)
	j[Seg.CHEST] = _joint(Seg.ABDOMEN, Vector3(0, hip_y + 0.29, 0), up, up,
		Vector3(-0.6, -0.35, -0.55), Vector3(0.6, 0.35, 0.35), 1100, 70, 420)
	j[Seg.NECK] = _joint(Seg.CHEST, Vector3(0, hip_y + 0.575, 0), up, up,
		Vector3(-0.6, -0.4, -0.45), Vector3(0.6, 0.4, 0.5), 65, 3.4, 32)
	j[Seg.HEAD] = _joint(Seg.NECK, Vector3(0, hip_y + 0.665, 0), up, up,
		Vector3(-0.7, -0.4, -0.45), Vector3(0.7, 0.4, 0.55), 55, 2.6, 28)
	var down := Basis(Vector3.DOWN, Vector3.RIGHT, Vector3.BACK)
	var hinge := Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP)
	for side in 2:
		var z := (-1.0 if side == 0 else 1.0)
		var sz := z * shoulder_half_width
		var a := Seg.UPPER_ARM_L + side * 3
		# Shoulder limits are centred on "arm forward, slightly down and out",
		# where the anatomical range is roughly symmetric.
		var centre := Vector3(0.80, -0.45, z * 0.30).normalized()
		var to_centre := Basis(Quaternion(Vector3.DOWN, centre))
		j[a] = _joint(Seg.CHEST, Vector3(0, shoulder_y, sz), to_centre * down, down,
			Vector3(-2.6, -2.3, -2.6), Vector3(2.6, 2.3, 2.6), 460, 21, 175)
		j[a + 1] = _joint(a, Vector3(0, shoulder_y - upper_arm, sz), hinge, hinge,
			Vector3(0.03, 0, 0), Vector3(2.55, 0, 0), 280, 9, 125)
		j[a + 2] = _joint(a + 1, Vector3(0, shoulder_y - upper_arm - forearm, sz), down, down,
			Vector3(-1.3, -0.35, -0.6), Vector3(1.3, 0.35, 0.6), 45, 1.4, 28)
		var l := Seg.THIGH_L + side * 3
		var hz := z * hip_half_width
		j[l] = _joint(Seg.PELVIS, Vector3(0, hip_y, hz), down, down,
			Vector3(-1.3, -1.2, -1.0), Vector3(1.3, 1.2, 2.5), 420, 28, 260)
		j[l + 1] = _joint(l, Vector3(0, ankle_height + shin, hz), hinge, hinge,
			Vector3(-2.5, 0, 0), Vector3(-0.02, 0, 0), 320, 18, 240)
		j[l + 2] = _joint(l + 1, Vector3(0, ankle_height, hz), down, down,
			Vector3(-0.5, -0.4, -0.85), Vector3(0.5, 0.4, 0.75), 140, 6, 110)
	return j


func _joint(parent: int, anchor: Vector3, frame_a: Basis, frame_b: Basis, lower: Vector3,
		upper: Vector3, stiffness: float, damping: float, max_torque: float) -> JointDef:
	var d := JointDef.new()
	d.parent = parent
	d.anchor = anchor * scale
	d.frame_a = frame_a
	d.frame_b = frame_b
	d.lower = lower
	d.upper = upper
	d.stiffness = stiffness * strength * bulk()
	d.damping = damping * strength * bulk()
	d.max_torque = max_torque * strength * bulk()
	return d


func _box(size: Vector3, center: Vector3) -> SegmentDef:
	var d := SegmentDef.new()
	var shape := BoxShape3D.new()
	shape.size = size * scale
	d.shape = shape
	d.center = center * scale
	return d


func _capsule(radius: float, height: float, center: Vector3) -> SegmentDef:
	var d := SegmentDef.new()
	var shape := CapsuleShape3D.new()
	shape.radius = radius * scale
	shape.height = height * scale
	d.shape = shape
	d.center = center * scale
	return d


func _sphere(radius: float, center: Vector3) -> SegmentDef:
	var d := SegmentDef.new()
	var shape := SphereShape3D.new()
	shape.radius = radius * scale
	d.shape = shape
	d.center = center * scale
	return d


static func _inertia(shape: Shape3D, mass: float) -> Vector3:
	if shape is BoxShape3D:
		var b: Vector3 = shape.size
		return mass / 12.0 * Vector3(b.y * b.y + b.z * b.z, b.x * b.x + b.z * b.z, b.x * b.x + b.y * b.y)
	if shape is SphereShape3D:
		var i: float = 0.4 * mass * shape.radius * shape.radius
		return Vector3(i, i, i)
	# Capsule approximated by a cylinder of 90% of its height.
	var r: float = shape.radius
	var h: float = shape.height * 0.9
	var side := mass * (3.0 * r * r + h * h) / 12.0
	return Vector3(side, 0.5 * mass * r * r, side)
