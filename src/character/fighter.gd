class_name Fighter
extends Node3D
## Character physics controller: owns one body and runs its control loop in a
## fixed order every physics tick. Holds the stability state machine and "shock".

signal state_changed(state: State)
signal landed(speed: float)            ## The body has met the floor.
signal stood                           ## Back on his feet after a fall.

enum State { STABLE, STUMBLING, FALLING, DOWN, RISING }

const CLOSE_ENOUGH := 0.60             ## Pelvis to pelvis: a punch steps in no further.
const Seg := BodyProfile.Seg
const Group := MuscleController.Group
const STATE_NAMES: Array[String] = ["Stabile", "Sbilanciato", "In caduta", "A terra", "Si rialza"]

const LANE_SLIP := 0.24               ## Metres a slip moves off the fighting line.
const SHOCK_RECOVERY := 0.42          ## Muscle control regained per second.

@export var profile: BodyProfile
@export_range(0, 1) var team := 0
@export var spawn_x := -0.6
@export var auto_recover := true
## Knocked out: the legs stay gone until the next reset.
var knocked_out := false
var squat := 0.0                       ## Metres lower than usual (training).
var gear: Gear                         ## Sword, shield and armour, or null.
var grab := Vector3.INF                ## Something on the ground his right hand is going for.
var grit := 1.0                        ## Shock taken from a blow: a fresh man has a hard chin (set by the rules).
## Breathing, bouncing on the toes, loose hands. Off in tests, which need stillness.
var lively := false
var _life := 0.0

var intent := FighterIntent.new()
var visual: BodyVisual                ## Optional skin; gameplay never depends on it.
var opponent: Fighter
var state := State.STABLE
var rig: RagdollRig
var muscles: MuscleController
var arms: ArmController
var steps: StepController
var legs: LegController
var balance: BalanceController
var recovery: RecoveryController
var footing: FootingController
var wall: WallSense                   ## What he has behind his back.
var facing_yaw := 0.0
var torso_target := Basis.IDENTITY
## Loss of muscle control caused by impacts, 0..1. Decays over time.
var shock := 0.0
var leg_shock := 0.0
var poise := 0.0                       ## Seconds in which whoever has just got up is hard to put down again.
var control_usec := 0.0               ## Smoothed cost of this controller per tick.

var _state_time := 0.0
var _breather := 0.9                  ## Time spent on the canvas before trying to get up (s).
## A gesture (see Mime): how much of it, and what it asks of trunk and head.
var act := 0.0
var act_yaw := 0.0
var act_lean := 0.0
var act_sink := 0.0
var act_nod := 0.0
var act_look := 0.0
## What the last blow does to the posture, on top of what the solver already did: how far
## the shoulders are thrown back (+) or folded over the belly (-), turned, and sunk. A spring.
var _whip := Vector3.ZERO
var _whip_goal := Vector3.ZERO
var _whip_left := 0.0
var _loose_neck := 0.0
var _clutch := 0.0                     ## Seconds an idle hand stays on the place that hurts.
var _crouch := 0.0
var _lean := 0.0
var _carry_lean := 0.0
var _advance := 0.0                    ## Ground gained by the current punch (m).
var _dodge := Vector2.ZERO             ## Current dodge, fighter axes (forward, up).
var _dash := 0.0                       ## Burst speed left from a dodge.
var _was_dodging := false
var _limp := 0.0
var _plank := false                    ## Out on his feet: he goes down in one piece.
var _struck := Vector3.ZERO            ## Where the last blow was sending him.
var _on_floor := false
var _down_speed := 0.0
var _tilt := 0.0                       ## How long the body has been past the point of falling.
var _walk := 0.0                       ## Walking speed after acceleration limits.


