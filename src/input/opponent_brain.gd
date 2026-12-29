class_name OpponentBrain
extends Node
## Computer fighter. It plays through the same FighterIntent as a human: strikes are
## hand paths with a visible wind-up, and it reacts with a human-like delay.

enum Mode { PASSIVE, GUARD, ACTIVE, SKILLED, DRILL }

const MODE_NAMES: Array[String] = ["Passivo", "In guardia", "Attivo", "Bravo", "Maestro"]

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
	[Vector2(-0.24, 0.04), Vector2(0.56, 0.05), 0.36],
	[Vector2(-0.32, 0.0), Vector2(0.50, -0.18), 0.38],
	[Vector2(-0.27, 0.18), Vector2(0.52, 0.34), 0.46],
	[Vector2(-0.24, 0.34), Vector2(0.50, 0.66), 0.54],
	[Vector2(-0.30, 0.30), Vector2(0.52, -0.38), 0.50],
	[Vector2(-0.22, -0.36), Vector2(0.50, 0.26), 0.50],
	[Vector2(-0.36, -0.02), Vector2(0.64, 0.02), 0.44],
	[Vector2(-0.26, 0.12), Vector2(0.54, -0.55), 0.48],
]
var outside := 1.32            ## Pelvis distance where nobody can touch anybody.
var inside := 0.96             ## Where his blows land.

## Who he is (see Temper), and what the fight has done to him so far.
var temper: Dictionary = Temper.of(&"neutro")
var hurt := 0.0                ## 0..1 health lost (set by the game).
var ahead := 0.0               ## Damage given minus taken, in tens (set by the game).
var _habits: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0]   ## What the player throws, by Temper.habit.
var _escapes: Array[float] = [0.5, 0.5, 0.5]            ## Where the player dodges: back, down, aside.
var _grudge := -1              ## The blow that beat him last time.
var _legs := 0.0               ## Kicks taken low: he moves worse and worse.
var _saw: Array[bool] = [false, false, false, false]
var _thrown: Array[bool] = [false, false, false, false]
var _saw_escape := false
var _incoming := 0             ## Kind of the blow he is reacting to.
var _song: Array = []          ## Blows left of the series he is playing.
var _taken := 0.0              ## Blows suffered in the last second.

## Arena: things that fall from the sky.
var greed := 0.5
var prize := NAN               ## Where it lies.
var _wants := false

## 0..1, how much he thinks. Without it a man reacts; with it he plays: real series that go
## on while they land and stop when they do not, answers after every dodge, a quick hand in
## the face of whoever takes too long to load, an attack when the other is out of breath.
var wits := 0.0
var strong := -1               ## The arm he counts on: 0 left, 1 right.
## Oddities of character, set by Quirk.
var tipsy := 0.0               ## Never where he should be, never when he should.
var patient := false           ## He does not strike first.
var mocking := 0.0             ## Seconds left with his hands down, on purpose.
var still := 0.0               ## Seconds in which he does nothing at all.
var dazed := 0.0               ## Seconds left with sand in his eyes.
## What he does with his body when he is not fighting (see Mime), and how soon again.
var mime := Mime.new()
var manners: Array = []
var _show_in := 4.0
signal performed(gesture: StringName)
var boxer := false             ## No kicks here, whatever he would like.
var moves: Array = []          ## His own series, tried before the ones everybody knows.
const SERIES: Array[Array] = [
	[JAB, CROSS, HOOK], [JAB, JAB, CROSS], [JAB, BODY, HOOK], [BODY, UPPERCUT], [CROSS, HOOK, BODY],
	[JAB, CROSS, LOW_KICK], [UPPERCUT, HOOK], [JAB, CROSS, BODY, UPPERCUT], [LOW_KICK, CROSS, HOOK], [BODY, BODY, HOOK, UPPERCUT]]
var _landed := false           ## His last blow found its man.
var _loading := 0.0            ## How long the player has been winding up.
var _judged := false           ## He has already decided what to do about it.
var _series := 0               ## Blows thrown in this attack.

