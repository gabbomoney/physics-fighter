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
const LEAD := 0.045                   ## Seconds the arm aims ahead to cancel its own lag.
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
# --- Hand guided by a person. Everything is measured from the pelvis, not from the
# shoulder: the torso turns and leans during a punch and would drag the fist along.
var _held: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]        ## Hand target from the pelvis.
var _anchor: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]      ## Where the hand was at the press.
var _linger: Array[float] = [0.0, 0.0]                          ## Stays put briefly after release.
## 0..1: how far back the hand was pulled before letting go. Loading is what makes a
## punch heavy; quick pokes stay weak.
var load: Array[float] = [0.0, 0.0]
var _launch: Array[float] = [0.0, 0.0]                          ## 0..1: the loaded punch is on its way.
var _from_back: Array[bool] = [false, false]                    ## This press has loaded a punch.
var _fresh: Array[bool] = [true, true]
var _guard := 0.0
var thrust: Array[float] = [0.0, 0.0]                           ## 0..1: a strike is going forward.
var _was_active: Array[bool] = [false, false]
var _press_time: Array[float] = [0.0, 0.0]
var _follow: Array[float] = [0.0, 0.0]                          ## Remaining follow-through (s).
var _follow_to: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _peak: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]        ## Recent drag velocity.
var _commit: Array[float] = [0.0, 0.0]                          ## 0..1: gesture fast enough to be a real strike.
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
		_fresh[side] = true
		_linger[side] = 0.0
	_guard = 0.0


static func mirror(v: Vector3, side: int) -> Vector3:
	# "inward" is +Z for the left arm and -Z for the right arm.
	return Vector3(v.x, v.y, v.z if side == 0 else -v.z)


## aim: world point on the opponent used only for depth alignment.
func update(dt: float, intent: FighterIntent, facing: Basis, foe: RagdollRig, foe_evading := false) -> void:
	var facing_sign := signf(facing.x.x) if absf(facing.x.x) > 0.01 else 1.0
	_guard = move_toward(_guard, 1.0 if intent.guard else 0.0, dt / 0.12)
	var reach := rig.profile.arm_length() * Tuning.arm_reach
	if not assisted:
		for side in 2:
			_guide(side, dt, intent, facing, facing_sign, foe, foe_evading, reach)
		return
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
		load[side] = maxf(windup, load[side] - dt * 1.6)
		var flare_goal := windup * 0.15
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
			goal.z = lerpf(goal.z, clampf(to_aim.z, -0.35, 0.35) + outward * _flare[side], align * Tuning.depth_assist)
			if absf(to_aim.y - goal.y) < 0.45:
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
		goal = _constrain(goal, reach)
		var before := _local[side]
		_local[side] = before.move_toward(goal, Tuning.arm_speed * rig.profile.quickness * lerpf(0.5, 1.0, vigor) * dt)
		var v := (_local[side] - before) / dt
		_local_vel[side] = _local_vel[side].lerp(v, 0.5)
		extension[side] = clampf((_local[side].length() - 0.30) / (reach - 0.30), 0.0, 1.0)

		# Springs lag behind a moving target; aiming slightly ahead cancels it.
		var lead := (_local_vel[side] * 0.035).limit_length(0.16)
		hand_target[side] = shoulder + facing * _local[side]
		_drive(side, shoulder, shoulder + facing * _constrain(_local[side] + lead, reach), facing)