func _ready() -> void:
	if profile == null:
		profile = BodyProfile.new()
	rig = RagdollRig.new()
	rig.name = "Rig"
	add_child(rig)
	rig.build(profile, team)
	muscles = MuscleController.new(rig)
	arms = ArmController.new(rig)
	arms.bind_muscles(muscles)
	legs = LegController.new(rig, muscles)
	balance = BalanceController.new(rig)
	steps = StepController.new(rig, balance)
	recovery = RecoveryController.new(rig)
	footing = FootingController.new(rig)
	wall = WallSense.new(self)
	Tuning.changed.connect(func(param: StringName) -> void:
		if param == &"body_mass":
			rig.refresh_mass())
	reset()


func stand_height() -> float:
	return profile.straight_pelvis_height() - profile.stance_drop * profile.scale


## Holding something long: distances and guards change.
func bladed() -> bool:
	return gear != null and gear.bladed()


func facing_basis() -> Basis:
	return Basis(Vector3.UP, facing_yaw)


func reset() -> void:
	var foe_x := opponent.spawn_x if opponent else spawn_x + (1.0 if team == 0 else -1.0)
	facing_yaw = 0.0 if foe_x >= spawn_x else PI
	knocked_out = false
	squat = 0.0
	grab = Vector3.INF
	grit = 1.0
	arms.vigor = 1.0
	shock = 0.0
	leg_shock = 0.0
	poise = 0.0
	_whip = Vector3.ZERO
	_whip_goal = Vector3.ZERO
	_whip_left = 0.0
	_loose_neck = 0.0
	_clutch = 0.0
	act = 0.0
	_crouch = 0.0
	_lean = 0.0
	_dodge = Vector2.ZERO
	_dash = 0.0
	_limp = 0.0
	_plank = false
	_on_floor = false
	rig.hold_shoulders(0.0)
	_walk = 0.0
	intent.clear()
	rig.mend()
	_place_in_stance()
	_advance = 0.0
	arms.reset()
	legs.reset()
	steps.reset()
	balance.reset()
	wall.reset()
	_set_state(State.STABLE)
	rig.set_arm_self_collision(false)


func _place_in_stance() -> void:
	var facing := facing_basis()
	var pelvis := Vector3(spawn_x, stand_height(), 0.0)
	var o: Array[Basis] = []
	o.resize(Seg.COUNT)
	o.fill(facing)
	var pelvis_rot := facing * Basis(Vector3.UP, _pelvis_yaw())
	var chest_rot := facing * Basis(Vector3.UP, _chest_yaw())
	o[Seg.PELVIS] = pelvis_rot
	o[Seg.ABDOMEN] = pelvis_rot.slerp(chest_rot, 0.5)
	o[Seg.CHEST] = chest_rot
	# First pass places the torso so hips and shoulders are known.
	rig.teleport(pelvis, o)
	var offsets := [profile.lead_foot_offset, profile.rear_foot_offset]
	for side in 2:
		var off: Vector2 = offsets[side]
		var foot := facing * _foot_yaw(side)
		var l := Seg.THIGH_L + side * 3
		var ankle := Vector3(spawn_x, 0, 0) + facing * Vector3(off.x, 0, off.y) * profile.scale \
			+ foot * _ankle_from_sole()
		var leg := LimbIK.solve(rig.joint_position(l), ankle, profile.thigh * profile.scale,
			profile.shin * profile.scale, foot.x, -1.0)
		o[l] = leg[0]
		o[l + 1] = leg[1]
		o[l + 2] = foot
		var a := Seg.UPPER_ARM_L + side * 3
		var shoulder := rig.joint_position_from_parent(a)
		var hand := pelvis + facing * (ArmController.REST[side] * profile.scale)
		var pole := facing * Vector3(-0.35, -1.0, -0.35 if side == 0 else 0.35)
		var arm := LimbIK.solve(shoulder, hand, profile.upper_arm * profile.scale,
			(profile.forearm + profile.hand) * profile.scale, pole, 1.0)
		o[a] = arm[0]
		o[a + 1] = arm[1]
		o[a + 2] = arm[1]
	rig.teleport(pelvis, o)


func _ankle_from_sole() -> Vector3:
	return Vector3(-0.055, 0.08, 0.0) * profile.scale


