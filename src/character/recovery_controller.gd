class_name RecoveryController
extends RefCounted
## Basic getting-up foundation. NOT physically honest yet: while active it hoists
## the torso with a bounded external force and draws the feet under the body.
## It is isolated here so it can be replaced by a real get-up motion later.

const Seg := BodyProfile.Seg

var rig: RagdollRig
var progress := 0.0
var _height := 0.0


func _init(p_rig: RagdollRig) -> void:
	rig = p_rig


func begin() -> void:
	progress = 0.0
	_height = rig.pos[Seg.PELVIS].y


## Returns true when the fighter is upright over its feet again.
func update(dt: float, target: Basis, stand_height: float, ideal_feet: Array[Vector3], capture_offset: float) -> bool:
	var s := Tuning.recovery_strength
	progress = minf(progress + dt * s / 1.1, 1.0)
	var ease := smoothstep(0.0, 1.0, progress)
	var goal := lerpf(_height, stand_height, ease)
	var mass := rig.total_mass
	var fy := mass * (Tuning.gravity * lerpf(0.5, 0.92, ease) + 60.0 * (goal - rig.pos[Seg.PELVIS].y) - 14.0 * rig.com_vel.y)
	var force := Vector3(-rig.com_vel.x * 4.0 * mass, clampf(fy, 0.0, mass * 16.0 * s),
		(clampf(-rig.com.z * 60.0, -14.0, 14.0) * smoothstep(0.0, 0.35, progress) - rig.com_vel.z * 9.0) * mass)      # He gets up on the fighting line, wherever he fell.
	var torso := rig.rot[Seg.PELVIS].orthonormalized().slerp(rig.rot[Seg.CHEST].orthonormalized(), 0.5)
	var error := (target * torso.transposed()).get_rotation_quaternion()
	if error.w < 0.0:
		error = -error
	var err_vec := error.get_axis() * error.get_angle() if absf(error.w) < 0.99999 else Vector3.ZERO
	var omega := (rig.ang[Seg.PELVIS] + rig.ang[Seg.CHEST]) * 0.5
	var torque := (err_vec * 260.0 * ease - omega * 45.0).limit_length(320.0 * s) * rig.profile.bulk()
	rig.apply_core_wrench(force, torque, rig.pos[Seg.PELVIS])
	for side in 2:
		var f := Seg.FOOT_L + side * 3
		var delta := ideal_feet[side] + Vector3.UP * (0.05 * (1.0 - ease * ease)) - rig.sole_position(side)
		var pull := (delta * 700.0 - rig.vel[f] * 50.0).limit_length(380.0) * rig.profile.heft()
		rig.bodies[f].apply_central_force(pull * ease)
	var up := torso.y.y
	return progress >= 1.0 and up > 0.9 and rig.pos[Seg.PELVIS].y > stand_height * 0.88 \
		and rig.foot_contact[0] and rig.foot_contact[1] and capture_offset < lerpf(0.03, 0.40, Tuning.stability)
