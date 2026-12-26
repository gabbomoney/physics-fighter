class_name ArmController
extends RefCounted
## Real-time free arm control. Turns the player's continuous drag into a moving
## hand target; IK converts it to joint targets that the arm muscles chase.
## There are no punches here: speed, path and power are whatever the player draws.

const Seg := BodyProfile.Seg
## Neutral hand position relative to its shoulder, fighter axes (forward, up, inward).
const NEUTRAL: Array[Vector3] = [Vector3(0.33, 0.07, 0.05), Vector3(0.25, 0.08, 0.02)]
const GUARD: Array[Vector3] = [Vector3(0.27, 0.24, 0.12), Vector3(0.23, 0.25, 0.16)]
const FOLLOW_TIME := 0.20             ## A released strike keeps going this long.
const PERCEPTION := 0.42             ## Delay (s) with which the aim follows the opponent.
const RETURN_TIME := 0.11             ## Time constant for relaxing back to neutral.

var rig: RagdollRig
## Computer fighters aim for the opponent. A human never does: the fist goes exactly
## where the finger leads, height and reach included.
var assisted := false
var vigor := 1.0                      ## 0..1 freshness: tired arms are slower and weaker.
var offset: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]       ## Filtered (forward, up).
var hand_target: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]  ## World target.
var extension: Array[float] = [0.0, 0.0]                        ## 0 retracted .. 1 full reach.
var effort: Array[float] = [0.0, 0.0]                           ## 0 relaxed .. 1 driven.
var _local: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]       ## Target in shoulder space.
var _local_vel: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _flare: Array[float] = [0.0, 0.0]                           ## Outward swing from winding up.
## Small idle motion of relaxed hands (metres), set by the fighter.
var sway: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _guard := 0.0
var thrust: Array[float] = [0.0, 0.0]                           ## 0..1: a strike is going forward.
var _was_active: Array[bool] = [false, false]
var _press_time: Array[float] = [0.0, 0.0]
var _follow: Array[float] = [0.0, 0.0]                          ## Remaining follow-through (s).
var _follow_to: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _peak: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]        ## Recent drag velocity.
var _commit: Array[float] = [0.0, 0.0]                          ## 0..1: gesture fast enough to be a real strike.
var _line: Array[float] = [0.0, 0.0]                            ## How much the hand is on the opponent's line.
var _last_offset: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _blocked: Array[float] = [0.0, 0.0]                         ## Arm gone soft after hitting a guard (s).
var _aim: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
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
		thrust[side] = 0.0
		_follow[side] = 0.0
		_aim[side] = Vector3.ZERO
		_was_active[side] = false
		_peak[side] = Vector2.ZERO
	_guard = 0.0


static func mirror(v: Vector3, side: int) -> Vector3:
	# "inward" is +Z for the left arm and -Z for the right arm.
	return Vector3(v.x, v.y, v.z if side == 0 else -v.z)