func _foot_yaw(side: int) -> Basis:
	return Basis(Vector3.UP, -0.15 if side == 0 else -0.75)


## Bladed stance: hips and shoulders turned away. The torso winds up with a loaded hand
## and opens with a stretching one; the fist's own path does not depend on it.
func _pelvis_yaw() -> float:
	if arms == null:
		return -0.42
	return -0.42 + legs.effort[1] * (0.25 + 0.70 * legs.extension[1]) - legs.effort[0] * 0.45 * legs.extension[0] + arms.extension[1] * 0.62 - arms.extension[0] * 0.12 - arms.retraction[1] * 0.22 + arms.retraction[0] * 0.28


func _chest_yaw() -> float:
	if arms == null:
		return -0.45
	return -0.45 + legs.effort[1] * 0.45 * legs.extension[1] - legs.effort[0] * 0.30 * legs.extension[0] + arms.extension[1] * 1.15 - arms.extension[0] * 0.30 - arms.retraction[1] * 0.55 + arms.retraction[0] * 0.75


func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	rig.sense()
	if not rig.is_finite_state():
		push_error("Fighter %s: non-finite state, resetting" % name)
		reset()
		return
	_state_time += dt
	shock = move_toward(shock, 0.0, dt * SHOCK_RECOVERY)
	leg_shock = move_toward(leg_shock, 0.0, dt * 1.6)
	poise = maxf(poise - dt, 0.0)
	_update_facing(dt)
	_update_posture_inputs(dt)
	var controlled := state == State.STABLE or state == State.STUMBLING
	var walk_goal := intent.move.x * Tuning.move_speed * (1.0 - shock) * (1.0 - 0.65 * leg_shock) * (0.0 if legs.side >= 0 else 1.0) if controlled else 0.0
	_walk = move_toward(_walk, walk_goal, dt * 14.0)
	var thrown := wall.update(dt, controlled)
	# A man flying backwards does not walk forward.
	_walk *= 1.0 - clampf(absf(thrown) * 0.25, 0.0, 1.0) if thrown != 0.0 else 1.0
	var desired_vel := Vector3(thrown + _walk + (_dash + _step_in(dt)) * facing_basis().x.x, 0, 0) if controlled else Vector3.ZERO

	balance.sense(dt, steps, desired_vel)
	footing.sense(dt, balance.supported, 1.0 - _buckle() if controlled else 0.0)
	var foe_rig := opponent.rig if opponent and opponent.state < State.FALLING else null
	steps.lift(legs.update(dt, intent, facing_basis(), foe_rig, controlled and _buckle() < 0.4 and _dodge.length() < 0.3, arms.vigor))
	steps.update(dt, facing_basis(), desired_vel, controlled, footing.strength)
	_update_state()
	_update_tone(dt)
	_update_spine()
	_update_arms(dt)
	_update_legs()
	if controlled:
		_update_balance(dt, desired_vel)
	elif state == State.RISING:
		if recovery.update(dt, torso_target, stand_height() - 0.05, steps.ideal, balance.capture_offset):
			steps.reset()
			balance.reset()
			_set_state(State.STABLE)
			poise = 6.0
			stood.emit()
	elif state == State.FALLING and absf(rig.com.z) > 0.30 and rig.com.z * rig.com_vel.z > 0.0:
		# He falls where he fought, not at the feet of the public.
		for seg: int in [Seg.PELVIS, Seg.ABDOMEN, Seg.CHEST]:
			rig.bodies[seg].apply_central_force(Vector3(0, 0, -rig.com_vel.z * 7.0 * rig.total_mass / 3.0))
	rig.flush_core_wrench()
	muscles.apply()
	control_usec = lerpf(control_usec, float(Time.get_ticks_usec() - t0), 0.02)


# --- Intent -> posture -----------------------------------------------------------

func _update_facing(dt: float) -> void:
	if opponent and state != State.FALLING and state != State.DOWN:
		var dx := opponent.rig.pos[Seg.PELVIS].x - rig.pos[Seg.PELVIS].x
		if absf(dx) > 0.15:
			var wanted := 0.0 if dx > 0.0 else PI
			facing_yaw = move_toward(facing_yaw, wanted, dt * 9.0)


