class_name ArmController
extends RefCounted
## Hands that go where they are told.
##
## A command is a displacement of the fist from its resting place, in metres on the
## fighting plane: that is all a finger, a mouse or the computer ever sends. The fist is
## pulled to that point by a real, limited force acting between it and the chest (a
## linear drive solved inside the physics engine). Shoulder and elbow only follow, so no
## position is harder to reach than another, and the reaction moves the body for free.

const Seg := BodyProfile.Seg
## Resting and guarding fists, from the pelvis: forward, up, right. [left, right]
const REST: Array[Vector3] = [Vector3(0.33, 0.57, -0.10), Vector3(0.21, 0.60, 0.13)]
## High guard: fists at the temples, forearms upright side by side, elbows in front of the ribs.
const GUARD: Array[Vector3] = [Vector3(0.245, 0.665, -0.075), Vector3(0.195, 0.67, 0.075)]
const GUARD_ELBOW: Array[Vector3] = [Vector3(0.70, -0.72, 0.03), Vector3(0.70, -0.72, 0.03)]   ## Forward, up, outward.
## Shield up to the chin, sword drawn back at the hip and pointing at him.
const SHIELD_GUARD: Array[Vector3] = [Vector3(0.36, 0.56, -0.07), Vector3(0.10, 0.36, 0.33)]
const SHIELD_ELBOW: Array[Vector3] = [Vector3(-0.15, -1.0, 0.10), Vector3(-0.80, -0.45, 0.42)]
## No shield: the blade itself stands across the body.
const SWORD_GUARD: Array[Vector3] = [Vector3(0.16, 0.58, -0.10), Vector3(0.36, 0.44, 0.02)]
const SWORD_ELBOW: Array[Vector3] = [Vector3(0.40, -0.90, 0.05), Vector3(-0.20, -1.0, 0.10)]
## Where an open hand travels when it is beside or behind the body.
const BESIDE := 0.31
const PERCEPTION := 0.42              ## Delay (s) with which a dodging opponent is seen.

# Drive: stiffness N/m, damping N·s/m, force ceiling N.
const DRIVEN := Vector3(7000.0, 250.0, 950.0)
const GUARDING := Vector3(4200.0, 190.0, 700.0)
const RESTING := Vector3(1500.0, 95.0, 230.0)

var rig: RagdollRig
var guard_hands := GUARD              ## Where the hands go while guarding...
var guard_elbows := GUARD_ELBOW       ## ...and which way the elbows point.
var vigor := 1.0                      ## 0..1 freshness. Costs power, never freedom.
var sway: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## How far the torso's own dodge or lean carries the hands along (facing axes).
var carry := Vector3.ZERO

# --- Outputs -----------------------------------------------------------------------
var offset: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]       ## Commanded displacement (forward, up).
var hand_target: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]  ## World point being chased.
var extension: Array[float] = [0.0, 0.0]                        ## 0 at rest .. 1 stretched forward.
var retraction: Array[float] = [0.0, 0.0]                       ## 0 at rest .. 1 pulled fully back.
var effort: Array[float] = [0.0, 0.0]                           ## 0 idle .. 1 commanded.
var thrust: Array[float] = [0.0, 0.0]                           ## 0..1: the fist is flying at the opponent.
var load: Array[float] = [0.0, 0.0]                             ## 0..1: wind-up behind the current punch.

## Ground (m) the body gives forward: what the finger asks beyond the arm's length, plus
## the weight of a loaded punch. It moves the feet, never the path of the fist.
var step_in := 0.0
## Hands that say something instead of fighting (see Mime): from the pelvis, facing axes.
var pose: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var pose_weight := 0.0
var hold := 0.0                       ## Seconds the right hand stays where it is, stuck in something.