## aim: world point on the opponent used only for depth alignment.
func update(dt: float, intent: FighterIntent, facing: Basis, foe: RagdollRig, foe_evading := false) -> void:
	var facing_sign := signf(facing.x.x) if absf(facing.x.x) > 0.01 else 1.0
	_guard = move_toward(_guard, 1.0 if intent.guard else 0.0, dt / 0.12)
	var reach := rig.profile.arm_length() * Tuning.arm_reach
	for side in 2:
		var active := intent.arm_active[side]
		_track_release(side, active, intent, facing_sign, dt)
		if _blocked[side] > 0.0:
			offset[side] = offset[side].lerp(Vector2(-0.05, 0.0), 1.0 - exp(-dt / 0.05))
		elif active:
			var raw := Vector2(intent.arm_offset[side].x * facing_sign, intent.arm_offset[side].y)
			var a := 1.0 if Tuning.arm_smoothing < 0.001 else 1.0 - exp(-dt / Tuning.arm_smoothing)
			offset[side] = offset[side].lerp(raw, a)
		elif _follow[side] > 0.0:
			# Continue the gesture the player started; it still is their direction.
			offset[side] = offset[side].move_toward(_follow_to[side], Tuning.arm_speed * dt)
		else:
			offset[side] = offset[side].lerp(Vector2.ZERO, 1.0 - exp(-dt / RETURN_TIME))
		var driven := active or _follow[side] > 0.0
		effort[side] = move_toward(effort[side], 1.0 if driven else 0.0, dt / (0.04 if driven else 0.3))
		thrust[side] = effort[side] * smoothstep(0.08, 0.22, offset[side].x)

		var guard_here := _guard * (1.0 - effort[side])
		var goal := mirror(NEUTRAL[side], side).lerp(mirror(GUARD[side], side), guard_here)
		goal += sway[side] * (1.0 - effort[side]) * (1.0 - 0.6 * _guard)
		goal.x += offset[side].x
		goal.y += offset[side].y

		# Pulling the arm back opens it outward; the flare then decays with a short
		# lag, so a strike launched from a wind-up curves around like a hook.
		var windup := clampf(-offset[side].x / 0.30, 0.0, 1.0)
		var flare_goal := windup * (0.15 if assisted else 0.05)
		var flare_time := 0.06 if flare_goal > _flare[side] else 0.07
		_flare[side] = lerpf(_flare[side], flare_goal, 1.0 - exp(-dt / flare_time))
		var outward := -1.0 if side == 0 else 1.0
		goal.z += outward * _flare[side]

		# Aim assist: an extending hand lines up with the opponent in depth and is drawn
		# to the height of the closest target, head or torso. The opponent is perceived
		# with a human delay, so a dodge really makes the strike miss.
		var shoulder := rig.joint_position(Seg.UPPER_ARM_L + side * 3)
		if foe:
			var rising := (offset[side].y - _last_offset[side].y) / dt
			var wanted := _pick_target(foe, shoulder.y + goal.y + clampf(rising * 0.12, -0.5, 0.5))
			if _aim[side] == Vector3.ZERO:
				_aim[side] = wanted
			_aim[side].x = wanted.x
			# A still opponent is tracked closely; one that is dodging is seen late.
			_aim[side] = _aim[side].lerp(wanted, 1.0 - exp(-dt / (PERCEPTION if foe_evading else 0.05)))
			var to_aim := facing.transposed() * (_aim[side] - shoulder)
			var align := smoothstep(0.05, 0.25, offset[side].x)
			if not assisted:
				# A hand in use rests halfway to the opponent's line and glides onto it while
				# going forward: no sideways jump that could overshoot.
				var goal_line := (0.55 * smoothstep(-0.26, -0.04, offset[side].x) + 0.45 * smoothstep(-0.04, 0.12, offset[side].x)) * effort[side]
				_line[side] = move_toward(_line[side], goal_line, dt * 7.0)
				align = _line[side]
			# Depth cannot be drawn on a flat screen, so it is the one axis always aligned.
			goal.z = lerpf(goal.z, clampf(to_aim.z, -0.35, 0.35) + outward * _flare[side] * (1.0 if assisted else 0.35), align * Tuning.depth_assist)
			if assisted and absf(to_aim.y - goal.y) < 0.45:
				# Punch *through* the centre of the target: a point beyond it on the same
				# line, so running out of reach shortens the arm without bending its path.
				# How far it is thrown depends on the gesture: slow drags stay slow.
				var drive := smoothstep(1.2, 3.0, (offset[side].x - _last_offset[side].x) / dt)
				_commit[side] = 1.0 if _follow[side] > 0.0 else maxf(drive, _commit[side] - dt * 3.0)
				var length := lerpf(goal.length(), maxf(to_aim.length() + 0.08, goal.length()), _commit[side])
				var through := to_aim.normalized() * length
				through.z += outward * _flare[side] * 0.4
				goal = goal.lerp(through, align * Tuning.aim_assist)

		_last_offset[side] = offset[side]
		goal = _constrain(goal, reach) if assisted else _constrain_free(goal, reach)
		var before := _local[side]
		_local[side] = before.move_toward(goal, Tuning.arm_speed * rig.profile.quickness * lerpf(0.5, 1.0, vigor) * dt)
		var v := (_local[side] - before) / dt
		_local_vel[side] = _local_vel[side].lerp(v, 0.5)
		extension[side] = clampf((_local[side].length() - 0.30) / (reach - 0.30), 0.0, 1.0)

		# Springs lag behind a moving target; aiming slightly ahead cancels it.
		var lead := (_local_vel[side] * 0.035).limit_length(0.16)
		if not assisted:
			lead.z *= 0.25
		hand_target[side] = shoulder + facing * _local[side]
		_drive(side, shoulder, shoulder + facing * _constrain(_local[side] + lead, reach), facing)


