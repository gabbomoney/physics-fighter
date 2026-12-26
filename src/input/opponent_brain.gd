class_name OpponentBrain
extends Node
## Computer fighter. It plays through the same FighterIntent as a human: strikes are
## hand paths with a visible wind-up, and it reacts with a human-like delay.

enum Mode { PASSIVE, GUARD, ACTIVE, SKILLED }

const MODE_NAMES: Array[String] = ["Passivo", "In guardia", "Attivo", "Bravo"]

var fighter: Fighter
var mode := Mode.PASSIVE
## 0 = first opponent, grows without limit; every quality saturates smoothly.
var level := 0

var _rng := RandomNumberGenerator.new()
var _wait := 1.0
var _side := 0
var _time := -1.0              ## Progress of the current strike in seconds, -1 = none.
var _windup := Vector2.ZERO
var _reach := Vector2.ZERO
var _duration := 0.3
var _prepare := 0.16
var _combo_left := 0
var _kick := false             ## The current strike is thrown with a leg.
var _feint := false
# --- SKILLED only
## He fights like a boxer: waits outside, steps in for one clear action, pays for it with
## a moment of exposure, and leaves. Nothing he does is hidden from the player.
enum Phase { STALK, ENTER, STRIKE, OPEN }

const JAB := 0
const CROSS := 1
const HOOK := 2
const UPPERCUT := 3
const BODY := 4
const PUSH := 5
const LOW_KICK := 6
const MID_KICK := 7
const HIGH_KICK := 8
const CUT_DOWN := 9
const CUT_UP := 10
const THRUST := 11
const CUT_LEG := 12
## Wind-up, landing point (metres of hand travel), seconds of wind-up at medium skill.
const PUNCHES: Array[Array] = [
	[Vector2(-0.05, 0.02), Vector2(0.62, 0.12), 0.20],
	[Vector2(-0.34, 0.04), Vector2(0.68, 0.13), 0.38],
	[Vector2(-0.40, 0.12), Vector2(0.60, 0.13), 0.44],
	[Vector2(-0.06, -0.36), Vector2(0.52, 0.22), 0.44],
	[Vector2(-0.24, -0.12), Vector2(0.64, -0.28), 0.36],
	[Vector2(-0.08, 0.04), Vector2(0.48, 0.04), 0.34],
	[Vector2(-0.26, 0.0), Vector2(0.45, -0.18), 0.36],
	[Vector2(-0.28, 0.0), Vector2(0.45, 0.20), 0.46],
	[Vector2(-0.30, 0.0), Vector2(0.42, 0.55), 0.56],
	[Vector2(-0.30, 0.30), Vector2(0.52, -0.38), 0.50],
	[Vector2(-0.22, -0.36), Vector2(0.50, 0.26), 0.50],
	[Vector2(-0.36, -0.02), Vector2(0.64, 0.02), 0.44],
	[Vector2(-0.26, 0.12), Vector2(0.54, -0.55), 0.48],
]
var outside := 1.32            ## Pelvis distance where nobody can touch anybody.
var inside := 0.96             ## Where his blows land.

var phase := Phase.STALK
var _phase_time := 0.0
var _crowded := 0.0            ## Seconds the player has been standing in his face.
var _mash := 0.0               ## How repetitive the player is being.
var _guard_left := 0.0
var _dodge_left := 0.0
var _dodge_dir := Vector2.ZERO
var _reaction := -1.0
var _pressure := 0.0           ## How much it has been hit lately.
var _saw_strike := false
var _saw_flying := false
var _punish := -1.0            ## Delay before answering a missed punch.
var _drift := 0.0
var _drift_left := 0.0


func _ready() -> void:
	process_physics_priority = -9
	_rng.randomize()


## A sword reaches further than a fist.
func measure() -> void:
	var armed := fighter != null and fighter.gear != null and fighter.gear.has_sword()
	inside = 0.54 + fighter.gear.weapon.reach if armed else 0.96
	outside = 0.96 + fighter.gear.weapon.reach if armed else 1.32


func cycle_mode() -> void:
	mode = ((mode + 1) % 3) as Mode
	calm()