var _low: Array[float] = [0.0, 0.0]                             ## How low the fist was cocked, fading.
var _bottom: Array[float] = [0.0, 0.0]                          ## Lowest point of that dip.
var _commit: Array[float] = [0.0, 0.0]                          ## Body weight sent behind the punch.
var _over: Array[float] = [0.0, 0.0]                            ## Demand beyond the arm's length (m).
var _command: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]     ## Filtered target from the pelvis.
var _velocity: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _start: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]       ## Hand at the moment of the press.
var _asked: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]       ## Last displacement the finger gave.
var _finish: Array[float] = [0.0, 0.0]                          ## Time left to complete a flick after lifting (s).
var _since_press: Array[float] = [9.0, 9.0]
var _was_active: Array[bool] = [false, false]
var _spent: Array[float] = [0.0, 0.0]                           ## Drive cut after an impact (s).
var _spent_force: Array[float] = [1.0, 1.0]
var _touching: Array[float] = [0.0, 0.0]                        ## Still pressed against the opponent (s).
var _line_z := 0.0
var _guard := 0.0
var _fresh := true
var _muscles: MuscleController


func _init(p_rig: RagdollRig) -> void:
	rig = p_rig


func bind_muscles(m: MuscleController) -> void:
	_muscles = m


func reset() -> void:
	for side in 2:
		offset[side] = Vector2.ZERO
		extension[side] = 0.0
		retraction[side] = 0.0
		effort[side] = 0.0
		thrust[side] = 0.0
		load[side] = 0.0
		_velocity[side] = Vector3.ZERO
		_since_press[side] = 9.0
		_was_active[side] = false
		_spent[side] = 0.0
		_touching[side] = 0.0
		_low[side] = 0.0
		_commit[side] = 0.0
		_over[side] = 0.0
		_finish[side] = 0.0
	step_in = 0.0
	hold = 0.0
	pose_weight = 0.0
	_guard = 0.0
	_fresh = true


## Falling or lying: nobody steers these arms any more. A conscious man puts his hands
## where he is about to land, one who is out lets them follow the body.
func let_go(facing: Basis, awake: bool, toward: Vector3, stiff := false) -> void:
	var outward := -1.0
	for side in 2:
		offset[side] = Vector2.ZERO
		extension[side] = 0.0
		retraction[side] = 0.0
		effort[side] = 0.0
		thrust[side] = 0.0
		load[side] = 0.0
		_low[side] = 0.0
		_commit[side] = 0.0
		_over[side] = 0.0
		_finish[side] = 0.0
		_was_active[side] = false
		if side == 1:
			outward = 1.0
		if rig.severed[side]:
			continue
		var a := Seg.UPPER_ARM_L + side * 3
		rig.pull_hand(side, rig.pos[a + 2], 0.0, 0.0, 0.0)
		_muscles.arm_boost[side] = 1.0
		_muscles.arm_damping[side] = 1.6
		_muscles.target[a + 2] = Quaternion.IDENTITY
		if awake:
			var reach := (toward * 0.8 + Vector3.DOWN + facing.z * outward * 0.35).normalized()
			var x := reach.cross(facing.z).normalized()
			_muscles.aim_world(a, Basis(-x, -reach, x.cross(reach)).orthonormalized())
			_muscles.target[a + 1] = Quaternion(Vector3.BACK, 0.45)
		else:
			# Loose at the sides, a little open; stiff in front when the lights go out at once.
			_muscles.target[a] = Quaternion(Vector3.BACK, 0.75 if stiff else 0.18) * Quaternion(Vector3.RIGHT, -outward * (0.25 if stiff else 0.42))
			_muscles.target[a + 1] = Quaternion(Vector3.BACK, 0.9 if stiff else 0.5)
	step_in = 0.0
	_guard = 0.0
	_fresh = true


func update(dt: float, intent: FighterIntent, facing: Basis, foe: RagdollRig, foe_evading: bool) -> void:
	var to_local := facing.transposed()
	var root := rig.pos[Seg.PELVIS]
	var facing_sign := signf(facing.x.x) if absf(facing.x.x) > 0.01 else 1.0
	var size := rig.profile.scale
	_guard = move_toward(_guard, 1.0 if intent.guard else 0.0, dt / 0.10)
	if foe:
		var seen := clampf((to_local * (foe.pos[Seg.HEAD] - root)).z, -0.30, 0.30)
		_line_z = lerpf(_line_z, seen, 1.0 - exp(-dt / (PERCEPTION if foe_evading else 0.05)))
	else:
		_line_z = 0.0
	for side in 2:
		_update_hand(side, dt, intent, facing, to_local, root, facing_sign, size)
	step_in = minf(maxf(_over[0] + 0.24 * _commit[0], _over[1] + 0.24 * _commit[1]), 0.42) * size
	_fresh = false