func _update_posture_inputs(dt: float) -> void:
	var f := facing_basis().x.x
	var dodging := intent.dodge.length() > 0.1
	var wanted := Vector2(intent.dodge.x * f, intent.dodge.y)
	if dodging:
		wanted /= maxf(absf(wanted.x), absf(wanted.y))   # Diagonals do both moves fully.
	_dodge = _dodge.lerp(wanted, 1.0 - exp(-dt / (0.03 if dodging else 0.10)))
	if dodging and not _was_dodging and wanted.x > 0.6 and wall.can_escape():
		wall.escape()
	if dodging and not _was_dodging:
		# Ducking gives a little ground, or the head would bump the opponent's gloves.
		_dash = wanted.x * 4.0 - maxf(-wanted.y, 0.0) * (1.0 - absf(wanted.x)) * 1.8
	_was_dodging = dodging
	_dash = move_toward(_dash, 0.0, dt * 13.0)
	var crouch_goal := clampf(-intent.move.y, 0.0, 1.0) * 0.26 + maxf(-_dodge.y, 0.0) * 0.49 + absf(_dodge.x) * 0.04
	crouch_goal = minf(crouch_goal, 0.50) + squat + (0.20 if wall.passing > 0.0 else 0.0)
	var reach_lean := maxf(arms.extension[0] * 0.10, arms.extension[1] * 0.14) + arms.step_in * 0.35
	# The torso leans away from a leg that goes up, and into one that is drawn back.
	var kicking := maxf(legs.effort[0], legs.effort[1])
	reach_lean -= kicking * (0.05 + 0.62 * legs.height * maxf(legs.extension[0], legs.extension[1]))
	var lean_goal := 0.06 + clampf(intent.move.y, 0.0, 1.0) * 0.28 + reach_lean \
		+ _dodge.x * 0.50 + maxf(-_dodge.y, 0.0) * 0.14 + clampf(-intent.move.y, 0.0, 1.0) * 0.22 + intent.move.x * f * 0.05
	# Thrown backwards, the shoulders go first; against a wall they stay there a moment.
	lean_goal -= wall.reel()
	# Dodging and crouching carry the hands along; the lean of a punch does not.
	var own_lean := lean_goal - reach_lean - 0.06
	_carry_lean = lerpf(_carry_lean, own_lean, 1.0 - exp(-dt / (0.02 if dodging else 0.07)))
	arms.carry = Vector3(sin(_carry_lean) * 0.44, (cos(_carry_lean) - 1.0) * 0.44, -0.18 * maxf(_dodge.y, 0.0) * f) * profile.scale
	if lively and state == State.STABLE:
		_life += dt
		var tired := 1.0 - arms.vigor
		# Fresh fighters bounce; tired ones heave.
		crouch_goal += 0.012 + 0.011 * (1.0 - tired) * sin(_life * 10.5) + 0.010 * tired * sin(_life * 4.2) + 0.035 * tired
		lean_goal += 0.018 * sin(_life * 1.3) + (0.05 + 0.05 * sin(_life * 4.2)) * tired
		for side in 2:
			var phase := _life * 2.3 + side * 2.1
			arms.sway[side] = Vector3(0.022 * sin(phase), 0.018 * sin(phase * 1.7 + 0.6) - 0.05 * tired, 0.010 * cos(phase))
	# Dodges are reflexes: no smoothing on the way in.
	_update_whip(dt)
	crouch_goal += _whip.z + act * act_sink
	lean_goal += act * act_lean
	_crouch = lerpf(_crouch, crouch_goal, 1.0 - exp(-dt / (0.02 if dodging else 0.08)))
	_lean = lerpf(_lean, lean_goal, 1.0 - exp(-dt / (0.02 if dodging else 0.07)))


