class_name Fighter
extends Node3D
## Character physics controller: owns one body and runs its control loop in a
## fixed order every physics tick. Holds the stability state machine and "shock".

signal state_changed(state: State)

enum State { STABLE, STUMBLING, FALLING, DOWN, RISING }

const Seg := BodyProfile.Seg
const Group := MuscleController.Group
const STATE_NAMES: Array[String] = ["Stabile", "Sbilanciato", "In caduta", "A terra", "Si rialza"]

const SHOCK_RECOVERY := 0.42          ## Muscle control regained per second.

@export var profile: BodyProfile
@export_range(0, 1) var team := 0
@export var spawn_x := -0.6
@export var auto_recover := true

var intent := FighterIntent.new()
var opponent: Fighter
var state := State.STABLE
var rig: RagdollRig
var muscles: MuscleController
var arms: ArmController
var steps: StepController
var balance: BalanceController
var recovery: RecoveryController
var facing_yaw := 0.0
var torso_target := Basis.IDENTITY
## Loss of muscle control caused by impacts, 0..1. Decays over time.
var shock := 0.0
var leg_shock := 0.0
var control_usec := 0.0               ## Smoothed cost of this controller per tick.

var _state_time := 0.0
var _crouch := 0.0
var _lean := 0.0
var _dodge := 0.0
var _limp := 0.0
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
	balance = BalanceController.new(rig)
	steps = StepController.new(rig, balance)
	recovery = RecoveryController.new(rig)
	Tuning.changed.connect(func(param: StringName) -> void:
		if param == &"body_mass":
			rig.refresh_mass())
	reset()


func stand_height() -> float:
	return profile.straight_pelvis_height() - profile.stance_drop * profile.scale


func facing_basis() -> Basis:
	return Basis(Vector3.UP, facing_yaw)


func reset() -> void:
	var foe_x := opponent.spawn_x if opponent else spawn_x + (1.0 if team == 0 else -1.0)
	facing_yaw = 0.0 if foe_x >= spawn_x else PI
	shock = 0.0
	leg_shock = 0.0
	_crouch = 0.0
	_lean = 0.0
	_dodge = 0.0
	_limp = 0.0
	_walk = 0.0
	intent.clear()
	_place_in_stance()
	arms.reset()
	steps.reset()
	balance.reset()
	_set_state(State.STABLE)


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
		var hand := shoulder + facing * ArmController.mirror(ArmController.NEUTRAL[side], side)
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


## Bladed stance: hips and shoulders turned away, opening with each extending arm.
func _pelvis_yaw() -> float:
	return -0.42 + (arms.extension[1] * 0.45 - arms.extension[0] * 0.10 if arms else 0.0)


func _chest_yaw() -> float:
	if arms == null:
		return -0.45
	return -0.45 + arms.extension[1] * 0.95 - arms.extension[0] * 0.28 \
		- clampf(-arms.offset[1].x, 0.0, 0.3) * 0.9 + clampf(-arms.offset[0].x, 0.0, 0.3) * 0.9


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
	_update_facing(dt)
	_update_posture_inputs(dt)
	var controlled := state == State.STABLE or state == State.STUMBLING
	var walk_goal := intent.move.x * Tuning.move_speed * (1.0 - shock) if controlled else 0.0
	_walk = move_toward(_walk, walk_goal, dt * 7.0)
	var desired_vel := Vector3(_walk, 0, 0)

	balance.sense(dt, steps, desired_vel)
	steps.update(dt, facing_basis(), desired_vel, controlled)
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
	rig.flush_core_wrench()
	muscles.apply()
	control_usec = lerpf(control_usec, float(Time.get_ticks_usec() - t0), 0.02)


# --- Intent -> posture -----------------------------------------------------------

func _update_facing(dt: float) -> void:
	if opponent and state == State.STABLE:
		var dx := opponent.rig.pos[Seg.PELVIS].x - rig.pos[Seg.PELVIS].x
		if absf(dx) > 0.25:
			var wanted := 0.0 if dx > 0.0 else PI
			facing_yaw = move_toward(facing_yaw, wanted, dt * 5.0)


func _update_posture_inputs(dt: float) -> void:
	var f := facing_basis().x.x
	_dodge = move_toward(_dodge, 1.0 if intent.dodge else 0.0, dt / (0.10 if intent.dodge else 0.22))
	var dodge_dir := signf(intent.move.x * f) if absf(intent.move.x) > 0.3 else -1.0
	var crouch_goal := clampf(-intent.move.y, 0.0, 1.0) * 0.26 + _dodge * 0.13
	_crouch = lerpf(_crouch, crouch_goal, 1.0 - exp(-dt / 0.08))
	var reach_lean := maxf(arms.extension[0] * 0.18, arms.extension[1] * 0.26)
	var lean_goal := 0.06 + clampf(intent.move.y, 0.0, 1.0) * 0.28 + reach_lean \
		+ _dodge * dodge_dir * 0.42 + clampf(-intent.move.y, 0.0, 1.0) * 0.22 + intent.move.x * f * 0.05
	_lean = lerpf(_lean, lean_goal, 1.0 - exp(-dt / 0.07))


