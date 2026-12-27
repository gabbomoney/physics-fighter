class_name HumanBot
extends RefCounted
## Plays like somebody with a phone in his hands: walks in, throws loaded punches with a
## rhythm, covers up now and then, backs off when out of breath. Only used to measure
## how hard the computer is to beat.

var f: Fighter
var rules: FightRules
var rng := RandomNumberGenerator.new()
var good := 0.5                 ## 0 = first evening, 1 = knows every trick, 2 = plays every day and loads everything.
var _t := -1.0
var _side := 0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _wind := 0.1
var _wait := 0.4
var _cover := 0.0
var _slip := 0.0
var _slip_dir := Vector2.ZERO
var _seen := -1.0
var _saw := false
var _rest := 0.0


var _answer := false            ## He has just slipped one: now it is his turn.


func _sharp() -> float:
	return clampf(good - 1.0, 0.0, 1.0)


func step(dt: float) -> void:
	var foe := f.opponent
	var i := f.intent
	if f.state >= Fighter.State.FALLING or foe.state >= Fighter.State.FALLING:
		i.clear()
		_t = -1.0
		return
	var to := foe.rig.com.x - f.rig.com.x
	var toward := signf(to)
	var gap := absf(to)
	_cover -= dt
	_slip -= dt
	_rest -= dt
	# He sees a blow coming, late, and not always.
	var coming := foe.arms.offset[0].x < -0.12 or foe.arms.offset[1].x < -0.12 or foe.legs.side >= 0 or foe.arms.thrust[0] > 0.2 or foe.arms.thrust[1] > 0.2
	if coming and not _saw:
		_seen = rng.randf_range(0.20, 0.36) * (1.0 - 0.35 * _sharp())
	_saw = coming
	if _seen >= 0.0:
		_seen -= dt
		if _seen < 0.0 and _t < 0.0:
			var r := rng.randf()
			if r < lerpf(0.10, 0.45, good):
				_slip = 0.30
				_answer = good > 1.0
				_slip_dir = [Vector2(-toward, 0), Vector2(0, -1)][rng.randi() % 2]
				_wait = lerpf(0.32, 0.22, _sharp())
			elif r < lerpf(0.35, 0.80, good):
				_cover = 0.45
	if rules.stamina[f.team] < 0.18:
		_rest = 1.1
	i.arm_active = [false, false]
	i.guard = _cover > 0.0 or _rest > 0.0
	i.dodge = _slip_dir if _slip > 0.0 else Vector2.ZERO
	i.move.x = -toward * 0.8 if _rest > 0.0 else (toward if gap > 0.92 else 0.0)
	if _t < 0.0:
		_wait -= dt
		if _wait <= 0.0 and gap < 1.08 and _cover <= 0.0 and _slip <= 0.0 and _rest <= 0.0:
			_side = 1 - _side
			_t = 0.0
			var r := rng.randf()
			_wind = rng.randf_range(0.06, 0.16)
			_from = Vector2(-rng.randf_range(0.10, 0.30), 0.0)
			if rng.randf() < _sharp() or _answer:
				_wind = 0.20                   # Everything he has behind it.
				_from.x = -0.42
			_answer = false
			_to = Vector2(0.62, rng.randf_range(0.05, 0.16))
			if r < 0.25:
				_to.y = -0.24
			elif r < 0.40:
				_from = Vector2(-0.05, -0.34)
				_to = Vector2(0.5, 0.22)
		return
	_t += dt
	i.arm_active[_side] = true
	var p := _from * minf(_t / _wind, 1.0) if _t < _wind else _from.lerp(_to, minf((_t - _wind) / 0.09, 1.0))
	i.arm_offset[_side] = Vector2(p.x * toward, p.y)
	if _t > _wind + 0.16:
		_t = -1.0
		_wait = rng.randf_range(0.10, 0.42)
