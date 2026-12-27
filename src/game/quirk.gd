class_name Quirk
extends RefCounted
## What makes a role a role. Every man of the arena may have one habit that changes the
## fight: he steals your breath, plays dead, sleeps, begs for mercy. The rules of the fight
## stay the same for both; a quirk only decides what this man does with them.

var id: StringName = &""
var flow: GameFlow
var t := 0.0
var _done := false
var _timer := 0.0
var _base := 1.0               ## His strength before the quirk touches it.
var _boost := 0.0              ## Seconds of extra strength left.
var _nap := 0.0
var _begun := false


func _init(f: GameFlow) -> void:
	flow = f


## Called when the fight is set up, after rules and brain know who he is.
func begin(name: StringName) -> void:
	id = name
	t = 0.0
	_done = false
	_begun = false
	_boost = 0.0
	_nap = 0.0
	_timer = randf_range(5.0, 9.0)
	_base = flow.rules.damage_scale[1]
	flow.rules.last_word = _last_word
	var brain := flow.match_node.brain
	match id:
		&"drunk": brain.tipsy = 1.0
		&"monk": brain.patient = true
		&"glass": _base *= 1.7
		&"sleeper": brain.still = 9.0


func end() -> void:
	id = &""
	flow.rules.last_word = Callable()


## The bell: health has just been given out.
func on_start() -> void:
	if id == &"glass":
		flow.rules.health[1] = 48.0


func tick(dt: float) -> void:
	if id == &"" or not flow.rules.active:
		return
	t += dt
	_timer -= dt
	_boost = maxf(_boost - dt, 0.0)
	var rules := flow.rules
	var brain := flow.match_node.brain
	var life := rules.health[1] / 100.0
	var far := absf(flow.match_node.player.rig.com.x - flow.match_node.opponent.rig.com.x)
	var up := flow.match_node.opponent.state < Fighter.State.FALLING
	rules.damage_scale[1] = _base * (1.7 if _boost > 0.0 else 1.0)
	match id:
		&"fuse":
			rules.damage_scale[1] = _base * lerpf(0.9, 2.0, pow(1.0 - life, 1.4))
			if life < 0.35:
				_once("quirk")
		&"sleeper":
			if not _done and (t > 9.0 or life < 0.90):
				_wake()
		&"medic":
			_nap = _nap + dt if far > 1.45 and brain._time < 0.0 else 0.0
			if _nap > 1.0 and life < 0.80 and up:
				rules.health[1] = minf(rules.health[1] + 5.0 * dt, 80.0)
				_once("quirk")
			brain.temper = _with(brain.temper, "near", 0.42 if life < 0.55 else 0.0)
		&"coward":
			if not _done and life < 0.45 and up and brain._time < 0.0:
				# On his knees, or almost. It is a lie.
				_done = true
				brain.still = 2.0
				_timer = 2.0
				flow.speak_now("quirk")
			elif _done and _timer < 0.0 and _timer > -0.2 and up:
				_timer = -1.0
				_boost = 1.6
				brain._begin(3, OpponentBrain.CROSS)
		&"mocker":
			if _timer < 0.0 and up and brain.phase == OpponentBrain.Phase.STALK:
				_timer = randf_range(6.0, 10.0)
				brain.mocking = 1.5
				flow.speak_now("quirk")
		&"talker":
			if _timer < 0.0 and up:
				_timer = randf_range(5.0, 8.0)
				flow.speak_now("quirk")
		&"noble":
			if not _done and life < 0.72:
				_done = true
				flow.speak_now("quirk")
				_base *= 1.3
				brain.wits = 1.0
				brain.temper = _with(_with(brain.temper, "wait", 0.45), "combo", 1.8)


## After each blow that hurt somebody.
func on_damage(victim: int, amount: float) -> void:
	if id == &"" or amount <= 0.0:
		return
	var rules := flow.rules
	if victim == 0:
		match id:
			&"vampire":
				rules.health[1] = minf(rules.health[1] + amount * 0.55, 100.0)
				if rules.health[1] < 90.0:
					_once("quirk")
			&"thief":
				# Hands lighter than feathers: what goes is your breath.
				rules.stamina[0] = maxf(rules.stamina[0] - 0.12, 0.0)
				rules.stamina[1] = minf(rules.stamina[1] + 0.12, 1.0)
				_once("quirk")
	elif id == &"sleeper" and not _done:
		_wake()


func _wake() -> void:
	_done = true
	flow.match_node.brain.still = 0.0
	flow.match_node.brain._wait = 0.0
	_base *= 1.25
	flow.speak_now("quirk")
	flow.sound.play(&"grunt", 0.8, 0.8)


func _once(moment: String) -> void:
	if not _begun:
		_begun = true
		flow.speak_now(moment)


## The first time he should stay down, he only pretends.
func _last_word(who: int) -> bool:
	if who == 0:
		return flow.not_yet()
	if id != &"actor" or _done:
		return false
	_done = true
	flow.rules.health[1] = 1.0
	var man := flow.match_node.opponent
	man.shock = 1.0
	man.drop(man.opponent.facing_basis().x, false)
	flow.play_dead()
	return true


static func _with(temper: Dictionary, key: String, value: float) -> Dictionary:
	if is_equal_approx(float(temper[key]), value):
		return temper
	var out := temper.duplicate()
	out[key] = value
	return out