## Takes a blow with the whole body. force 0..1, dip 0..1: from below, side: which way the
## fist was crossing. Whoever is steering keeps his hands: only the trunk and the neck go.
func flinch(seg: int, way: Vector3, force: float, dip: float, side: float) -> void:
	if force < 0.08 or state >= State.FALLING:
		return
	var f := facing_basis()
	var own := 0.55 if team == 0 else 1.0       # The player sees through his own eyes: less.
	if seg in [Seg.HEAD, Seg.NECK]:
		_whip_goal = Vector3(0.15 + 0.17 * dip, 0.42 * side * (1.0 - dip), 0.0) * force * own
		_whip_left = 0.07 + 0.09 * force
		_loose_neck = maxf(_loose_neck, 0.10 + 0.22 * force)
		# The chin goes first: back, round, or up.
		var spin := f * Vector3(0.0, -side * (1.0 - dip) * 9.0, 7.0 + 6.0 * dip) * force
		rig.bodies[Seg.HEAD].angular_velocity += spin
		rig.bodies[Seg.NECK].angular_velocity += spin * 0.4
		rig.bodies[Seg.HEAD].apply_central_impulse((way * 0.9 + Vector3.UP * 0.8 * dip) * rig.masses[Seg.HEAD] * force)
	elif seg in [Seg.ABDOMEN, Seg.CHEST, Seg.PELVIS]:
		var low := 1.0 if seg == Seg.ABDOMEN else 0.45
		_whip_goal = Vector3(-0.50 * low, 0.16 * side, 0.085 * low) * force * own
		_whip_left = 0.12 + 0.20 * force * low
		_loose_neck = maxf(_loose_neck, 0.12 * force)
		if team == 1 and low == 1.0 and force > 0.55:
			_clutch = 0.25 + 0.30 * force


func _update_whip(dt: float) -> void:
	_whip_left -= dt
	_loose_neck = maxf(_loose_neck - dt, 0.0)
	_clutch = maxf(_clutch - dt, 0.0)
	if _whip_left > 0.0:
		_whip = _whip.lerp(_whip_goal, 1.0 - exp(-dt / 0.022))
	elif _whip != Vector3.ZERO:
		_whip = _whip.lerp(Vector3.ZERO, 1.0 - exp(-dt / 0.13))
		if _whip.length_squared() < 1e-6:
			_whip = Vector3.ZERO


func _update_spine() -> void:
	var facing := facing_basis()
	# Leaning forward is a negative rotation about the fighter's right axis.
	var pitch := Basis(Vector3.BACK, -_lean + _whip.x)
	var pelvis := facing * Basis(Vector3.BACK, -_lean * 0.55 - _whip.x * 0.25) * Basis(Vector3.UP, lerpf(_pelvis_yaw(), act_yaw * 0.45, act) + _whip.y * 0.25)
	var chest := facing * pitch * Basis(Vector3.UP, lerpf(_chest_yaw(), act_yaw, act) + _whip.y)
	# Slipping off the line tilts the whole torso toward the background.
	var slip := Basis(Vector3.RIGHT, -0.42 * maxf(_dodge.y, 0.0))
	pelvis = slip * pelvis
	chest = slip * chest
	torso_target = pelvis.slerp(chest, 0.5)
	var head := facing * Basis(Vector3.UP, act * act_look) * Basis(Vector3.BACK, -0.10 - _guard_tuck() + act * act_nod)
	if state == State.FALLING or state == State.DOWN:
		# Relaxed, slightly curled body relative to itself: no world reference.
		for seg: int in [Seg.ABDOMEN, Seg.CHEST, Seg.NECK, Seg.HEAD]:
			muscles.target[seg] = Quaternion(Vector3.BACK, -0.12)
		return
	muscles.aim_world(Seg.ABDOMEN, pelvis.slerp(chest, 0.5))
	muscles.aim_world(Seg.CHEST, chest)
	muscles.aim_world(Seg.NECK, chest.slerp(head, 0.5))
	muscles.aim_world(Seg.HEAD, head)


func _guard_tuck() -> float:
	return 0.22 if intent.guard else 0.0