func calm() -> void:
	if fighter:
		fighter.intent.clear()
	_time = -1.0
	_wait = 0.8
	_combo_left = 0
	_guard_left = 0.0
	_dodge_left = 0.0
	_reaction = -1.0
	_punish = -1.0
	_pressure = 0.0
	_mash = 0.0
	_crowded = 0.0
	_enter(Phase.STALK)


## 0..1, rising quickly at first and never quite reaching 1.
func skill() -> float:
	return 1.0 - exp(-level / 6.5)


func _physics_process(dt: float) -> void:
	if fighter == null or fighter.opponent == null:
		return
	var intent := fighter.intent
	match mode:
		Mode.PASSIVE:
			return
		Mode.GUARD:
			intent.guard = true
		Mode.ACTIVE:
			_fight(dt, intent)
		Mode.SKILLED:
			_think(dt, intent)


## Simple sparring partner used by the playground and the tests.
func _fight(dt: float, intent: FighterIntent) -> void:
	var to_foe := fighter.opponent.rig.com.x - fighter.rig.com.x
	var toward := signf(to_foe)
	var foe_up := fighter.opponent.state < Fighter.State.FALLING
	var distance := absf(to_foe)
	intent.move.x = 0.0
	if distance > 1.05 or not foe_up and distance < 1.3:
		intent.move.x = toward * 0.6 if foe_up else -toward * 0.5
	elif distance < 0.58:
		intent.move.x = -toward * 0.6
	intent.guard = _time < 0.0
	if _time < 0.0:
		_wait -= dt
		intent.arm_active = [false, false]
		if _wait <= 0.0 and distance < 1.25 and foe_up:
			_start_strike(0.16, _rng.randf_range(0.10, 0.22), 0.5)
		return
	if _advance_strike(dt, intent, toward):
		_wait = _rng.randf_range(0.5, 1.6)


func _start_strike(prepare: float, duration: float, body_chance: float) -> void:
	_kick = false
	_side = 1 - _side if _combo_left > 0 else _rng.randi_range(0, 1)
	_time = 0.0
	_prepare = prepare
	_duration = duration
	var low := _rng.randf() < body_chance
	_windup = Vector2(-_rng.randf_range(0.06, 0.26), _rng.randf_range(-0.10, 0.05))
	_reach = Vector2(0.58, _rng.randf_range(-0.34, -0.24) if low else _rng.randf_range(0.02, 0.18))


## Returns true when the strike is over.
func _advance_strike(dt: float, intent: FighterIntent, toward: float) -> bool:
	_time += dt
	var p := Vector2.ZERO
	if _time < _prepare:
		p = _windup * smoothstep(0.0, 1.0, _time / _prepare)
	else:
		p = _windup.lerp(_reach, clampf((_time - _prepare) / _duration, 0.0, 1.0))
	var active := intent.leg_active if _kick else intent.arm_active
	var offset := intent.leg_offset if _kick else intent.arm_offset
	active[_side] = true
	offset[_side] = Vector2(p.x * toward, p.y)
	if _time > _prepare + (0.0 if _feint else _duration + 0.09):
		_time = -1.0
		active[_side] = false
		if _feint:
			offset[_side] = Vector2.ZERO
		return true
	return false


# --- SKILLED -----------------------------------------------------------------------

func on_was_hit() -> void:
	_pressure = minf(_pressure + 0.34, 1.0)
	if _time < 0.0 and _rng.randf() < lerpf(0.30, 0.85, skill()):
		_guard_left = _rng.randf_range(0.35, 0.8)


func _enter(next: Phase) -> void:
	phase = next
	_phase_time = 0.0
	var s := skill()
	match next:
		Phase.STALK:
			_wait = _rng.randf_range(1.1, 2.6) * lerpf(1.35, 0.60, s) + _pressure * 0.6
		Phase.OPEN:
			# The price of attacking: hands down, feet still. This is the player's moment.
			_wait = _rng.randf_range(0.8, 1.2) * lerpf(0.75, 0.38, s)