var phase := Phase.STALK
var _phase_time := 0.0
var _crowded := 0.0            ## Seconds the player has been standing in his face.
var _mash := 0.0               ## How repetitive the player is being.
var _guard_left := 0.0
var _dodge_left := 0.0
var _dodge_dir := Vector2.ZERO
var _reaction := -1.0
var _pressure := 0.0           ## How much it has been hit lately.
var _saw_flying := false
var _punish := -1.0            ## Delay before answering a missed punch.
var _drift := 0.0
var _drift_left := 0.0


func _ready() -> void:
	process_physics_priority = -9
	_rng.randomize()


## A new man in front of the player, with what he remembers of him.
func become(id: Variant, remembers := -1) -> void:
	temper = Temper.of(id)
	_habits = [1.0, 1.0, 1.0, 1.0, 1.0]
	_escapes = [0.5, 0.5, 0.5]
	_grudge = remembers
	wits = 0.0
	boxer = false
	moves = []
	strong = -1
	tipsy = 0.0
	patient = false
	mocking = 0.0
	still = 0.0
	dazed = 0.0
	manners = Mime.OF.get(StringName(str(id)), [])
	_show_in = _rng.randf_range(2.0, 5.0)
	hurt = 0.0
	_legs = 0.0
	ahead = 0.0


## The blow that beat him last time.
func remember(kind: int) -> void:
	_grudge = kind


## Shows himself, if he can afford it. Nobody does it with a fist in front of his nose.
func show_off(which: StringName = &"") -> void:
	if manners.is_empty() and which == &"" or fighter == null or fighter.gear != null:
		return
	if which == &"":
		# His own twice as often as the others, never the same twice in a row.
		var pool := manners.filter(func(m: StringName) -> bool: return m != _shown)
		which = manners[0] if _shown != manners[0] and _rng.randf() < 0.4 else pool[_rng.randi() % pool.size()]
	_shown = which
	_show_in = _rng.randf_range(4.5, 9.0)
	mime.play(which)
	performed.emit(which)


var _shown: StringName = &""


## Between one attack and the next. A gesture is also an opening: he sees less, and later.
func _mannerisms(dt: float, distance: float, busy: bool) -> void:
	if mime.playing():
		if busy or phase != Phase.STALK or distance < inside + 0.08:
			mime.stop()
		else:
			_wait = maxf(_wait, 0.12)
			fighter.intent.guard = false
		return
	_show_in -= dt
	if _show_in < 0.0 and not busy and phase == Phase.STALK and distance > inside + 0.24 and still <= 0.0 and mocking <= 0.0:
		show_off()


## Something useful has landed. Not everybody runs for it. NAN = gone.
func tempt(x: float) -> void:
	if is_nan(prize) and not is_nan(x):
		_wants = _rng.randf() < 0.12 + 0.88 * greed * lerpf(0.55, 1.0, skill())
	prize = x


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
	_taken = 0.0
	_song = []
	mime.stop()
	_saw.fill(false)
	_enter(Phase.STALK)


## 0..1, rising quickly at first and never quite reaching 1.
func skill() -> float:
	return 1.0 - exp(-level / 6.5)


func _physics_process(dt: float) -> void:
	if fighter == null or fighter.opponent == null:
		return
	mime.fighter = fighter
	mime.tick(dt)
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
		Mode.DRILL:
			_teach(dt, intent)


## The trainer: one clear blow when asked, otherwise he just keeps his distance.
func drill(kind: int) -> void:
	_combo_left = 0
	_feint = false
	_throw(kind)


func drilling() -> bool:
	return _time >= 0.0


func ready_to_drill() -> bool:
	return fighter.state == Fighter.State.STABLE and fighter.opponent.state == Fighter.State.STABLE and absf(fighter.opponent.rig.com.x - fighter.rig.com.x) < 1.04