## Both arms and legs, by limb: 0 left arm, 1 right arm, 2 left leg, 3 right leg.
func limb_load(limb: int) -> float:
	return arms.load[limb] if limb < 2 else legs.load[limb - 2]


func limb_thrust(limb: int) -> float:
	return arms.thrust[limb] if limb < 2 else legs.thrust[limb - 2]


func _update_arms(dt: float) -> void:
	var foe := opponent.rig if opponent and opponent.state < State.FALLING else null
	var falling := state == State.FALLING or state == State.DOWN
	rig.hold_shoulders(smoothstep(0.0, 1.0, _limp) if falling else 0.0)
	if falling:
		var way := Vector3(rig.com_vel.x, 0.0, rig.com_vel.z).limit_length(1.0)
		arms.let_go(facing_basis(), not knocked_out and state == State.FALLING, way, _plank and _limp < 0.5)
	else:
		if _clutch > 0.0 and act <= 0.0:
			# Where it hurts, for as long as it hurts.
			arms.pose = [Vector3(0.17, 0.20, -0.05), Vector3(0.17, 0.17, 0.07)]
			arms.pose_weight = smoothstep(0.0, 0.12, _clutch)
		elif act <= 0.0:
			arms.pose_weight = 0.0
		arms.update(dt, intent, facing_basis(), foe, opponent != null and opponent._dodge.length() > 0.2)
		if grab != Vector3.INF and not rig.severed[1]:
			var shoulder := rig.joint_position(Seg.UPPER_ARM_R)
			rig.pull_hand(1, shoulder + (grab - shoulder).limit_length(profile.arm_length() * 0.97), 2600.0, 140.0, 420.0)
	if opponent:
		rig.set_legs_catch(opponent.rig, bladed() or opponent.arms.guard_amount() > 0.4 or state >= State.FALLING or opponent.state >= State.FALLING)
		rig.set_arms_solid(bladed() or arms.guard_amount() > 0.4 or opponent.arms.guard_amount() > 0.4 or state >= State.FALLING or opponent.state >= State.FALLING)


## The body goes with the hand: forward while the punch asks for it, back afterwards.
func _step_in(dt: float) -> float:
	var goal := maxf(arms.step_in, legs.step_in) * (1.0 - shock)
	if opponent and goal > _advance:
		var f := facing_basis().x.x
		var closing := maxf((rig.com_vel.x - opponent.rig.com_vel.x) * f, 0.0)
		# A moving body needs room to stop.
		if absf(opponent.rig.pos[Seg.PELVIS].x - rig.pos[Seg.PELVIS].x) - closing * 0.09 < (CLOSE_ENOUGH if not bladed() else 0.32 + float(gear.weapon.reach)):
			goal = _advance
	var before := _advance
	_advance = move_toward(_advance, goal, dt * (3.4 if goal > _advance else 1.3))
	return (_advance - before) / dt


func _update_legs() -> void:
	var facing := facing_basis()
	for side in 2:
		var l := Seg.THIGH_L + side * 3
		if state == State.FALLING or state == State.DOWN:
			# A plank keeps its knees; everybody else folds, one leg more than the other.
			var fold := 0.0 if _plank and _limp < 0.5 else (1.0 if side == 0 else 0.55)
			muscles.target[l] = Quaternion(Vector3.BACK, 0.55 * fold)
			muscles.target[l + 1] = Quaternion(Vector3.BACK, -0.06 - 0.85 * fold)
			muscles.target[l + 2] = Quaternion.IDENTITY
			continue
		if side == legs.side:
			continue
		var foot := facing * _foot_yaw(side)
		var sole := steps.foot_ref[side]
		var ankle := sole + foot * _ankle_from_sole()
		var knee_dir := (foot.x + facing.x * 0.5).normalized()
		var leg := LimbIK.solve(rig.joint_position(l), ankle, profile.thigh * profile.scale,
			profile.shin * profile.scale, knee_dir, -1.0)
		muscles.aim_world(l, leg[0])
		muscles.aim_relative(l + 1, leg[0], leg[1])
		muscles.aim_world(l + 2, foot)


