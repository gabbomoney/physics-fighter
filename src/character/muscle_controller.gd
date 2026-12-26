class_name MuscleController
extends RefCounted
## Drives each joint toward a target orientation with a torque-limited spring
## solved implicitly inside Jolt. "tone" (0..1) is the current activation of a
## muscle group: 1 = fully controlled, 0 = limp.

const Seg := BodyProfile.Seg

enum Group { SPINE, NECK, ARM_L, ARM_R, LEG_L, LEG_R, COUNT }

const GROUP_OF: Array[int] = [
	Group.SPINE, Group.SPINE, Group.SPINE, Group.NECK, Group.NECK,
	Group.ARM_L, Group.ARM_L, Group.ARM_L, Group.ARM_R, Group.ARM_R, Group.ARM_R,
	Group.LEG_L, Group.LEG_L, Group.LEG_L, Group.LEG_R, Group.LEG_R, Group.LEG_R,
]

var rig: RagdollRig
var tone: PackedFloat32Array = []            ## Per group activation.
var arm_boost: PackedFloat32Array = [1.0, 1.0]  ## Extra effort while an arm is in use.
var arm_damping: PackedFloat32Array = [1.0, 1.0]  ## Extra damping for a hand guided by a person.
var leg_boost: PackedFloat32Array = [1.0, 1.0]  ## Lowered while a foot is being guided.
var arm_ease: PackedFloat32Array = [0.0, 0.0]   ## 0..1: antagonists relaxed (fast strike).
var target: Array[Quaternion] = []            ## Child orientation relative to parent.
var _applied: PackedVector3Array = []         ## Last (k, d, max torque) sent per joint.


func _init(p_rig: RagdollRig) -> void:
	rig = p_rig
	tone.resize(Group.COUNT)
	tone.fill(1.0)
	target.resize(Seg.COUNT)
	target.fill(Quaternion.IDENTITY)
	_applied.resize(Seg.COUNT)
	_applied.fill(Vector3(-1, -1, -1))


## Asks a segment to reach a world orientation, measured against where its parent
## really is right now, so the limb compensates for a disturbed body.
## lead: seconds of parent rotation to anticipate (the spring lags about that much).
func aim_world(seg: int, orientation: Basis, lead := 0.0) -> void:
	var parent := rig.joint_defs[seg].parent
	var parent_rot := rig.rot[parent]
	if lead > 0.0:
		var turn := rig.ang[parent] * lead
		var angle := minf(turn.length(), 0.5)
		if angle > 1e-4:
			parent_rot = Basis(turn.normalized(), angle) * parent_rot
	target[seg] = (parent_rot.transposed() * orientation).get_rotation_quaternion()


## Asks for an orientation relative to another *desired* orientation (used for the
## second bone of a limb: the elbow angle must not chase the upper arm's error).
func aim_relative(seg: int, parent_orientation: Basis, orientation: Basis) -> void:
	target[seg] = (parent_orientation.transposed() * orientation).get_rotation_quaternion()


func apply() -> void:
	var server := PhysicsServer3D
	for i in range(1, Seg.COUNT):
		if not rig.joints[i].is_valid():
			continue
		var d := rig.joint_defs[i]
		var group := GROUP_OF[i]
		var t := tone[group]
		var k := d.stiffness * Tuning.joint_stiffness * t
		var c := d.damping * Tuning.joint_damping * lerpf(0.25, 1.0, t)
		var m := d.max_torque * Tuning.muscle_strength * lerpf(0.04, 1.0, t)
		if group == Group.ARM_L or group == Group.ARM_R:
			var boost := Tuning.arm_strength * arm_boost[group - Group.ARM_L]
			k *= boost
			c *= sqrt(boost) * lerpf(1.0, 0.4, arm_ease[group - Group.ARM_L]) * arm_damping[group - Group.ARM_L]
			m *= boost
		elif group >= Group.LEG_L:
			k *= leg_boost[group - Group.LEG_L]
			c *= leg_boost[group - Group.LEG_L]
		var wanted := Vector3(k, c, m)
		if not wanted.is_equal_approx(_applied[i]):
			_applied[i] = wanted
			for axis in 3:
				server.generic_6dof_joint_set_param(rig.joints[i], axis, PhysicsServer3D.G6DOF_JOINT_ANGULAR_SPRING_STIFFNESS, k)
				server.generic_6dof_joint_set_param(rig.joints[i], axis, PhysicsServer3D.G6DOF_JOINT_ANGULAR_SPRING_DAMPING, c)
				server.generic_6dof_joint_set_param(rig.joints[i], axis, PhysicsServer3D.G6DOF_JOINT_ANGULAR_DRIVE_TORQUE_LIMIT, m)
		server.generic_6dof_joint_set_angular_target_rotation(rig.joints[i], target[i])
