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
var _feint := false
# --- SKILLED only
var _guard_left := 0.0
var _dodge_left := 0.0
var _dodge_dir := Vector2.ZERO
var _reaction := -1.0
var _pressure := 0.0           ## How much it has been hit or attacked lately.
var _saw_strike := false
var _drift := 0.0
var _drift_left := 0.0


func _ready() -> void:
	process_physics_priority = -9
	_rng.randomize()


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
	_pressure = 0.0


## 0..1, rising quickly at first and never quite reaching 1.
func skill() -> float:
	return 1.0 - exp(-level / 6.5)


func _physics_process(dt: float) -> void:
	if fighter == null or fighter.opponent == null:
		return
	var intent := fighter.intent
	fighter.arms.assisted = true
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
	_side = 1 - _side if _combo_left > 0 else _rng.randi_range(0, 1)
	_time = 0.0
	_prepare = prepare
	_duration = duration
	var low := _rng.randf() < body_chance
	_windup = Vector2(-_rng.randf_range(0.06, 0.26), _rng.randf_range(-0.10, 0.05))
	_reach = Vector2(0.44, _rng.randf_range(-0.34, -0.24) if low else _rng.randf_range(0.02, 0.18))


## Returns true when the strike is over.
func _advance_strike(dt: float, intent: FighterIntent, toward: float) -> bool:
	_time += dt
	var p := Vector2.ZERO
	if _time < _prepare:
		p = _windup * smoothstep(0.0, 1.0, _time / _prepare)
	else:
		p = _windup.lerp(_reach, clampf((_time - _prepare) / _duration, 0.0, 1.0))
	intent.arm_active[_side] = true
	intent.arm_offset[_side] = Vector2(p.x * toward, p.y)
	if _time > _prepare + (0.0 if _feint else _duration + 0.05):
		_time = -1.0
		intent.arm_active[_side] = false
		if _feint:
			intent.arm_offset[_side] = Vector2.ZERO
		return true
	return false


# --- SKILLED -----------------------------------------------------------------------

func on_was_hit() -> void:
	_pressure = minf(_pressure + 0.34, 1.0)
	if _time < 0.0 and _rng.randf() < lerpf(0.35, 0.9, skill()):
		_guard_left = _rng.randf_range(0.35, 0.8)


func _think(dt: float, intent: FighterIntent) -> void:
	var foe := fighter.opponent
	var s := skill()
	var to_foe := foe.rig.com.x - fighter.rig.com.x
	var toward := signf(to_foe)
	var distance := absf(to_foe)
	_pressure = move_toward(_pressure, 0.0, dt * 0.35)
	_guard_left -= dt
	_dodge_left -= dt
	if foe.state >= Fighter.State.FALLING or fighter.state >= Fighter.State.FALLING:
		_time = -1.0
		intent.arm_active = [false, false]
		intent.guard = false
		intent.dodge = Vector2.ZERO
		intent.move.x = -toward * 0.5 if distance < 1.5 and fighter.state < Fighter.State.FALLING else 0.0
		_wait = 0.6
		return

	_react(dt, foe, distance, toward, s)
	intent.dodge = _dodge_dir if _dodge_left > 0.0 else Vector2.ZERO
	intent.guard = _guard_left > 0.0 and _time < 0.0 and _dodge_left <= 0.0
	_move(dt, intent, distance, toward, s)

	if _time >= 0.0:
		if _advance_strike(dt, intent, toward):
			_combo_left -= 1
			var was_feint := _feint
			_feint = false
			if _combo_left > 0 and distance < 1.2:
				_start_strike(lerpf(0.30, 0.19, s) if not was_feint else 0.10, lerpf(0.18, 0.12, s), 0.40)
			else:
				_wait = _rng.randf_range(0.9, 2.1) * lerpf(1.35, 0.62, s)
				_combo_left = 0
		return
	intent.arm_active = [false, false]
	_wait -= dt
	# Openings are worth more than patience: a tired or whiffing player gets punished.
	var opening := foe.arms.vigor < 0.45 or foe.arms.extension[0] > 0.8 or foe.arms.extension[1] > 0.8
	if opening:
		_wait -= dt * 2.5 * s
	if _wait <= 0.0 and distance < 1.18 and _dodge_left <= 0.0 and fighter.arms.vigor > 0.6 and foe.shock < 0.45:
		_guard_left = 0.0
		_combo_left = 1 + int(_rng.randf() * lerpf(1.1, 2.9, s))
		_feint = _rng.randf() < s * 0.28
		if _feint:
			_combo_left += 1
		# The wind-up is the player's cue. It shortens with level but never vanishes.
		_start_strike(lerpf(0.42, 0.24, s), lerpf(0.19, 0.12, s), 0.38)


## Sees the player's strike after a delay, then maybe guards or dodges.
func _react(dt: float, foe: Fighter, distance: float, toward: float, s: float) -> void:
	var threatened := distance < 1.35 and (foe.arms.thrust[0] > 0.1 or foe.arms.thrust[1] > 0.1
		or foe.arms.offset[0].x < -0.10 or foe.arms.offset[1].x < -0.10)
	if threatened and not _saw_strike:
		_reaction = _rng.randf_range(0.8, 1.25) * lerpf(0.30, 0.11, s)
	_saw_strike = threatened
	if _reaction >= 0.0:
		_reaction -= dt
		if _reaction < 0.0 and _time < 0.0 and _rng.randf() < lerpf(0.25, 0.80, s) + _pressure * 0.2:
			if _rng.randf() < lerpf(0.15, 0.45, s):
				_dodge_left = 0.36
				var options: Array[Vector2] = [Vector2(-toward, 0), Vector2(0, -1), Vector2(0, 1), Vector2(0, -1)]
				_dodge_dir = options[_rng.randi() % options.size()]
				_wait = minf(_wait, 0.30)          # Dodge, then counter.
			else:
				_guard_left = _rng.randf_range(0.3, 0.7)
	# Good fighters keep their hands up near the player even without a cue.
	if _guard_left < -0.5 and distance < 1.2 and _rng.randf() < dt * lerpf(0.2, 1.1, s):
		_guard_left = _rng.randf_range(0.3, 0.9)


func _move(dt: float, intent: FighterIntent, distance: float, toward: float, s: float) -> void:
	_drift_left -= dt
	if _drift_left <= 0.0:
		_drift_left = _rng.randf_range(0.4, 1.1)
		_drift = _rng.randf_range(-0.5, 0.5)
	var wanted := 0.98 + _pressure * 0.35 + (0.25 if fighter.arms.vigor < 0.4 else 0.0) - (0.12 * s if _wait < 0.2 else 0.0)
	if fighter.opponent.shock > 0.45:
		wanted += 0.45     # Lets a stunned man breathe instead of burying him in the corner.
	var error := distance - wanted
	intent.move = Vector2(toward * clampf(error * 3.0, -1.0, 1.0) * lerpf(0.65, 1.0, s) + toward * _drift * 0.4, 0.0)
