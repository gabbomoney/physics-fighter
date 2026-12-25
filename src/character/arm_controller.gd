class_name ArmController
extends RefCounted
## Real-time free arm control. Turns the player's continuous drag into a moving
## hand target; IK converts it to joint targets that the arm muscles chase.
## There are no punches here: speed, path and power are whatever the player draws.

const Seg := BodyProfile.Seg
## Neutral hand position relative to its shoulder, fighter axes (forward, up, inward).
const NEUTRAL: Array[Vector3] = [Vector3(0.33, 0.07, 0.05), Vector3(0.25, 0.08, 0.02)]
const GUARD: Array[Vector3] = [Vector3(0.25, 0.19, 0.09), Vector3(0.22, 0.19, 0.08)]
const RETURN_TIME := 0.16             ## Time constant for relaxing back to neutral.

var rig: RagdollRig
var offset: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]       ## Filtered (forward, up).
var hand_target: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]  ## World target.
var extension: Array[float] = [0.0, 0.0]                        ## 0 retracted .. 1 full reach.
var effort: Array[float] = [0.0, 0.0]                           ## 0 relaxed .. 1 driven.
var _local: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]       ## Target in shoulder space.
var _local_vel: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _flare: Array[float] = [0.0, 0.0]                           ## Outward swing from winding up.
var _guard := 0.0
var _ease: Array[float] = [0.0, 0.0]


func _init(p_rig: RagdollRig) -> void:
	rig = p_rig


func reset() -> void:
	for side in 2:
		offset[side] = Vector2.ZERO
		_local[side] = mirror(NEUTRAL[side], side)
		_local_vel[side] = Vector3.ZERO
		_flare[side] = 0.0
		extension[side] = 0.0
		effort[side] = 0.0
	_guard = 0.0


static func mirror(v: Vector3, side: int) -> Vector3:
	# "inward" is +Z for the left arm and -Z for the right arm.
	return Vector3(v.x, v.y, v.z if side == 0 else -v.z)


## aim: world point on the opponent used only for depth alignment.
func update(dt: float, intent: FighterIntent, facing: Basis, aim: Vector3, has_aim: bool) -> void:
	var facing_sign := signf(facing.x.x) if absf(facing.x.x) > 0.01 else 1.0
	_guard = move_toward(_guard, 1.0 if intent.guard else 0.0, dt / 0.12)
	var reach := rig.profile.arm_length() * Tuning.arm_reach
	for side in 2:
		var active := intent.arm_active[side]
		if active:
			var raw := Vector2(intent.arm_offset[side].x * facing_sign, intent.arm_offset[side].y)
			var a := 1.0 if Tuning.arm_smoothing < 0.001 else 1.0 - exp(-dt / Tuning.arm_smoothing)
			offset[side] = offset[side].lerp(raw, a)
		else:
			offset[side] = offset[side].lerp(Vector2.ZERO, 1.0 - exp(-dt / RETURN_TIME))
		effort[side] = move_toward(effort[side], 1.0 if active else 0.0, dt / (0.04 if active else 0.3))

		var guard_here := _guard * (1.0 - effort[side])
		var goal := mirror(NEUTRAL[side], side).lerp(mirror(GUARD[side], side), guard_here)
		goal.x += offset[side].x
		goal.y += offset[side].y

		# Pulling the arm back opens it outward; the flare then decays with a short
		# lag, so a strike launched from a wind-up curves around like a hook.
		var windup := clampf(-offset[side].x / 0.30, 0.0, 1.0)
		var flare_goal := windup * 0.30
		var flare_time := 0.06 if flare_goal > _flare[side] else 0.20
		_flare[side] = lerpf(_flare[side], flare_goal, 1.0 - exp(-dt / flare_time))
		var outward := -1.0 if side == 0 else 1.0
		goal.z += outward * _flare[side]

		# Depth assist: the further the hand extends, the more it lines up with the
		# opponent's centre line. Height and distance are never assisted.
		var shoulder := rig.joint_position(Seg.UPPER_ARM_L + side * 3)
		if has_aim:
			var aim_z := (facing.transposed() * (aim - shoulder)).z
			var align := smoothstep(0.05, 0.28, offset[side].x) * Tuning.depth_assist
			goal.z = lerpf(goal.z, clampf(aim_z, -0.35, 0.35) + outward * _flare[side], align)

		goal = _constrain(goal, reach)
		var before := _local[side]
		_local[side] = before.move_toward(goal, Tuning.arm_speed * dt)
		var v := (_local[side] - before) / dt
		_local_vel[side] = _local_vel[side].lerp(v, 0.5)
		extension[side] = clampf((_local[side].length() - 0.30) / (reach - 0.30), 0.0, 1.0)

		# Springs lag behind a moving target; aiming slightly ahead cancels it.
		var lead := (_local_vel[side] * 0.035).limit_length(0.16)
		hand_target[side] = shoulder + facing * _local[side]
		_drive(side, shoulder, shoulder + facing * _constrain(_local[side] + lead, reach), facing)


## Keeps the target in the region a real arm can occupy.
func _constrain(p: Vector3, reach: float) -> Vector3:
	p.x = maxf(p.x, -0.22)
	var length := p.length()
	if length > reach:
		return p * (reach / length)
	if length < 0.17:
		return (p + Vector3(0.001, 0, 0)).normalized() * 0.17
	return p


func _drive(side: int, shoulder: Vector3, target: Vector3, facing: Basis) -> void:
	var p := rig.profile
	var a := Seg.UPPER_ARM_L + side * 3
	var outward := -1.0 if side == 0 else 1.0
	# Elbow hangs down for straight strikes and lifts sideways when the arm is flared
	# or the hand is above the shoulder.
	var lift := clampf(_flare[side] * 3.5 + maxf(_local[side].y - 0.05, 0.0) * 0.6, 0.0, 0.9)
	var pole := facing * Vector3(-0.35, -1.0 + lift, outward * (0.35 + lift)).normalized()
	var bones := LimbIK.solve(shoulder, target, p.upper_arm * p.scale, (p.forearm + p.hand) * p.scale, pole, 1.0)
	_muscles.aim_world(a, bones[0], 0.035)
	_muscles.aim_relative(a + 1, bones[0], bones[1])
	_muscles.target[a + 2] = Quaternion.IDENTITY
	# In the ballistic phase of a strike the antagonist muscles let go, otherwise the
	# arm would brake itself just before contact.
	var speed := _local_vel[side].length()
	var ease_goal := effort[side] * smoothstep(2.0, 6.0, speed)
	_ease[side] = maxf(ease_goal, _ease[side] - 0.09)
	_muscles.arm_ease[side] = _ease[side]
	_muscles.arm_boost[side] = lerpf(0.75, 1.0, maxf(effort[side], _guard))


var _muscles: MuscleController


func bind_muscles(m: MuscleController) -> void:
	_muscles = m