func _update_hand(side: int, dt: float, intent: FighterIntent, facing: Basis, to_local: Basis, root: Vector3,
		facing_sign: float, size: float) -> void:
	var hand := Seg.HAND_L + side * 3
	var outward := -1.0 if side == 0 else 1.0
	if rig.severed[side]:
		# What is left of the arm is held close to the body.
		effort[side] = 0.0
		thrust[side] = 0.0
		load[side] = 0.0
		extension[side] = 0.0
		retraction[side] = 0.0
		offset[side] = Vector2.ZERO
		var stump := (facing * Vector3(-0.35, 1.0, outward * -0.30)).normalized()
		var x := facing.z.cross(stump).normalized() * -1.0
		_muscles.aim_world(Seg.UPPER_ARM_L + side * 3, Basis(x, stump, x.cross(stump)).orthonormalized())
		return
	var active := intent.arm_active[side]
	if side == 1 and hold > 0.0:
		hold -= dt
		active = true
	var fist := to_local * (rig.pos[hand] - root)
	if active and side == 1 and hold > 0.0:
		_finish[side] = 0.0
	elif active:
		_asked[side] = Vector2(intent.arm_offset[side].x * facing_sign, intent.arm_offset[side].y)
		_finish[side] = 0.13 if _commit[side] < 0.5 else 0.20
	elif _finish[side] > 0.0:
		# A thumb flicks and lifts at once: the fist still arrives where the finger got to.
		_finish[side] -= dt
		var there := REST[side].x * size + _asked[side].x
		active = _asked[side].x > 0.12 and (fist.x < there - 0.05 or _commit[side] >= 0.5) and _touching[side] <= 0.0
		if not active:
			_finish[side] = 0.0
	if active and not _was_active[side]:
		_since_press[side] = 0.0
		_start[side] = fist
	_was_active[side] = active
	_since_press[side] += dt
	effort[side] = move_toward(effort[side], 1.0 if active else 0.0, dt / (0.025 if active else 0.20))

	# --- Where should the fist be? ------------------------------------------------------
	var rest := REST[side] * size + carry
	var goal := rest.lerp(guard_hands[side] * size + carry, _guard) + sway[side] * (1.0 - 0.6 * _guard)
	var top_speed := lerpf(5.0, 9.0, _guard)
	if pose_weight > 0.0:
		goal = goal.lerp(pose[side] * size + carry, pose_weight * (1.0 - _guard))
		top_speed = maxf(top_speed, 7.0)
	if active:
		offset[side] = _asked[side]
		var y := offset[side].y
		# Above the head there is nobody to hit; an uppercut ends at the forehead.
		var top := lerpf(0.20, 0.06, _low[side])
		if y > top:
			y = top + 0.14 * (1.0 - exp(-(y - top) / 0.14))
		_low[side] = maxf(clampf((-y - 0.08) / 0.24, 0.0, 1.0), _low[side] - dt * 1.6)
		_bottom[side] = minf(y, _bottom[side]) if _low[side] > 0.0 else y
		# An uppercut travels on an arc: the hips push the rising fist forward.
		var arc := 0.34 * _low[side] * smoothstep(0.03, 0.17, y - _bottom[side]) * smoothstep(-0.25, 0.0, offset[side].x)
		goal = rest + Vector3(offset[side].x + arc, y, 0.0)
		_over[side] = clampf(goal.x / size - 0.62, 0.0, 0.34)
		goal.z = _depth(goal, rest.z, outward, size)
		# If the hand was elsewhere when the finger came down, slide into place.
		goal = _start[side].lerp(goal, smoothstep(0.0, 0.08, _since_press[side]))
		top_speed = Tuning.arm_speed * rig.profile.quickness * lerpf(0.86, 1.0, vigor)
	else:
		offset[side] = offset[side].lerp(Vector2.ZERO, 1.0 - exp(-dt / 0.12))
		_over[side] = 0.0
		_low[side] = 0.0
	var shoulder := rig.joint_position(Seg.UPPER_ARM_L + side * 3)
	var from_root := to_local * (shoulder - root)
	goal = from_root + _within_reach(goal - from_root, rig.profile.arm_length() * Tuning.arm_reach)

	if _fresh:
		_command[side] = goal
	var before := _command[side]
	var smooth := before.lerp(goal, 1.0 - exp(-dt / maxf(Tuning.arm_smoothing, 0.001)))
	_command[side] = before.move_toward(smooth, top_speed * dt)
	_velocity[side] = _velocity[side].lerp((_command[side] - before) / dt, 0.55)
	if rig.profile.fat > Flesh.LEAST:
		_command[side] = _around_belly(side, _command[side], facing, to_local, root, outward)
	hand_target[side] = root + facing * _command[side]

	_describe(side, dt, to_local, size)
	_pull(side, dt, facing, root)
	_shape_arm(side, facing, shoulder, outward)