func _teach(dt: float, intent: FighterIntent) -> void:
	var to_foe := fighter.opponent.rig.com.x - fighter.rig.com.x
	var toward := signf(to_foe)
	if _time >= 0.0:
		if _advance_strike(dt, intent, toward):
			intent.arm_active = [false, false]
	var error := absf(to_foe) - 0.95
	intent.move = Vector2(toward * clampf(error * 4.0, -1.0, 1.0) * 0.8 if absf(error) > 0.05 else 0.0, 0.0)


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
	# A leg is long and has to turn: it needs longer than an arm to get there.
	if _time > _prepare + (0.0 if _feint else _duration + (0.09 if not _kick else (0.14 if _reach.y < 0.2 else 0.27))):
		_time = -1.0
		active[_side] = false
		if _feint:
			offset[_side] = Vector2.ZERO
		return true
	return false


# --- SKILLED -----------------------------------------------------------------------

## One of his has landed: the good ones follow it up.
func on_landed() -> void:
	_landed = true


func on_was_hit(low := false) -> void:
	_pressure = minf(_pressure + 0.34, 1.0)
	mime.stop()
	_show_in = maxf(_show_in, 1.5)
	_taken += 1.0
	if low:
		_legs = minf(_legs + 0.12, 0.8)
	if _time >= 0.0:
		return
	var s := skill()
	# Two in a row are enough: he covers up or gets out of there.
	var away := signf(fighter.rig.com.x - fighter.opponent.rig.com.x)
	if fighter.wall.can_escape() and _dodge_left <= 0.0 and _rng.randf() < 0.20 + 0.55 * s:
		_taken = 0.0
		_guard_left = 0.0
		_dodge_to(Vector2(-away, 0.0), 0.34)      # Behind him there is a wall: the way out is past the other man.
		_enter(Phase.STALK)
	elif _taken >= 2.0 - 0.7 * wits and _dodge_left <= 0.0 and _rng.randf() < lerpf(0.25, 0.80, s) * lerpf(1.0, 0.45, clampf(_fire(), 0.0, 1.0)):
		_taken = 0.0
		_guard_left = 0.0
		_dodge_to(Vector2(away, 0.0), 0.40)
		_enter(Phase.STALK)
	elif _rng.randf() < lerpf(0.35, 0.85, s):
		_guard_left = _rng.randf_range(0.35, 0.8)


## Up again: gloves high, and out of there before the other comes back.
func on_stood() -> void:
	calm()
	_guard_left = lerpf(0.5, 1.0, skill())
	_wait = _rng.randf_range(0.2, 0.7)


## Hurt men change: some catch fire, some think twice. -1..+1.6
func _fire() -> float:
	return float(temper.heart) * smoothstep(0.25, 0.85, hurt)


func _dodge_to(way: Vector2, seconds := 0.40) -> void:
	_dodge_dir = way
	_dodge_left = seconds


func _enter(next: Phase) -> void:
	phase = next
	_phase_time = 0.0
	var s := skill()
	match next:
		Phase.STALK:
			_wait = _rng.randf_range(0.7, 2.0) * lerpf(1.35, 0.55, s) * lerpf(1.0, float(temper.wait), lerpf(0.4, 1.0, s)) * clampf(1.0 - 0.40 * _fire(), 0.35, 1.5) + _pressure * 0.35
			_song = []
		Phase.OPEN:
			# The price of attacking: hands down, feet still. This is the player's moment.
			_wait = _rng.randf_range(0.8, 1.2) * lerpf(0.72, 0.34, s) * float(temper.open) * lerpf(1.0, 0.60, wits)


func _throw(kind: int, hurry := 1.0) -> void:
	var s := skill()
	if boxer and kind >= PUSH and kind <= HIGH_KICK:
		kind = [JAB, BODY, HOOK, CROSS][kind - PUSH]
	if fighter.bladed():
		kind = _with_blade(kind)
	var spec: Array = PUNCHES[kind]
	_side = 1 - _side if _combo_left > 0 else _rng.randi_range(0, 1)
	if kind == JAB:
		_side = 0
	elif strong >= 0 and kind <= BODY and _rng.randf() < 0.80:
		_side = strong
	_kick = kind >= PUSH and kind <= HIGH_KICK
	if _kick:
		_side = 0 if kind == PUSH and _rng.randf() < 0.6 else 1
	if kind >= CUT_DOWN:
		_side = 1
	elif fighter.bladed() and not _kick:
		_side = 0
	_time = 0.0
	# The wind-up is the player's cue: shorter with skill, never gone.
	_prepare = float(spec[2]) * lerpf(1.25, 0.74, s) * hurry * _rng.randf_range(0.88 - 0.4 * tipsy, 1.15 + 0.7 * tipsy)
	_duration = lerpf(0.17, 0.12, s)
	_windup = spec[0] + Vector2(_rng.randf_range(-0.04, 0.04), _rng.randf_range(-0.03, 0.03))
	_reach = spec[1] + Vector2(0.0, _rng.randf_range(-0.05, 0.05))