func _throw(kind: int, hurry := 1.0) -> void:
	var s := skill()
	if fighter.gear:
		kind = _with_blade(kind)
	var spec: Array = PUNCHES[kind]
	_side = 1 - _side if _combo_left > 0 else _rng.randi_range(0, 1)
	if kind == JAB:
		_side = 0
	_kick = kind >= PUSH and kind <= HIGH_KICK
	if _kick:
		_side = 0 if kind == PUSH and _rng.randf() < 0.6 else 1
	if kind >= CUT_DOWN:
		_side = 1
	elif fighter.gear and not _kick:
		_side = 0
	_time = 0.0
	# The wind-up is the player's cue: shorter with skill, never gone.
	_prepare = float(spec[2]) * lerpf(1.35, 0.80, s) * hurry
	_duration = lerpf(0.17, 0.12, s)
	_windup = spec[0] + Vector2(_rng.randf_range(-0.04, 0.04), _rng.randf_range(-0.03, 0.03))
	_reach = spec[1] + Vector2(0.0, _rng.randf_range(-0.05, 0.05))


## With a sword in his hand he cuts and thrusts; without it he makes do.
func _with_blade(kind: int) -> int:
	if fighter.rig.severed[1]:
		return kind if kind >= PUSH else (CROSS if not fighter.rig.severed[0] and _rng.randf() < 0.5 else PUSH)
	if kind >= PUSH:
		return PUSH if _rng.randf() < 0.35 else CUT_LEG
	var r := _rng.randf()
	return CUT_DOWN if r < 0.40 else (THRUST if r < 0.65 else (CUT_UP if r < 0.85 else CUT_LEG))


func _pick() -> int:
	var foe := fighter.opponent
	if foe.arms.guard_amount() > 0.5 and _rng.randf() < lerpf(0.25, 0.75, skill()):
		return BODY                       # A high guard leaves the ribs open.
	# Legs come with experience, and mostly from further away.
	if _rng.randf() < lerpf(0.16, 0.36, skill()):
		var k := _rng.randf()
		return LOW_KICK if k < 0.36 else (PUSH if k < 0.62 else (MID_KICK if k < 0.86 else HIGH_KICK))
	var r := _rng.randf()
	if r < 0.34: return JAB
	if r < 0.60: return CROSS
	if r < 0.75: return HOOK
	if r < 0.87: return UPPERCUT
	return BODY


func _think(dt: float, intent: FighterIntent) -> void:
	measure()
	var foe := fighter.opponent
	var s := skill()
	var to_foe := foe.rig.com.x - fighter.rig.com.x
	var toward := signf(to_foe)
	var distance := absf(to_foe)
	_pressure = move_toward(_pressure, 0.0, dt * 0.35)
	_mash = move_toward(_mash, 0.0, dt * 0.9)
	_phase_time += dt
	_guard_left -= dt
	_dodge_left -= dt
	if foe.state >= Fighter.State.FALLING or fighter.state >= Fighter.State.FALLING:
		_time = -1.0
		_combo_left = 0
		intent.arm_active = [false, false]
		intent.leg_active = [false, false]
		intent.guard = false
		intent.dodge = Vector2.ZERO
		intent.move.x = -toward * 0.5 if distance < outside + 0.28 and fighter.state < Fighter.State.FALLING else 0.0
		_enter(Phase.STALK)
		return

	_react(dt, foe, distance, toward, s)
	_crowded = _crowded + dt if distance < inside + 0.04 and phase == Phase.STALK else 0.0
	_drift_left -= dt
	if _drift_left <= 0.0:
		_drift_left = _rng.randf_range(0.5, 1.3)
		_drift = _rng.randf_range(-0.12, 0.10)

	var wanted := outside + _drift + _pressure * 0.15
	var pace := lerpf(0.55, 0.85, s)
	if foe.shock > 0.4:
		wanted = outside + 0.25           # Lets a stunned man breathe.
	match phase:
		Phase.STALK:
			_wait -= dt
			if _crowded > lerpf(1.1, 0.5, s):
				_crowded = 0.0
				_begin(1, JAB if _rng.randf() < 0.6 else UPPERCUT)
			elif _wait <= 0.0 and foe.shock < 0.4 and fighter.arms.vigor > 0.6 and _dodge_left <= 0.0:
				_guard_left = 0.0
				_enter(Phase.ENTER)
		Phase.ENTER:
			wanted = inside - 0.06
			pace = lerpf(0.75, 1.0, s)
			if distance < inside + 0.05:
				_begin(1 + int(_rng.randf() * lerpf(1.2, 2.8, s)), _pick())
			elif _phase_time > 1.3:
				_enter(Phase.STALK)       # The player will not have it: start over.
		Phase.STRIKE:
			wanted = inside - 0.10
			if _time < 0.0:
				_enter(Phase.OPEN)
			elif _advance_strike(dt, intent, toward):
				_combo_left -= 1
				_feint = false
				if _combo_left > 0 and distance < inside + 0.19 and foe.shock < 0.55:
					_throw(_pick(), 0.72)
				else:
					_combo_left = 0
					_enter(Phase.OPEN)
		Phase.OPEN:
			wanted = distance
			_wait -= dt
			if _wait <= 0.0:
				_enter(Phase.STALK)
	if phase != Phase.STRIKE:
		intent.arm_active = [false, false]
		intent.leg_active = [false, false]
	intent.dodge = _dodge_dir if _dodge_left > 0.0 else Vector2.ZERO
	intent.guard = _guard_left > 0.0 and phase != Phase.STRIKE and phase != Phase.OPEN and _dodge_left <= 0.0
	var error := distance - wanted
	var step := clampf(error * 4.0, -1.0, 1.0) * pace if absf(error) > 0.04 else 0.0
	intent.move = Vector2(toward * step, 0.0)