func _update_spine() -> void:
	var facing := facing_basis()
	# Leaning forward is a negative rotation about the fighter's right axis.
	var pitch := Basis(Vector3.BACK, -_lean)
	var pelvis := facing * Basis(Vector3.BACK, -_lean * 0.55) * Basis(Vector3.UP, _pelvis_yaw())
	var chest := facing * pitch * Basis(Vector3.UP, _chest_yaw())
	torso_target = pelvis.slerp(chest, 0.5)
	var head := facing * Basis(Vector3.BACK, -0.10 - _guard_tuck())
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
	return 0.16 if intent.guard else 0.0


func _update_arms(dt: float) -> void:
	var aim := opponent.rig.pos[Seg.HEAD] if opponent else Vector3.ZERO
	arms.update(dt, intent, facing_basis(), aim, opponent != null)


func _update_legs() -> void:
	var facing := facing_basis()
	for side in 2:
		var l := Seg.THIGH_L + side * 3
		if state == State.FALLING or state == State.DOWN:
			muscles.target[l] = Quaternion(Vector3.BACK, 0.35)
			muscles.target[l + 1] = Quaternion(Vector3.BACK, -0.55)
			muscles.target[l + 2] = Quaternion.IDENTITY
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
	var shift := 0.13 * maxf(arms.extension[0], arms.extension[1]) + 0.05 * clampf(intent.move.y, 0.0, 1.0)
	shift -= 0.06 * clampf(-minf(arms.offset[0].x, arms.offset[1].x) / 0.3, 0.0, 1.0)
	var dodge_dir := signf(intent.move.x * facing.x.x) if absf(intent.move.x) > 0.3 else -1.0
	shift += _dodge * dodge_dir * 0.12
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


# --- Stability -------------------------------------------------------------------

func _update_state() -> void:
	var up := rig.rot[Seg.PELVIS].y.y * 0.5 + rig.rot[Seg.CHEST].y.y * 0.5
	var height := rig.pos[Seg.PELVIS].y / stand_height()
	match state:
		State.STABLE, State.STUMBLING:
			# Beyond the longest stride no step can catch the body any more.
			var lost := balance.runaway > 0.72 * profile.scale * Tuning.balance_strength
			if height < 0.58 or up < 0.45 or lost:
				_set_state(State.FALLING)
			elif balance.capture_offset > 0.10:
				_set_state(State.STUMBLING)
			elif state == State.STUMBLING and balance.capture_offset < 0.02 and _state_time > 0.25:
				_set_state(State.STABLE)
		State.FALLING:
			if _state_time > 0.5 and rig.com_vel.length() < 0.35:
				_set_state(State.DOWN)
		State.DOWN:
			if auto_recover and _state_time > 1.3 and shock < 0.35 and Tuning.balance_strength > 0.05:
				recovery.begin()
				_set_state(State.RISING)
		State.RISING:
			if _state_time > 6.0:
				_set_state(State.DOWN)


func _set_state(next: State) -> void:
	if state == next:
		return
	state = next
	_state_time = 0.0
	state_changed.emit(state)


func _update_tone(dt: float) -> void:
	var limp_goal := 1.0 if state == State.FALLING or state == State.DOWN else 0.0
	_limp = move_toward(_limp, limp_goal, dt / 0.25)
	var body := lerpf(1.0, 0.10, _limp)
	var control := 1.0 - 0.85 * shock
	muscles.tone[Group.SPINE] = body * (1.0 - 0.6 * shock)
	muscles.tone[Group.NECK] = body * (1.0 - 0.7 * shock)
	muscles.tone[Group.ARM_L] = body * control
	muscles.tone[Group.ARM_R] = body * control
	# A light shock only loosens the body. Past a threshold the legs give way: they
	# stop carrying the weight and the fall is whatever gravity makes of it.
	var buckle := smoothstep(0.40, 0.85, shock)
	var legs := body * (1.0 - 0.3 * shock) * (1.0 - 0.85 * buckle) * (1.0 - 0.6 * leg_shock)
	muscles.tone[Group.LEG_L] = legs
	muscles.tone[Group.LEG_R] = legs
	balance.activation = clampf((1.0 - _limp) * (1.0 - 0.9 * buckle) * (1.0 - 0.5 * leg_shock) \
		* minf(Tuning.muscle_strength * 1.5, 1.0), 0.0, 1.0)


## Called by the combat system with the impulse (N·s) a segment really received.
func receive_shock(seg: int, impulse: float) -> void:
	var gain := Tuning.shock_sensitivity / Tuning.body_mass
	match seg:
		Seg.HEAD, Seg.NECK: shock += impulse * 0.048 * gain
		Seg.ABDOMEN: shock += impulse * 0.014 * gain
		Seg.CHEST, Seg.PELVIS: shock += impulse * 0.007 * gain
		Seg.THIGH_L, Seg.THIGH_R, Seg.SHIN_L, Seg.SHIN_R: leg_shock += impulse * 0.02 * gain
	shock = clampf(shock, 0.0, 1.0)
	leg_shock = clampf(leg_shock, 0.0, 1.0)