## With a sword in his hand he cuts and thrusts; without it he makes do.
func _with_blade(kind: int) -> int:
	if fighter.rig.severed[1]:
		return kind if kind >= PUSH else (CROSS if not fighter.rig.severed[0] and _rng.randf() < 0.5 else PUSH)
	if kind >= PUSH:
		return PUSH if _rng.randf() < 0.35 else CUT_LEG
	if not fighter.gear.pointed():
		return CUT_DOWN if _rng.randf() < 0.65 else CUT_UP      # A club is swung, never poked.
	var r := _rng.randf()
	return CUT_DOWN if r < 0.16 else (THRUST if r < 0.70 else (CUT_UP if r < 0.86 else CUT_LEG))


## What he loves, bent by what he sees in front of him.
func _pick() -> int:
	var foe := fighter.opponent
	if _song.size():
		var next: int = _song.pop_front()
		if wits > 0.0 and next in [JAB, CROSS, HOOK] and foe.arms.guard_amount() > 0.5 and _rng.randf() < wits:
			return BODY                # The series says head, the gloves are at the head.
		return next
	var s := skill()
	if foe.arms.guard_amount() > 0.5 and _rng.randf() < lerpf(0.25, 0.75, s):
		return BODY if _rng.randf() < 0.7 else PUSH      # A high guard leaves the ribs open.
	var love: Array = temper.love.duplicate()
	var smart := s * (0.4 + float(temper.learns))
	var all := _escapes[0] + _escapes[1] + _escapes[2]
	if all > 3.0:
		# He ducks? From below. He leans back? Longer blows. He slips? Round the side.
		love[UPPERCUT] += 60.0 * smart * _escapes[1] / all
		love[LOW_KICK] += 20.0 * smart * _escapes[1] / all
		love[CROSS] += 45.0 * smart * _escapes[0] / all
		love[PUSH] += 25.0 * smart * _escapes[0] / all
		love[HOOK] += 60.0 * smart * _escapes[2] / all
	var sum := 0.0
	for v: float in love:
		sum += v
	var r := _rng.randf() * sum
	for k in love.size():
		r -= love[k]
		if r <= 0.0:
			return k
	return JAB