func is_guarding(side: int) -> bool:
	return _guard > 0.6 and effort[side] < 0.5


## A strike stopped by a guard loses its drive instead of ploughing through.
func on_blocked(side: int) -> void:
	_blocked[side] = 0.22
	_follow[side] = 0.0


## Completes a quick flick in the direction it was drawn. Without this, lifting the
## finger right after a fast gesture would pull the arm back before it extends.
func _track_release(side: int, active: bool, intent: FighterIntent, facing_sign: float, dt: float) -> void:
	_follow[side] = maxf(_follow[side] - dt, 0.0)
	var raw := Vector2(intent.arm_offset[side].x * facing_sign, intent.arm_offset[side].y)
	if active:
		if not _was_active[side]:
			_press_time[side] = 0.0
			_peak[side] = Vector2.ZERO
			_follow[side] = 0.0
		_press_time[side] += dt
		var v := (raw - offset[side]) / maxf(Tuning.arm_smoothing + dt, 0.005)
		_peak[side] = v if v.length() > _peak[side].length() else _peak[side].lerp(Vector2.ZERO, 1.0 - exp(-dt / 0.07))
	elif _was_active[side]:
		# Only a gesture throws a punch; a bare click or tap does nothing.
		if _peak[side].x > 0.9 and raw.x > -0.05:
			var dir := (_peak[side].normalized() + raw.normalized()).normalized()
			_follow_to[side] = raw + dir * maxf(0.50 - raw.length(), 0.0)
			_follow[side] = FOLLOW_TIME
	_was_active[side] = active


static func _pick_target(foe: RagdollRig, height: float) -> Vector3:
	var head := foe.pos[Seg.HEAD]
	var chest := foe.pos[Seg.CHEST].lerp(foe.pos[Seg.ABDOMEN], 0.4)
	# The head is the default; the body has to be asked for with a downward gesture.
	return chest if height < lerpf(chest.y, head.y, 0.22) else head


## Reach limit for a hand-guided arm: keeps the height the player asked for and
## shortens the distance instead, so the fist never drifts from the finger's line.
func _constrain_free(p: Vector3, reach: float) -> Vector3:
	p.y = clampf(p.y, -reach * 0.92, reach * 0.92)
	var flat := sqrt(maxf(reach * reach - p.y * p.y, 0.01))
	# Depth is kept as well, or a fully stretched punch would slide off to one side.
	p.z = clampf(p.z, -flat * 0.75, flat * 0.75)
	p.x = minf(p.x, sqrt(maxf(flat * flat - p.z * p.z, 0.01)))
	return _constrain(p, reach)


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
	_blocked[side] = maxf(_blocked[side] - 1.0 / Engine.physics_ticks_per_second, 0.0)
	_muscles.arm_boost[side] = maxf(lerpf(1.0, 1.25, effort[side]), lerpf(1.0, 2.2, _guard * (1.0 - effort[side])))
	_muscles.arm_boost[side] *= rig.profile.quickness * lerpf(0.55, 1.0, vigor)
	if _blocked[side] > 0.0:
		_muscles.arm_boost[side] = 0.3


var _muscles: MuscleController


func bind_muscles(m: MuscleController) -> void:
	_muscles = m
