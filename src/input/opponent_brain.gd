class_name OpponentBrain
extends Node
## Minimal test opponent. It "plays" through the same FighterIntent as a human:
## strikes are hand paths with random height, speed and wind-up, not animations.

enum Mode { PASSIVE, GUARD, ACTIVE }

const MODE_NAMES: Array[String] = ["Passivo", "In guardia", "Attivo"]

var fighter: Fighter
var mode := Mode.PASSIVE
var _rng := RandomNumberGenerator.new()
var _wait := 1.0
var _side := 0
var _time := -1.0              ## Progress of the current strike in seconds, -1 = none.
var _windup := Vector2.ZERO
var _reach := Vector2.ZERO
var _duration := 0.3


func _ready() -> void:
	process_physics_priority = -9
	_rng.randomize()


func cycle_mode() -> void:
	mode = ((mode + 1) % Mode.size()) as Mode
	fighter.intent.clear()
	_time = -1.0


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


func _fight(dt: float, intent: FighterIntent) -> void:
	var to_foe := fighter.opponent.rig.com.x - fighter.rig.com.x
	var toward := signf(to_foe)
	var foe_up := fighter.opponent.state < Fighter.State.FALLING
	var distance := absf(to_foe)
	intent.move.x = 0.0
	if distance > 0.84 or not foe_up and distance < 1.3:
		intent.move.x = toward * 0.6 if foe_up else -toward * 0.5
	elif distance < 0.58:
		intent.move.x = -toward * 0.6
	intent.guard = _time < 0.0
	if _time < 0.0:
		_wait -= dt
		intent.arm_active = [false, false]
		if _wait <= 0.0 and distance < 0.95 and foe_up:
			_side = _rng.randi_range(0, 1)
			_time = 0.0
			_duration = _rng.randf_range(0.10, 0.22)
			_windup = Vector2(-_rng.randf_range(0.02, 0.25), _rng.randf_range(-0.10, 0.05))
			_reach = Vector2(0.42, _rng.randf_range(-0.20, 0.16))
		return
	_time += dt
	var prepare := 0.16
	var p := Vector2.ZERO
	if _time < prepare:
		p = _windup * (_time / prepare)
	else:
		p = _windup.lerp(_reach, clampf((_time - prepare) / _duration, 0.0, 1.0))
	intent.arm_active[_side] = true
	intent.arm_offset[_side] = Vector2(p.x * toward, p.y)
	if _time > prepare + _duration + 0.06:
		_time = -1.0
		_wait = _rng.randf_range(0.5, 1.6)
		intent.arm_active[_side] = false