func _begin(count: int, kind: int) -> void:
	_enter(Phase.STRIKE)
	_combo_left = 0
	_feint = count > 1 and _rng.randf() < skill() * 0.25
	_throw(kind)
	_combo_left = count


## Sees the player's strike after a human delay, then guards, dodges or misses it.
## Mashing the same thing over and over makes it easier to read.
func _react(dt: float, foe: Fighter, distance: float, toward: float, s: float) -> void:
	var flying := foe.arms.thrust[0] > 0.1 or foe.arms.thrust[1] > 0.1 or foe.legs.thrust[0] > 0.1 or foe.legs.thrust[1] > 0.1
	var cocked := foe.arms.offset[0].x < -0.15 or foe.arms.offset[1].x < -0.15 or foe.legs.side >= 0
	var threatened := distance < outside + 0.23 and (flying or cocked)
	if flying and not _saw_flying:
		_mash = minf(_mash + 1.0, 5.0)
		# A punch thrown from out of range gets an answer.
		if distance > inside + 0.06 and distance < outside + 0.08 and phase == Phase.STALK and _rng.randf() < lerpf(0.10, 0.65, s):
			_punish = lerpf(0.34, 0.16, s)
	_saw_flying = flying
	if threatened and not _saw_strike:
		_reaction = _rng.randf_range(0.8, 1.25) * lerpf(0.30, 0.12, s)
	_saw_strike = threatened
	if _punish >= 0.0:
		_punish -= dt
		if _punish < 0.0 and phase == Phase.STALK and _dodge_left <= 0.0:
			_guard_left = 0.0
			_begin(1, CROSS)
	if _reaction < 0.0:
		return
	_reaction -= dt
	if _reaction >= 0.0 or phase == Phase.STRIKE or phase == Phase.OPEN:
		return
	var read := lerpf(0.22, 0.72, s) + _pressure * 0.15 + maxf(_mash - 1.5, 0.0) * 0.16
	if _rng.randf() > read:
		return
	if _rng.randf() < lerpf(0.15, 0.45, s) + maxf(_mash - 2.0, 0.0) * 0.12:
		_dodge_left = 0.36
		var options: Array[Vector2] = [Vector2(-toward, 0), Vector2(0, -1), Vector2(0, 1), Vector2(0, -1)]
		_dodge_dir = options[_rng.randi() % options.size()]
		if phase == Phase.STALK:
			_wait = minf(_wait, 0.34)     # Dodge, then counter.
	else:
		_guard_left = _rng.randf_range(0.35, 0.75)