func _update_balance(dt: float, desired_vel: Vector3) -> void:
	var facing := facing_basis()
	# Weight transfer: the centre of mass moves toward the lead foot when striking,
	# back when an arm is loaded or when slipping a punch.
	var shift := 0.07 * maxf(arms.extension[0], arms.extension[1]) + 0.05 * clampf(intent.move.y, 0.0, 1.0)
	shift -= 0.05 * maxf(arms.retraction[0], arms.retraction[1])
	shift += _dodge.x * 0.12
	var center := (rig.sole_position(0) + rig.sole_position(1)) * 0.5
	center.y = 0.0
	center += facing.x * shift
	center.z = lerpf(center.z, 0.0, 0.35)
	var loaded := steps.weight_on()
	if loaded >= 0:
		center = rig.sole_position(loaded)
	center.y = rig.com.y
	var height := stand_height() - _crouch * profile.scale
	# Wide stances physically lower the hips: never ask for more than the legs' length.
	for side in 2:
		if steps.is_planted(side):
			var hip := rig.joint_position(Seg.THIGH_L + side * 3)
			var sole := rig.sole_position(side)
			var dx := Vector2(hip.x - sole.x, hip.z - sole.z).length()
			var leg := profile.leg_length() * 0.985
			var limit := sqrt(maxf(leg * leg - dx * dx, 0.05)) + (profile.ankle_height + 0.05) * profile.scale
			height = minf(height, limit)
	balance.update(dt, torso_target, height, center, desired_vel)
	footing.update(torso_target, height, desired_vel, -LANE_SLIP * maxf(_dodge.y, 0.0) + wall.lane(),
		opponent.rig if opponent and opponent.state < State.FALLING and not wall.apart() else null, facing.x.x)


# --- Stability -------------------------------------------------------------------

func _update_state() -> void:
	var up := rig.rot[Seg.PELVIS].y.y * 0.5 + rig.rot[Seg.CHEST].y.y * 0.5
	# Measured against the posture the player asked for: ducking is not falling.
	var height := rig.pos[Seg.PELVIS].y / (stand_height() - _crouch * profile.scale)
	match state:
		State.STABLE, State.STUMBLING when knocked_out:
			_set_state(State.FALLING)          # The lights are out: nothing holds him up.
		State.STABLE, State.STUMBLING:
			# Beyond the longest stride no step can catch the body any more.
			var lost := balance.runaway > 0.72 * profile.scale * Tuning.balance_strength * (1.0 + 4.0 * footing.strength)
			var toppling := height < 0.58 or up < 0.45 or lost
			# A planted fighter who is not stunned gets the time to straighten up:
			# folding for a moment is not falling.
			var steady := footing.strength > 0.5 and _buckle() < 0.15
			_tilt = _tilt + get_physics_process_delta_time() if toppling else 0.0
			if toppling and (not steady or _tilt > 1.1):
				_set_state(State.FALLING)
			elif balance.capture_offset > 0.10 + footing.strength * 2.0:
				_set_state(State.STUMBLING)
			elif state == State.STUMBLING and balance.capture_offset < 0.02 and _state_time > 0.25:
				_set_state(State.STABLE)
		State.FALLING:
			_down_speed = maxf(_down_speed, -rig.com_vel.y)
			if not _on_floor and rig.com.y < stand_height() * 0.42:
				_on_floor = true
				landed.emit(_down_speed)
			if _state_time > 0.5 and rig.com_vel.length() < 0.35:
				_set_state(State.DOWN)
		State.DOWN:
			if auto_recover and not knocked_out and _state_time > _breather and shock < 0.45 and Tuning.balance_strength > 0.05:
				recovery.begin()
				_set_state(State.RISING)
		State.RISING:
			if _state_time > 6.0:
				_set_state(State.DOWN)