## Depth is the one thing a finger cannot draw. In front of the body the fist closes on
## the opponent's line; beside or behind it passes outside the ribs.
func _depth(p: Vector3, rest_z: float, outward: float, size: float) -> float:
	var x := (p.x - carry.x) / size
	var ahead := lerpf(rest_z, _line_z, smoothstep(0.17, 0.36, x) * Tuning.depth_assist)
	var in_front := smoothstep(-0.04, 0.17, x)
	return lerpf(outward * BESIDE * size, ahead, in_front)


## A heavy man's hands go around his own belly, never through it.
func _around_belly(_side: int, p: Vector3, facing: Basis, to_local: Basis, root: Vector3, outward: float) -> Vector3:
	var world := root + facing * p
	var free := Flesh.clear(rig, world, 0.062, outward)
	return p if free == world else to_local * (free - root)


## Height is kept as asked; only distance gives way when the arm is fully stretched.
func _within_reach(p: Vector3, reach: float) -> Vector3:
	p.y = clampf(p.y, -reach * 0.97, reach * 0.97)
	var flat := sqrt(maxf(reach * reach - p.y * p.y, 0.0))
	p.z = clampf(p.z, -flat, flat)
	var room := sqrt(maxf(flat * flat - p.z * p.z, 0.0))
	p.x = clampf(p.x, -room, room)
	return p


## Facts about the hand that the rest of the game reads.
func _describe(side: int, dt: float, to_local: Basis, size: float) -> void:
	var hand := Seg.HAND_L + side * 3
	var moved := (_command[side] - REST[side] * size - carry) / size
	# The torso answers to what is asked, not to where the fist already is: a rear hand
	# only gets its reach and speed if hips and shoulder leave together with it.
	var asked := offset[side].x if effort[side] > 0.0 else 0.0
	extension[side] = clampf(maxf(moved.x, asked) / 0.42, 0.0, 1.0)
	retraction[side] = clampf(-moved.x / 0.50, 0.0, 1.0)
	var v := to_local * (rig.vel[hand] - rig.vel[Seg.PELVIS])
	# Straight, hook or uppercut: what counts is a fast fist in front of the body.
	var speed := maxf(v.x, v.y * 0.95) if _command[side].x > 0.12 * size else v.x
	thrust[side] = maxf(effort[side] * smoothstep(2.2, 4.0, speed), thrust[side] - dt * 9.0)
	var wound := clampf(maxf(-moved.x / 0.42, -moved.y / 0.48), 0.0, 1.0) * effort[side]
	load[side] = maxf(wound, load[side] - dt * 1.4)
	var launched := _velocity[side].x + 0.7 * maxf(_velocity[side].y, 0.0)
	if effort[side] < 0.5 or launched < -1.0 or offset[side].x < 0.22 and load[side] < 0.25 and _low[side] < 0.1:
		_commit[side] = 0.0
	elif launched > 3.0:
		_commit[side] = maxf(_commit[side], maxf(load[side], 0.40) + 0.6 * _low[side])


