class_name FootingController
extends RefCounted
## Gameplay stabiliser: makes a fighter feel planted. On top of the honest balance
## it holds the torso upright, facing the opponent and on the fighting line, using
## external forces scaled by Tuning.stability. It lets go when the fighter is stunned
## or off the ground, so knockdowns are still pure physics.

const Seg := BodyProfile.Seg
const MAX_ACCEL := 42.0
const BODY_SPACE := 0.54          ## Closest pelvis distance; bodies can never swap sides.

var rig: RagdollRig
var strength := 0.0           ## 0..1 authority during this tick.
var _air_time := 0.0


func _init(p_rig: RagdollRig) -> void:
	rig = p_rig


func sense(dt: float, supported: bool, grip: float) -> void:
	_air_time = 0.0 if supported else _air_time + dt
	strength = Tuning.stability * grip * (1.0 - smoothstep(0.12, 0.3, _air_time))


func update(target: Basis, pelvis_height: float, desired_vel: Vector3, lane_z: float,
		foe: RagdollRig, forward: float) -> void:
	if strength < 0.01:
		return
	var mass := rig.total_mass
	# Horizontal: follow the wanted speed; hits still shove the body, but it stops soon.
	var acc := Vector3(
		(desired_vel.x - rig.com_vel.x) * 13.0, 0.0,
		(lane_z - rig.com.z) * 170.0 - rig.com_vel.z * 22.0)
	if foe:
		var gap := (foe.pos[Seg.PELVIS].x - rig.pos[Seg.PELVIS].x) * forward
		if gap < BODY_SPACE:
			# Both fighters do the same, so the push is mutual.
			var closing := maxf((rig.com_vel.x - foe.com_vel.x) * forward, 0.0)
			acc.x = minf(acc.x * forward, 0.0) * forward - forward * ((BODY_SPACE - gap) * 160.0 + closing * 9.0)
	acc = acc.limit_length(MAX_ACCEL)
	if _air_time == 0.0:
		var drop := pelvis_height - rig.pos[Seg.PELVIS].y
		# Going down is a release, coming up is an effort: ducks are quicker.
		acc.y = clampf(150.0 * drop - (10.0 if drop < -0.08 else 17.0) * rig.com_vel.y, -34.0, 10.0)
	# Attitude: upright and turned toward the opponent.
	var torso := rig.rot[Seg.PELVIS].orthonormalized().slerp(rig.rot[Seg.CHEST].orthonormalized(), 0.5)
	var error := (target * torso.transposed()).get_rotation_quaternion()
	if error.w < 0.0:
		error = -error
	var err_vec := error.get_axis() * error.get_angle() if absf(error.w) < 0.99999 else Vector3.ZERO
	var omega := (rig.ang[Seg.PELVIS] + rig.ang[Seg.CHEST]) * 0.5
	var torque := (Vector3(4.0, 3.2, 4.0) * (err_vec * 230.0 - omega * 27.0)).limit_length(560.0) * rig.profile.bulk()
	rig.apply_core_wrench(acc * mass * strength, torque * strength * Tuning.body_mass, rig.com)