func _set_state(next: State) -> void:
	if state == next:
		return
	# Arms that catch on the own chest feel broken; a limp body must not pass through itself.
	rig.set_arm_self_collision(not bladed() and (next == State.FALLING or next == State.DOWN))
	state = next
	_state_time = 0.0
	if next == State.FALLING:
		_on_floor = false
		_down_speed = 0.0
	if next == State.DOWN:
		_breather = randf_range(0.55, 1.3) + shock * randf_range(0.4, 1.2)
	state_changed.emit(state)


## The legs give way halfway up.
func collapse() -> void:
	knocked_out = true
	_plank = false
	if state == State.RISING:
		_set_state(State.FALLING)


## 0 = legs hold, 1 = legs gone. Only a badly stunned fighter gets here.
func _buckle() -> float:
	return 1.0 if knocked_out else smoothstep(0.60, 0.90, shock)


func _update_tone(dt: float) -> void:
	var falling := state == State.FALLING or state == State.DOWN
	if _plank and falling and not _on_floor and _state_time < 0.95:
		# Rigid for a moment, tipping over the heels.
		for group in Group.COUNT:
			muscles.tone[group] = 0.55
		balance.activation = 0.0
		var tip := clampf(1.0 - _state_time / 0.30, 0.0, 1.0)
		rig.bodies[Seg.CHEST].apply_central_force(_struck * rig.total_mass * 5.5 * tip)
		return
	_limp = move_toward(_limp, 1.0 if falling else 0.0, dt / (0.16 if falling else 0.25))
	var body := lerpf(1.0, 0.07 if knocked_out else 0.13, _limp)
	# A stunned fighter hits weakly, but his hands still obey.
	var control := 1.0 - 0.35 * shock
	muscles.tone[Group.SPINE] = body * (1.0 - 0.6 * shock)
	muscles.tone[Group.NECK] = body * (1.0 - 0.7 * shock) * (1.0 - 0.75 * smoothstep(0.0, 0.10, _loose_neck))
	# Hands out to meet the floor, if he still knows there is one.
	var brace := 0.42 if falling and not knocked_out and state == State.FALLING else body
	muscles.tone[Group.ARM_L] = brace * control
	muscles.tone[Group.ARM_R] = brace * control
	# A light shock only loosens the body. Past a threshold the legs give way: they
	# stop carrying the weight and the fall is whatever gravity makes of it.
	var buckle := _buckle()
	var legs := body * (1.0 - 0.3 * shock) * (1.0 - 0.85 * buckle) * (1.0 - 0.6 * leg_shock)
	muscles.tone[Group.LEG_L] = legs
	muscles.tone[Group.LEG_R] = legs
	balance.activation = clampf((1.0 - _limp) * (1.0 - 0.9 * buckle) * (1.0 - 0.5 * leg_shock) \
		* minf(Tuning.muscle_strength * 1.5, 1.0), 0.0, 1.0)


## Knocked out by this blow. A clean one to the head may switch him off standing.
func drop(way: Vector3, clean: bool) -> void:
	knocked_out = true
	_struck = Vector3(way.x, 0.0, way.z).normalized()
	_plank = clean and state < State.FALLING


## Called by the combat system with the impulse (N·s) a segment really received.
func receive_shock(seg: int, impulse: float) -> void:
	var gain := Tuning.shock_sensitivity / Tuning.body_mass / profile.toughness * grit
	if arms.is_guarding(0) and arms.is_guarding(1):
		gain *= 0.5   # Chin tucked, neck braced: what slips through hurts less.
	gain *= lerpf(1.0, 0.28, smoothstep(0.0, 3.0, poise))
	match seg:
		Seg.HEAD, Seg.NECK: shock += impulse * 0.031 * gain
		Seg.ABDOMEN: shock += impulse * 0.014 * gain
		Seg.CHEST, Seg.PELVIS: shock += impulse * 0.007 * gain
		Seg.THIGH_L, Seg.THIGH_R, Seg.SHIN_L, Seg.SHIN_R: leg_shock += impulse * 0.02 * gain
	shock = clampf(shock, 0.0, 1.0)
	leg_shock = clampf(leg_shock, 0.0, 1.0)