## One finger, one hand: from the moment of the press the fist repeats the finger's
## movement on screen, distance for distance. No target, no lunge, no completion.
func _guide(side: int, dt: float, intent: FighterIntent, facing: Basis, facing_sign: float, foe: RagdollRig,
		foe_evading: bool, reach: float) -> void:
	var to_local := facing.transposed()
	var root := rig.pos[Seg.PELVIS]
	var shoulder := rig.joint_position(Seg.UPPER_ARM_L + side * 3)
	var from_root := to_local * (shoulder - root)
	var outward := -1.0 if side == 0 else 1.0
	var active := intent.arm_active[side] and _blocked[side] <= 0.0
	if active and not _was_active[side]:
		_anchor[side] = to_local * (rig.pos[Seg.HAND_L + side * 3] - root)
		_held[side] = _anchor[side]
		_from_back[side] = false
		load[side] = 0.0
		_last_offset[side] = Vector2.ZERO
		_launch[side] = 0.0
		offset[side] = Vector2.ZERO
	_was_active[side] = active
	_linger[side] = 0.09 if active else maxf(_linger[side] - dt, 0.0)
	var driven := active or _linger[side] > 0.0
	effort[side] = move_toward(effort[side], 1.0 if driven else 0.0, dt / (0.03 if driven else 0.25))

	var goal := _held[side]
	var speed := Tuning.arm_speed * 0.88 * rig.profile.quickness * lerpf(0.72, 1.0, vigor)
	if active:
		var raw := Vector2(intent.arm_offset[side].x * facing_sign, intent.arm_offset[side].y)
		offset[side] = raw if Tuning.arm_smoothing < 0.001 else offset[side].lerp(raw, 1.0 - exp(-dt / Tuning.arm_smoothing))
		goal = _anchor[side] + Vector3(offset[side].x, offset[side].y, 0.0)
		var rate := (offset[side].x - _last_offset[side].x) / dt
		load[side] = maxf(clampf((-offset[side].x - 0.04) / 0.36, 0.0, 1.0), load[side] - dt * 1.6)
		_last_offset[side] = offset[side]
		_launch[side] = move_toward(_launch[side], 1.0, dt / 0.03) if rate > 1.6 else move_toward(_launch[side], 0.0, dt / 0.12)
		# Depth is invisible on a flat screen, so only depth is looked after: in line
		# with the opponent when reaching out, beside the ribs when pulled back.
		if foe:
			if _aim[side] == Vector3.ZERO:
				_aim[side] = foe.pos[Seg.HEAD]
			_aim[side] = _aim[side].lerp(foe.pos[Seg.HEAD], 1.0 - exp(-dt / (PERCEPTION if foe_evading else 0.06)))
			var line := clampf((to_local * (_aim[side] - root)).z, -0.35, 0.35)
			# A punch let go from a wind-up starts coming back in line earlier.
			_from_back[side] = _from_back[side] or offset[side].x < -0.07
			var in_line := smoothstep(0.0, 0.17, offset[side].x)
			if _from_back[side]:
				in_line = maxf(smoothstep(-0.10, 0.08, offset[side].x), _launch[side] * smoothstep(-0.42, -0.12, offset[side].x))
			goal.z = lerpf(goal.z, line, in_line * Tuning.depth_assist)
		goal = from_root + _swing_open(_constrain_free(goal - from_root, reach), outward, _launch[side])
	elif not driven:
		var rest := mirror(NEUTRAL[side], side).lerp(mirror(GUARD[side], side), _guard)
		rest += sway[side] * (1.0 - effort[side]) * (1.0 - 0.6 * _guard)
		goal = from_root + rest
		offset[side] = offset[side].lerp(Vector2.ZERO, 1.0 - exp(-dt / RETURN_TIME))
		speed = lerpf(4.5, 9.0, _guard)
	if _fresh[side]:
		_fresh[side] = false
		_held[side] = goal
	var before := _held[side]
	_held[side] = before.move_toward(goal, speed * dt)
	_local_vel[side] = _local_vel[side].lerp((_held[side] - before) / dt, 0.6)
	_local[side] = _held[side] - from_root
	extension[side] = clampf((_local[side].length() - 0.30) / (reach - 0.30), 0.0, 1.0)
	# A strike is a fist that is really moving forward, whatever the finger drew.
	var forward := (to_local * (rig.vel[Seg.HAND_L + side * 3] - rig.vel[Seg.PELVIS])).x
	thrust[side] = maxf(effort[side] * smoothstep(1.2, 2.6, forward), thrust[side] - dt * 8.0)
	hand_target[side] = shoulder + facing * _local[side]
	var lead := (_local_vel[side] * LEAD).limit_length(0.20)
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


## Loading a punch. A hand cannot travel straight back through its own shoulder: the
## elbow would not know which way to fold. It swings around it instead, opening to the
## side like a real wind-up. Forward position and height, what the player sees, are kept.
func _swing_open(p: Vector3, outward: float, launch: float) -> Vector3:
	p.x = maxf(p.x, -0.29)
	var radius := lerpf(0.28, 0.37, smoothstep(0.05, -0.29, p.x)) * rig.profile.scale * lerpf(1.0, 0.62, launch)
	var free := smoothstep(0.30, 0.08, p.x)      # Nothing changes in front of the body.
	var flat := Vector2(p.x, p.y).length()
	var side := sqrt(maxf(radius * radius - flat * flat, 0.0))
	p.z = lerpf(p.z, outward * maxf(p.z * outward, side), free)
	return p


## Keeps the target in the region a real arm can occupy.
func _constrain(p: Vector3, reach: float) -> Vector3:
	p.x = maxf(p.x, -0.22 if assisted else -0.40)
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
	# A guided arm keeps most of its damping: precision matters more than snap.
	var ease_goal := effort[side] * smoothstep(2.0, 6.0, speed) * (1.0 if assisted else 0.2)
	_ease[side] = maxf(ease_goal, _ease[side] - 0.09)
	_muscles.arm_ease[side] = _ease[side]
	_blocked[side] = maxf(_blocked[side] - 1.0 / Engine.physics_ticks_per_second, 0.0)
	_muscles.arm_boost[side] = maxf(lerpf(1.0, 1.25 if assisted else 2.1, effort[side]), lerpf(1.0, 2.2, _guard * (1.0 - effort[side])))
	_muscles.arm_damping[side] = 1.0 if assisted else lerpf(1.0, 1.25, effort[side])
	_muscles.arm_boost[side] *= rig.profile.quickness * lerpf(0.55 if assisted else 0.8, 1.0, vigor)
	if _blocked[side] > 0.0:
		_muscles.arm_boost[side] = 0.3


var _muscles: MuscleController


func bind_muscles(m: MuscleController) -> void:
	_muscles = m