func _think(dt: float, intent: FighterIntent) -> void:
	measure()
	var foe := fighter.opponent
	var s := skill()
	var to_foe := foe.rig.com.x - fighter.rig.com.x
	var toward := signf(to_foe)
	var distance := absf(to_foe)
	var fire := _fire()
	_pressure = move_toward(_pressure, 0.0, dt * 0.35)
	_mash = move_toward(_mash, 0.0, dt * 0.9)
	_taken = move_toward(_taken, 0.0, dt * 1.6)
	_legs = move_toward(_legs, 0.0, dt * 0.02)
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
		if foe.state >= Fighter.State.FALLING and fighter.state == Fighter.State.STABLE and not mime.playing() and _show_in < 6.0:
			show_off()                    # Over somebody who is on the ground, always.
		return

	if still > 0.0:
		still -= dt
		intent.clear()
		intent.arm_active = [true, true]
		intent.arm_offset = [Vector2(-0.10 * toward, -0.45), Vector2(-0.10 * toward, -0.45)]
		_enter(Phase.STALK)
		return
	dazed = maxf(dazed - dt, 0.0)
	_react(dt, foe, distance, toward, s)
	if tipsy > 0.0 and phase == Phase.STALK and _dodge_left <= 0.0 and _rng.randf() < dt * 0.9 * tipsy:
		_dodge_to([Vector2(-toward, 0), Vector2(0, -1), Vector2(0, 1), Vector2(toward * 0.5, 0)][_rng.randi() % 4], _rng.randf_range(0.2, 0.5))
	_crowded = _crowded + dt if distance < inside + 0.04 and phase == Phase.STALK else 0.0
	_drift_left -= dt
	if _drift_left <= 0.0:
		_drift_left = _rng.randf_range(0.35, 1.1)
		_drift = _rng.randf_range(-0.13, 0.11) * (float(temper.drift) + 3.0 * tipsy) * (1.0 - _legs)

	# Unarmed men keep the distance they like; with a sword the blade decides.
	var liked := 0.0 if fighter.bladed() else float(temper.near)
	var wanted := outside + liked + _drift + _pressure * 0.12 * (1.0 - clampf(fire, 0.0, 1.0)) - 0.10 * clampf(fire, 0.0, 1.0)
	var pace := lerpf(0.60, 0.95, s) * (1.0 - 0.5 * _legs)
	var tired := fighter.arms.vigor < 0.55
	if foe.shock > 0.4 and fire < 0.5 and s < 0.5:
		wanted = outside + 0.25           # Lets a stunned man breathe. The good ones do not.
	elif tired:
		wanted += 0.22                    # Out of breath: he buys time.
	if foe.bladed() and not fighter.bladed() and phase == Phase.STALK:
		wanted += float(foe.gear.weapon.reach) * 0.45      # Steel in front of him: he thinks about it.
	var fetching := not is_nan(prize) and _wants and fighter.gear == null and phase == Phase.STALK
	if fetching and foe.squat > 0.02 and distance < outside + 0.1:
		fetching = false
		_wait = 0.0                       # Not while I am looking.
	elif fetching:
		_wait = maxf(_wait, 0.25)
	match phase:
		Phase.STALK:
			if patient and _phase_time < 9.0 and _crowded <= 0.0:
				_wait = maxf(_wait, 0.2)        # The first move is yours.
			_wait -= dt * (1.0 + 1.6 * wits * float(foe.arms.vigor < 0.45))      # He sees who is out of breath.
			_wait -= dt * (1.8 if foe.shock > 0.4 and s > 0.5 else 1.0) * (1.0 + 0.6 * s * float(foe.wall.cornered()))
			if _crowded > lerpf(0.8, 0.30, s):
				_crowded = 0.0
				if _rng.randf() < 0.30 + 0.4 * s * float(temper.dodge) and fire < 0.4:
					_dodge_to(Vector2(-toward, 0), 0.36)      # Too close: out, and start again.
				else:
					_begin(1 + int(_rng.randf() < s), JAB if _rng.randf() < 0.45 else UPPERCUT)
			elif fighter.wall.pinned > lerpf(1.5, 0.45, s) and _dodge_left <= 0.0 and distance < 1.2:
				fighter.wall.pinned = 0.0
				if _rng.randf() < 0.25 + 0.6 * s:
					_dodge_to(Vector2(toward, 0), 0.34)       # Under his arms, and out.
				else:
					_begin(1, BODY)
			elif _wait <= 0.0 and not tired and _dodge_left <= 0.0:
				_guard_left = 0.0
				_enter(Phase.ENTER)
		Phase.ENTER:
			wanted = inside - 0.06
			pace = lerpf(0.80, 1.0, s)
			if distance < inside + 0.05 + maxf(liked, 0.0) * 0.5:
				var count := 1 + int(_rng.randf() * (lerpf(0.8, 2.4, s) + float(temper.combo) * lerpf(0.3, 1.0, s) + 0.8 * maxf(fire, 0.0)))
				if temper.song.size() and _rng.randf() < 0.20 + 0.30 * s and not fighter.bladed():
					_song = temper.song.duplicate()
					count = _song.size()
				if not fighter.bladed() and _rng.randf() < 0.85 * wits:
					_song = _compose()
					count = _song.size()
				_begin(count, _pick())
			elif _phase_time > 1.3:
				_enter(Phase.STALK)       # The player will not have it: start over.
		Phase.STRIKE:
			wanted = inside + 0.09 if _kick else inside - 0.10 - 0.10 * wits * float(_series > 0)      # A leg needs room.
			pace = 1.0
			if _time < 0.0:
				_enter(Phase.OPEN)
			elif _advance_strike(dt, intent, toward):
				_combo_left -= 1
				_feint = false
				_series += 1
				if _landed and _combo_left == 0 and _series < 6 and _rng.randf() < 0.75 * wits:
					_combo_left = 1        # It is working: one more.
				elif not _landed and _series >= 2 and foe.intent.dodge != Vector2.ZERO and _rng.randf() < 0.6 * wits:
					_combo_left = 0        # Hitting the air: enough, before it costs him.
				var follow := 0.42 if _landed else 0.14      # Who staggers back is followed.
				_landed = false
				if _combo_left > 0 and distance < inside + 0.19 + follow * wits and fighter.arms.vigor > lerpf(0.30, 0.20, wits):
					_throw(_pick(), lerpf(0.70, 0.50, wits))
				else:
					_combo_left = 0
					_enter(Phase.OPEN)
		Phase.OPEN:
			wanted = distance
			_wait -= dt
			if _wait <= 0.0:
				_enter(Phase.STALK)
				if _rng.randf() < 0.55 * float(temper.dodge) and not fighter.bladed() and distance < inside + 0.12:
					_dodge_to(Vector2(-toward, 0), 0.30)      # In, out.
	if phase != Phase.STRIKE:
		intent.arm_active = [false, false]
		intent.leg_active = [false, false]
		if mocking > 0.0:
			mocking -= dt
			intent.arm_active = [true, true]
			intent.arm_offset = [Vector2(-0.12 * toward, -0.50), Vector2(-0.12 * toward, -0.50)]
	intent.dodge = _dodge_dir if _dodge_left > 0.0 and phase != Phase.STRIKE else Vector2.ZERO
	var shell := float(temper.cover) * (1.0 if hurt < 0.5 or fire > 0.4 else 1.5)
	var behind_gloves := phase == Phase.STALK and distance < outside + 0.10 and fposmod(_phase_time * 0.37 + 0.13, 1.0) < shell
	intent.guard = (_guard_left > 0.0 or behind_gloves) and phase != Phase.STRIKE and phase != Phase.OPEN and _dodge_left <= 0.0
	_mannerisms(dt, distance, _guard_left > 0.0 or _dodge_left > 0.0 or _reaction >= 0.0 or _punish >= 0.0 or fetching or foe.bladed())
	if mime.playing():
		wanted = maxf(wanted, distance)      # Feet still while he is at it.
		intent.guard = false
	var error := distance - wanted
	var step := clampf(error * 4.0, -1.0, 1.0) * pace if absf(error) > 0.04 else 0.0
	if _dodge_left > 0.0 and _dodge_dir.x != 0.0:
		step = signf(_dodge_dir.x * toward)      # With the feet too, not only with the head.
	intent.move = Vector2(toward * step, 0.0)
	if fetching and _dodge_left <= 0.0:
		var away := prize - fighter.rig.com.x
		intent.move.x = clampf(away * 6.0, -1.0, 1.0) if absf(away) > 0.12 else 0.0
		intent.guard = intent.guard and absf(away) > 0.40