func _pull(side: int, dt: float, facing: Basis, root: Vector3) -> void:
	_spent[side] = maxf(_spent[side] - dt, 0.0)
	_touching[side] = maxf(_touching[side] - dt, 0.0)
	var drive := RESTING.lerp(GUARDING, maxf(_guard, pose_weight * 0.8)).lerp(DRIVEN, effort[side]) * rig.profile.heft()
	var force := drive.z * rig.profile.strength
	if _touching[side] > 0.0:
		force = minf(force, 300.0)       # Leaning on somebody is not hitting him.
	if _spent[side] > 0.0:
		force = minf(force, _spent_force[side])
	var tone := _muscles.tone[MuscleController.Group.ARM_L + side]
	force *= tone * Tuning.arm_strength
	# A limb caught in an impossible pose must give in, not stretch.
	var a := Seg.UPPER_ARM_L + side * 3
	var strain := 0.0
	for seg: int in [a, a + 1, a + 2]:
		strain = maxf(strain, rig.joint_position(seg).distance_to(rig.joint_position_from_parent(seg)))
	force *= 1.0 - 0.95 * smoothstep(0.012, 0.040, strain)
	# The drive resists motion relative to the chest, which turns, leans and gets hit.
	# Aiming ahead by exactly that lag makes the fist ride on the command: no trailing,
	# and a twisting torso does not drag the hand off its line.
	var point := root + facing * _command[side]
	var wanted_vel := facing * _velocity[side] + rig.vel[Seg.PELVIS]
	var chest_vel := rig.vel[Seg.CHEST] + rig.ang[Seg.CHEST].cross(point - rig.pos[Seg.CHEST])
	var world := point + wanted_vel * dt + (wanted_vel - chest_vel).limit_length(16.0) * (drive.y / drive.x)
	rig.pull_hand(side, world, drive.x, drive.y, force)


## Joint springs no longer place the hand: they only keep the elbow where a boxer's
## elbow would be, given where the fist really is.
func _shape_arm(side: int, facing: Basis, shoulder: Vector3, outward: float) -> void:
	var p := rig.profile
	var a := Seg.UPPER_ARM_L + side * 3
	var fist := rig.pos[a + 2]
	var local := facing.transposed() * (fist - shoulder)
	# Low for straights and uppercuts, lifted and open for hooks and high hands.
	var open := smoothstep(0.02, 0.24, local.z * outward)
	var lift := clampf(0.75 * open * smoothstep(-0.25, 0.05, local.y) + 0.6 * smoothstep(0.05, 0.35, local.y), 0.0, 0.95)
	var wide := maxf(p.fat - Flesh.LEAST, 0.0)      # Elbows rest on the sides, not inside them.
	var pole := facing * Vector3(-0.45, -1.0 + lift, outward * (0.30 + lift + 0.9 * wide)).normalized()
	# Closed: from every other pose the elbows come in as the guard goes up.
	var closed := _guard * (1.0 - effort[side])
	if closed > 0.0:
		var e := guard_elbows[side]
		pole = pole.lerp(facing * Vector3(e.x, e.y, outward * e.z).normalized(), closed).normalized()
	var bones := LimbIK.solve(shoulder, fist, p.upper_arm * p.scale, (p.forearm + p.hand) * p.scale, pole, 1.0)
	_muscles.aim_world(a, bones[0])
	_muscles.aim_relative(a + 1, bones[0], bones[1])
	_muscles.target[a + 2] = Quaternion.IDENTITY
	_muscles.arm_boost[side] = lerpf(lerpf(0.8, 2.2, _guard), 0.45, effort[side])
	_muscles.arm_damping[side] = lerpf(0.8, 0.22, effort[side])


## 0..1: how low this fist was cocked a moment ago (an uppercut when it rises).
func dip(side: int) -> float:
	return _low[side]


func is_guarding(side: int) -> bool:
	return _guard > 0.6 and effort[side] < 0.5


func guard_amount() -> float:
	return _guard


## The fist met something. It loses its drive for an instant, as a real one does, but the
## command stays alive: control is never taken away.
func on_contact(side: int, against_guard: bool) -> void:
	if _touching[side] <= 0.0:
		_spent[side] = 0.16 if against_guard else 0.09
		_spent_force[side] = 40.0 if against_guard else 110.0
	_touching[side] = 0.10