func _begin(count: int, kind: int) -> void:
	_enter(Phase.STRIKE)
	_combo_left = 0
	_dodge_left = 0.0
	_series = 0
	_landed = false
	_feint = count > 1 and _rng.randf() < skill() * float(temper.feint)
	_throw(kind)
	_combo_left = count


## A series: his own, or one of those everybody learns, cut short when he is tired.
func _compose() -> Array:
	var from: Array = moves if moves.size() and _rng.randf() < 0.6 else SERIES
	var out: Array = (from[_rng.randi() % from.size()] as Array).duplicate()
	if fighter.arms.vigor < 0.5 and out.size() > 2:
		out.resize(2)
	return out


## The heavy punch is the best weapon of whoever is playing, and it takes time to load. A
## thinking man does not stand there: he jabs it in the bud, or steps out and comes back.
func _spoil(dt: float, foe: Fighter, distance: float, toward: float) -> void:
	var loaded := maxf(foe.arms.load[0] if foe.arms.offset[0].x < -0.12 else 0.0, foe.arms.load[1] if foe.arms.offset[1].x < -0.12 else 0.0)
	if loaded < 0.30:
		_loading = 0.0
		_judged = false
		return
	_loading += dt
	if _judged or _loading < lerpf(0.16, 0.07, wits) or phase != Phase.STALK or distance > outside + 0.18:
		return
	_judged = true
	if _rng.randf() > wits * (1.0 - 0.6 * fighter.shock):
		return
	if distance < inside + 0.14 and _rng.randf() < 0.55 and fighter.arms.vigor > 0.3:
		_reaction = -1.0
		_dodge_left = 0.0
		_guard_left = 0.0
		_song = [JAB, CROSS] if _rng.randf() < 0.5 else [JAB, BODY]
		_begin(2, _pick())
		_prepare *= 0.45                # Straight from where the hand is.
	else:
		_reaction = -1.0
		_dodge_to(Vector2(-toward, 0) if not fighter.wall.cornered() else Vector2(0, -1), 0.34)
		_punish = 0.36


## How well he knows this kind of blow: seen many times tonight, or paid for last time.
func known(kind: int) -> float:
	var sum := 0.0
	for v in _habits:
		sum += v
	var share := _habits[kind] / sum
	return clampf((share - 0.24) * float(temper.learns) * smoothstep(8.0, 20.0, sum), 0.0, 0.45) + (0.22 if kind == _grudge else 0.0)


## Sees the player's strike after a human delay, then dodges, guards or misses it.
## The same thing over and over is easier to read.
func _react(dt: float, foe: Fighter, distance: float, toward: float, s: float) -> void:
	if wits > 0.0 and not fighter.bladed():
		_spoil(dt, foe, distance, toward)
	var flying := foe.arms.thrust[0] > 0.1 or foe.arms.thrust[1] > 0.1 or foe.legs.thrust[0] > 0.1 or foe.legs.thrust[1] > 0.1
	if flying and not _saw_flying:
		_mash = minf(_mash + 1.0, 5.0)
		# A punch thrown from out of range gets an answer.
		if distance > inside + 0.06 and distance < outside + 0.12 and phase == Phase.STALK and _rng.randf() < lerpf(0.15, 0.80, s) * float(temper.counter):
			_punish = lerpf(0.32, 0.12, s)
	_saw_flying = flying
	var slipping := foe.intent.dodge != Vector2.ZERO
	if slipping and not _saw_escape:
		_escapes[0 if absf(foe.intent.dodge.x) > 0.5 else (1 if foe.intent.dodge.y < 0.0 else 2)] += 1.0
	_saw_escape = slipping
	# Each limb is watched by itself: the second hand of a one-two is news too.
	for limb in 4:
		var leg := limb >= 2
		var at: Vector2 = foe.legs.offset[limb - 2] if leg else foe.arms.offset[limb]
		var alive := (foe.legs.side == limb - 2) if leg else foe.arms.effort[limb] > 0.4
		var cocked := alive and (leg or at.x < -0.05 or at.y < -0.10)
		var leaving := alive and at.x > 0.05 or foe.limb_thrust(limb) > 0.1
		var threat := distance < outside + 0.20 and (cocked or leaving)
		if threat and not _saw[limb]:
			_incoming = Temper.habit(limb, 0.0 if leg else foe.arms.dip(limb), foe.limb_load(limb), not leg and at.y < -0.12 and at.x > 0.0)
			var quick := lerpf(0.20, 0.035, s) * _rng.randf_range(0.6, 1.4)
			if _reaction < 0.0:
				_reaction = quick
		if foe.limb_thrust(limb) > 0.1 and not _thrown[limb]:
			_habits[Temper.habit(limb, 0.0 if leg else foe.arms.dip(limb), foe.limb_load(limb), not leg and at.y < -0.12)] += 1.0
		_thrown[limb] = foe.limb_thrust(limb) > 0.1
		_saw[limb] = threat
	if _punish >= 0.0:
		_punish -= dt
		if _punish < 0.0 and phase == Phase.STALK and distance < outside + 0.16:
			_dodge_left = 0.0
			_guard_left = 0.0
			_song = []
			if _rng.randf() < wits and not fighter.bladed():
				_song = [[CROSS, HOOK], [CROSS, BODY, HOOK], [HOOK, CROSS], [UPPERCUT, HOOK], [BODY, UPPERCUT, HOOK]][_rng.randi() % 5]
				_begin(_song.size(), _pick())
				_prepare *= lerpf(1.0, 0.65, wits)
			else:
				_begin(1 + int(_rng.randf() < s * 0.6), CROSS if _rng.randf() < 0.6 else HOOK)
	if _reaction < 0.0:
		return
	_reaction -= dt
	if _reaction >= 0.0 or _dodge_left > 0.06:
		return
	# A blow of his own that has not left yet can still be called off.
	var early := phase == Phase.STRIKE and _time >= 0.0 and _time < _prepare * 0.85
	if phase == Phase.STRIKE and not early:
		return
	var read := lerpf(0.34, 0.80, s) + 0.20 * wits + float(temper.read) + known(_incoming) + maxf(_mash - 1.5, 0.0) * 0.12
	read *= 1.0 - 0.5 * fighter.shock
	if dazed > 0.0:
		read *= 0.35
	if mime.playing():
		read *= 0.75
	if mocking > 0.0:
		read += 0.35                 # He was waiting for exactly that.
	if phase == Phase.OPEN:
		read *= lerpf(0.10, 0.50, s) + 0.25 * wits      # He has just attacked: this is when he can be caught.
	elif early:
		read *= lerpf(0.25, 0.80, s) * (0.4 if _fire() > 0.4 else 1.0)
	if _rng.randf() > read:
		return
	if early:
		_time = -1.0
		_combo_left = 0
		_feint = false
		fighter.intent.arm_active = [false, false]
		fighter.intent.leg_active = [false, false]
		_enter(Phase.STALK)
		_wait = minf(_wait, 0.45)
	var agile := float(temper.dodge) * lerpf(0.75, 1.15, s) * (1.0 - _legs) * lerpf(0.4, 1.0, fighter.arms.vigor)
	if fighter.bladed():
		agile = minf(agile, 0.40)
	if _rng.randf() < agile + 0.22 * wits * (1.0 - _legs):
		_dodge_to(_way_out(toward, s))
		if phase == Phase.STALK and _rng.randf() < maxf(float(temper.counter) * lerpf(0.55, 1.0, s), wits):
			_punish = _dodge_left + lerpf(0.10, 0.0, s)      # Dodge, then answer.
		elif phase == Phase.OPEN:
			_enter(Phase.STALK)
	elif phase != Phase.OPEN:
		_guard_left = _rng.randf_range(0.35, 0.75)


## Good fighters go where that blow does not reach; the others go where they always go.
func _way_out(toward: float, s: float) -> Vector2:
	if fighter.wall.cornered():
		# Nothing behind: past him, or down.
		return Vector2(toward, 0) if _rng.randf() < 0.2 + 0.55 * s else Vector2(0, -1)
	var ways: Array = temper.ways.duplicate()
	if _rng.randf() < 0.25 + 0.6 * s:
		match _incoming:
			0, 1: ways = [1, 1 + ways[1] * 2, 1 + ways[2] * 2]
			2: ways = [2, 0, 3]
			3, 4: ways = [4, 0, 0]
	for limb in 4:
		if fighter.opponent.limb_thrust(limb) > 0.05 or limb < 2 and fighter.opponent.arms.offset[limb].x > 0.10:
			ways = [6, 1, 1]              # Already on its way: only distance helps now.
	var r := _rng.randf() * (float(ways[0]) + float(ways[1]) + float(ways[2]))
	if r < ways[0]:
		return Vector2(-toward, 0)
	return Vector2(0, -1) if r < float(ways[0]) + float(ways[1]) else Vector2(0, 1)
