class_name FightRules
extends Node
## Health, stamina, counters and knockouts. Damage always comes from the impulse the
## physics engine measured, so a lazy or grazing punch is worth little by itself.

signal damaged(victim: int, amount: float, hit: HitEvent, counter: bool)
signal perfect_dodge(who: int)
signal strike_thrown(who: int)
signal dodge_started(who: int)
signal knocked_down(who: int)
signal knocked_out(who: int)
signal counted(who: int)               ## Out of energy, but he may beat the count.
signal combo_changed(who: int, count: int)
signal slammed(who: int, amount: float, speed: float, side: float, soft: bool)   ## Against a wall, a car, a fence, the ropes.
signal stoned(attacker: int, hit: HitEvent)   ## Hit with what he had in his hand.
signal shoved(who: int)                ## Up again with his back to the wall: he makes himself room.
signal drew_blood(hit: HitEvent, victim: int, power: float, cut: float)

const Seg := BodyProfile.Seg
const PUNCH_COST := 0.125
const KICK_COST := 0.19
const DODGE_COST := 0.07
const WHIFF_COST := 0.055         ## Hitting the air tires more than hitting a man.
const MIN_STRIKE_SPEED := 1.6     ## An arm leaning or brushing is not a punch.
const MAX_DOWNS := 3              ## The fourth time is the last, count or no count.
const REGEN := 0.24               ## Per second while not attacking.
const COMBO_TIME := 1.1
const COUNTER_TIME := 1.1
const DODGE_WINDOW := 0.42        ## The strike must come within this time of the dodge.
const STRIKE_FLIGHT := 0.16       ## After this long a thrown punch has either landed or missed.

var match_node: Match
var blades: BladeRules            ## Set in the Colosseum only.
var active := false
var rooted: Array[float] = [1.0, 1.0]         ## How much of a push each of them feels.
var last_word := Callable()       ## who -> true: he does not go down for good this time (see Quirk).
var mortal := false               ## Nobody counts: whoever goes down stays down.
var health: Array[float] = [100.0, 100.0]
var stamina: Array[float] = [1.0, 1.0]
var combo: Array[int] = [0, 0]
var counter_left: Array[float] = [0.0, 0.0]
var landed: Array[int] = [0, 0]
var best_combo: Array[int] = [0, 0]
var perfects: Array[int] = [0, 0]
## Damage dealt in the current round, for the judges.
var round_damage: Array[float] = [0.0, 0.0]
## What each fighter wears on the hands: damage, shock, how easily it cuts.
const HAND_EFFECT := {&"guantoni": [0.94, 1.15, 0.55], &"mma": [1.0, 1.0, 1.0], &"nude": [1.05, 0.92, 1.7], &"fasce": [1.02, 0.97, 1.35]}
var damage_scale: Array[float] = [1.0, 1.0]   ## Dealt by each fighter (difficulty).
var breath: Array[float] = [1.0, 1.0]         ## Recovery of the wind in this round (the corner).
var counter_time := COUNTER_TIME
## What makes one man different from another in the same fight, [player, opponent].
var craft: Array[Array] = [[1.0, 1.0, 1.0, 1.0, 1.0], [1.0, 1.0, 1.0, 1.0, 1.0]]      ## Damage by kind of blow (Temper.habit).
var rhythm: Array[float] = [0.06, 0.06]       ## What each blow of a series adds to the next.
var effort: Array[float] = [1.0, 1.0]         ## Breath a blow costs...
var agility: Array[float] = [1.0, 1.0]        ## ...and a dodge.
var bruise: Array[float] = [1.0, 1.0]         ## How much the wall hurts him.
var guarded: Array[float] = [1.0, 1.0]        ## Everything he takes is multiplied by this.
var mend: Array[float] = [0.0, 0.0]           ## More health back between two rounds.
var most_downs := MAX_DOWNS
var toll := 1.0                               ## What every fist and kick costs: lower = longer fights.
var softness: Array[Dictionary] = [{}, {}]    ## Per victim: part of the body -> how much more it hurts.

var thrown: Array[int] = [0, 0]
var dealt: Array[float] = [0.0, 0.0]          ## Damage over the whole fight.
var downs: Array[int] = [0, 0]                ## Counts suffered in the whole fight.
var round_downs: Array[int] = [0, 0]
var falls: Array[int] = [0, 0]                ## Times on the canvas, for any reason.
var round_falls: Array[int] = [0, 0]
var blows: Array[Array] = [[0.0, 0.0, 0.0, 0.0, 0.0], [0.0, 0.0, 0.0, 0.0, 0.0]]   ## Damage by kind (Temper.habit).
var _last_blow: Array[float] = [0.0, 0.0]

var _combo_left: Array[float] = [0.0, 0.0]
var _habit: Array[int] = [-1, -1]             ## Last kind of punch landed by each...
var _repeats: Array[int] = [0, 0]             ## ...and how many times in a row.
var _was_thrust: Array[bool] = [false, false, false, false, false, false, false, false]
## Per arm: a thrown punch that has not landed yet, and whether the hand came back.
var _loaded: Array[bool] = [false, false, false, false, false, false, false, false]
var _weight: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]   ## Wind-up behind the punch, 0..1.
## Rushed punches are worth less: 1 = thrown with rhythm, 0.5 = mashed and out of breath.
var _fresh: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
var _dip: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]      ## Cocked low: an uppercut.
var _flight: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]   ## Time since it was thrown.
var _cocked: Array[bool] = [true, true, true, true, true, true, true, true]
var _was_dodging: Array[bool] = [false, false]
var _threat: Array[float] = [9.0, 9.0]        ## Time since each fighter last threw.
var _dodge_test: Array[float] = [-1.0, -1.0]  ## Seconds left to prove the dodge worked.
var _rest: Array[float] = [0.0, 0.0]


func _ready() -> void:
	process_physics_priority = 20


func bind(m: Match) -> void:
	match_node = m
	m.tracker.hit_finished.connect(_on_hit)
	m.fighters_changed.connect(_watch_fighters)
	_watch_fighters()


func _watch_fighters() -> void:
	for who in 2:
		fighter(who).state_changed.connect(func(s: Fighter.State) -> void:
			if s == Fighter.State.FALLING and active:
				falls[who] += 1
				round_falls[who] += 1
				knocked_down.emit(who))
		fighter(who).stood.connect(func() -> void: _make_room(who))
		fighter(who).wall.crashed.connect(func(speed: float, side: float, soft: bool) -> void: _on_crash(who, speed, side, soft))
		fighter(who).wall.escaped.connect(func() -> void:
			stamina[who] = maxf(stamina[who] - 0.06, 0.0))


func fighter(who: int) -> Fighter:
	return match_node.player if who == 0 else match_node.opponent


## fresh: a new fight. Otherwise the corner only patches up a little.
func start_round(fresh := true) -> void:
	for who in 2:
		health[who] = 100.0 if fresh else minf(health[who] + 14.0 * fighter(who).profile.wind + mend[who], 100.0)
	round_damage = [0.0, 0.0]
	round_downs = [0, 0]
	round_falls = [0, 0]
	_habit = [-1, -1]
	stamina = [1.0, 1.0]
	combo = [0, 0]
	counter_left = [0.0, 0.0]
	_combo_left = [0.0, 0.0]
	_was_thrust.fill(false)
	_loaded.fill(false)
	_cocked.fill(true)
	_was_dodging = [false, false]
	_threat = [9.0, 9.0]
	_dodge_test = [-1.0, -1.0]


func reset_stats() -> void:
	landed = [0, 0]
	best_combo = [0, 0]
	perfects = [0, 0]
	thrown = [0, 0]
	dealt = [0.0, 0.0]
	downs = [0, 0]
	falls = [0, 0]
	blows = [[0.0, 0.0, 0.0, 0.0, 0.0], [0.0, 0.0, 0.0, 0.0, 0.0]]


## Two men like any other: nobody has gifts, nobody has soft spots.
func level_field() -> void:
	softness = [{}, {}]
	breath = [1.0, 1.0]
	rooted = [1.0, 1.0]
	craft = [[1.0, 1.0, 1.0, 1.0, 1.0], [1.0, 1.0, 1.0, 1.0, 1.0]]
	rhythm = [0.06, 0.06]
	effort = [1.0, 1.0]
	agility = [1.0, 1.0]
	bruise = [1.0, 1.0]
	guarded = [1.0, 1.0]
	mend = [0.0, 0.0]
	most_downs = MAX_DOWNS
	counter_time = COUNTER_TIME


## The kind of blow that did most of the work.
func best_blow(who: int) -> int:
	return blows[who].find(blows[who].max())


## 0..1, how well somebody is fighting: precise, evasive, giving more than he takes.
func form(who: int) -> float:
	var accuracy := landed[who] / maxf(thrown[who], 6.0)
	var share := dealt[who] / maxf(dealt[0] + dealt[1], 30.0)
	return clampf(0.40 * smoothstep(0.10, 0.60, accuracy) + 0.40 * smoothstep(0.15, 0.65, share) + 0.20 * minf(perfects[who] / 3.0, 1.0), 0.0, 1.0)


## After this many times on the canvas nobody lets him go on.
func can_rise(who: int) -> bool:
	return downs[who] <= most_downs


## 0..1+, how badly the last blow left him: how hard it was and where, how often he has
## been down, how much work he has done. A man who is fighting well has more to give.
func damage_done(who: int) -> float:
	var hard := clampf(_last_blow[who] / (13.0 * toll), 0.0, 1.25)
	return clampf(0.10 + 0.52 * hard + 0.24 * (downs[who] - 1) + 0.10 * (1.0 - stamina[who]) - 0.26 * form(who) - 0.22 * (fighter(who).profile.toughness - 1.0), 0.0, 1.3)


## Back on his feet, with as much left as his fight has earned him. Never twice the same.
func rise(who: int) -> void:
	health[who] = clampf(lerpf(14.0, 38.0, form(who)) + randfn(0.0, 4.0) - 8.0 * damage_done(who), 7.0, 45.0)
	stamina[who] = randf_range(0.45, 0.80)
	stamina[1 - who] = maxf(stamina[1 - who], 0.8)


## Damage from an edge: no combos, no counts, just what it did.
func wound(attacker: int, victim: int, amount: float, hit: HitEvent) -> void:
	amount *= minf(damage_scale[attacker], 1.0) * (1.2 if counter_left[attacker] > 0.0 else 1.0)
	counter_left[attacker] = 0.0
	_loaded[attacker * 4 + 1] = false      # The fist behind the blade is the same blow, not a second one.
	landed[attacker] += 1
	dealt[attacker] += amount
	round_damage[attacker] += amount
	_last_blow[victim] = amount
	damaged.emit(victim, amount, hit, false)
	hurt(victim, amount)


## Health lost by any means. In the arena nobody counts to ten.
func hurt(who: int, amount: float) -> void:
	if not active:
		return
	health[who] = maxf(health[who] - amount, 0.0)
	if health[who] <= 0.0 and last_word.is_valid() and last_word.call(who):
		return
	if health[who] <= 0.0:
		fighter(who).knocked_out = true
		knocked_out.emit(who)


func _physics_process(dt: float) -> void:
	if not active or match_node == null:
		return
	if blades:
		blades.tick(dt)
		if not active:
			return
	for who in 2:
		var f := fighter(who)
		_threat[who] += dt
		# A clean punch does not drop a fresh man: he must be worn down or out of breath.
		f.grit = lerpf(0.42, 1.10, smoothstep(0.10, 0.80, 1.0 - health[who] / 100.0)) * lerpf(1.25, 1.0, f.arms.vigor)
		if not mortal:                 # Each time he goes down he learns to stay up.
			f.grit /= 1.0 + 0.40 * round_falls[who]
		_rest[who] += dt
		counter_left[who] = maxf(counter_left[who] - dt, 0.0)
		for side in 4:
			var arm := who * 4 + side
			var leg := side >= 2
			var forward := f.limb_thrust(side) > 0.25
			if not forward and (f.arms.extension[side] < 0.62 if not leg else f.legs.effort[side - 2] < 0.2 or f.legs.extension[side - 2] < 0.4):
				_cocked[arm] = true
			if forward and not _was_thrust[arm] and _cocked[arm]:
				_cocked[arm] = false
				_loaded[arm] = true
				_flight[arm] = 0.0
				_weight[arm] = f.limb_load(side)
				_dip[arm] = 0.0 if leg else f.arms.dip(side)
				var rhythm := smoothstep(0.12, 0.50, _threat[who])
				_fresh[arm] = lerpf(0.55, 1.0, maxf(rhythm, _weight[arm])) * lerpf(0.55, 1.0, f.arms.vigor)
				_threat[who] = 0.0
				_rest[who] = 0.0
				stamina[who] = maxf(stamina[who] - (KICK_COST if leg else PUNCH_COST) * effort[who], 0.0)
				thrown[who] += 1
				strike_thrown.emit(who)
			_was_thrust[arm] = forward
			if _loaded[arm]:
				_flight[arm] += dt
				if _flight[arm] > (0.60 if leg else 0.32) and not forward:
					_loaded[arm] = false
					stamina[who] = maxf(stamina[who] - WHIFF_COST, 0.0)
			else:
				_flight[arm] = 0.0
		var dodging := f.intent.dodge != Vector2.ZERO
		if dodging and not _was_dodging[who]:
			_rest[who] = 0.0
			stamina[who] = maxf(stamina[who] - DODGE_COST * agility[who], 0.0)
			dodge_started.emit(who)
			# A punch that already went by does not count.
			var late := _threat[1 - who] > 0.10 and _threat[1 - who] < 0.45
			_dodge_test[who] = -1.0 if late else DODGE_WINDOW + STRIKE_FLIGHT
		_was_dodging[who] = dodging
		if _rest[who] > 0.30:
			var slow := 0.55 if f.intent.guard else 1.0
			stamina[who] = minf(stamina[who] + REGEN * f.profile.wind * breath[who] * slow * dt, 1.0)
		f.arms.vigor = smoothstep(0.0, 0.45, stamina[who])
		if _combo_left[who] > 0.0:
			_combo_left[who] -= dt
			if _combo_left[who] <= 0.0:
				combo[who] = 0
				combo_changed.emit(who, 0)
	for who in 2:
		if _dodge_test[who] >= 0.0:
			_dodge_test[who] -= dt
			# The strike has had time to land and did not: reward it at once.
			var passed := _threat[1 - who] > STRIKE_FLIGHT and _threat[1 - who] < 0.30
			if passed and _gap() < 1.6:
				_dodge_test[who] = -1.0
				perfects[who] += 1
				counter_left[who] = counter_time
				stamina[who] = minf(stamina[who] + 0.22, 1.0)
				perfect_dodge.emit(who)


## Nobody is beaten twice against the same wall: whoever gets up there pushes the other away.
func _make_room(who: int) -> void:
	var man := fighter(who)
	var foe := fighter(1 - who)
	if not active or foe.state >= Fighter.State.FALLING or man.wall.room() > 1.25 or _gap() > 1.45:
		return
	foe.wall.send(man.facing_basis().x.x, 4.6 * clampf(sqrt(man.profile.total_mass / foe.profile.total_mass), 0.75, 1.25))
	shoved.emit(who)


func _hands(who: int) -> Array:
	var v := fighter(who).visual
	return HAND_EFFECT[Build.HANDS[v.build.hands]] if v else HAND_EFFECT[&"mma"]


func _gap() -> float:
	return absf(match_node.player.rig.com.x - match_node.opponent.rig.com.x)


## The name a part of the body goes by in Temper.
static func _part(target: int, dip: float) -> String:
	if target in [Seg.HEAD, Seg.NECK]:
		return "chin" if dip > 0.4 else "head"
	return "legs" if target >= Seg.THIGH_L else "body"


## The wall hits as hard as he was thrown into it. It never finishes a man by itself.
func _on_crash(who: int, speed: float, side: float, soft: bool) -> void:
	var amount := 0.0
	if active and not soft:
		amount = minf(clampf((speed - 0.9) * 3.4, 0.0, 9.0) * toll * bruise[who], health[who] - 1.0)
		health[who] -= amount
		round_damage[1 - who] += amount
		dealt[1 - who] += amount
		stamina[who] = maxf(stamina[who] - 0.04 * speed, 0.0)
		fighter(who).receive_shock(Seg.HEAD, 3.2 * speed)
	slammed.emit(who, amount, speed, side, soft)


## Good blows move people. How much depends on who throws and who takes: a man half as heavy
## again does not budge for less than a perfect one, fully loaded, clean and with fresh lungs.
## effort 0..1: how well it was thrown.
func _send(hit: HitEvent, speed: float, effort: float) -> void:
	var ratio := hit.defender.profile.total_mass / hit.attacker.profile.total_mass
	var heavy := smoothstep(1.10, 1.55, ratio)
	if effort < 0.82 * heavy:
		return
	speed *= clampf(1.0 / sqrt(ratio), 0.6, 1.25) * clampf(hit.attacker.profile.power, 0.95, 1.3) * lerpf(1.0, 0.55, heavy)
	if speed > 1.8 and hit.defender.wall.room() < 1.8:
		speed *= lerpf(1.95, 1.2, heavy) # With a wall that close, a good blow is meant to get him there.
	hit.defender.wall.send(hit.attacker.facing_basis().x.x, speed * rooted[0 if hit.defender == fighter(0) else 1])


func _on_hit(hit: HitEvent) -> void:
	if not active:
		return
	var attacker := 0 if hit.attacker == match_node.player else 1
	var victim := 1 - attacker
	if hit.defender.state >= Fighter.State.FALLING:
		return
	if blades and blades.judge(hit, attacker, victim):
		return
	if hit.approach_speed < MIN_STRIKE_SPEED:
		return
	if hit.blocked:
		stamina[victim] = maxf(stamina[victim] - hit.impulse * 0.006, 0.0)
		if RagdollRig.limb_of(hit.striker) >= 2 and _loaded[attacker * 4 + RagdollRig.limb_of(hit.striker)] and hit.impulse > 12.0:
			# A guard stops a kick, but it is felt through the arms.
			_loaded[attacker * 4 + RagdollRig.limb_of(hit.striker)] = false
			health[victim] = maxf(health[victim] - minf(hit.impulse * 0.05, 2.5) * hit.attacker.profile.limbs[RagdollRig.limb_of(hit.striker)], 1.0)
		if _loaded[attacker * 4 + RagdollRig.limb_of(hit.striker)] and _weight[attacker * 4 + RagdollRig.limb_of(hit.striker)] > 0.5:
			_send(hit, 1.6, 0.4)              # The guard holds, the feet do not.
		damaged.emit(victim, 0.0, hit, false)
		return
	# One punch, one hit: a fist that stays against the face or brushes neck and chest on
	# its way out does not count again.
	var limb := RagdollRig.limb_of(hit.striker)
	var arm := attacker * 4 + limb
	var kick := limb >= 2
	if not _loaded[arm]:
		return
	var zone := 0.35
	if hit.target == Seg.CHEST and hit.point.y < hit.defender.rig.pos[Seg.CHEST].y - 0.03:
		hit.target = Seg.ABDOMEN         # Short ribs and solar plexus are belly too.
	match hit.target:
		Seg.HEAD, Seg.NECK: zone = 1.0
		Seg.ABDOMEN: zone = 0.80
		Seg.CHEST: zone = 0.60
		Seg.PELVIS: zone = 0.50
		Seg.THIGH_L, Seg.THIGH_R, Seg.SHIN_L, Seg.SHIN_R: zone = 0.42
	var counter := counter_left[attacker] > 0.0
	var amount: float = hit.impulse * 0.135 * lerpf(0.80, 2.50, _weight[arm]) * _fresh[arm] * zone * (0.78 if kick else _hands(attacker)[0]) * hit.attacker.profile.power / hit.defender.profile.toughness
	amount *= hit.attacker.profile.limbs[limb]
	if hit.target in [Seg.HEAD, Seg.NECK]:
		amount *= 1.0 + 1.6 * _dip[arm]    # Under the chin.
	amount *= softness[victim].get(_part(hit.target, _dip[arm]), 1.0)
	amount *= toll * damage_scale[attacker] * (1.6 if counter else 1.0) * (1.0 + rhythm[attacker] * mini(combo[attacker], 5)) * guarded[victim]
	amount *= craft[attacker][Temper.habit(limb, _dip[arm], _weight[arm], hit.target in [Seg.CHEST, Seg.ABDOMEN, Seg.PELVIS])]
	var stone := hit.attacker.gear != null and not hit.attacker.gear.bladed() and hit.striker == Seg.HAND_R
	if stone:
		amount *= 1.35
	if hit.defender.arms.is_guarding(0) and hit.defender.arms.is_guarding(1):
		# A high guard covers the head. The belly is the way around it.
		amount *= 0.40 if hit.target in [Seg.HEAD, Seg.NECK] else 0.90
	# The same punch again and again is seen coming: variety is worth more than speed.
	if kick and hit.target in [Seg.CHEST, Seg.ABDOMEN, Seg.PELVIS]:
		# The whole hip is behind it: a push kick moves people more than it hurts them.
		for seg: int in [Seg.PELVIS, Seg.ABDOMEN, Seg.CHEST]:
			hit.defender.rig.bodies[seg].apply_central_impulse(Vector3(hit.normal.x, 0, 0) * minf(hit.impulse, 45.0) * 0.55)
	if kick and hit.target in [Seg.THIGH_L, Seg.THIGH_R, Seg.SHIN_L, Seg.SHIN_R]:
		hit.defender.receive_shock(hit.target, hit.impulse * 0.5)      # The leg goes dead for a while.
	var kind := arm * 6 + (3 if hit.target in [Seg.HEAD, Seg.NECK] else 0) + (2 if _dip[arm] > 0.4 else (1 if _weight[arm] > 0.4 else 0))
	var repeats := _repeats[attacker] + 1 if kind == _habit[attacker] else 0
	amount *= maxf(1.0 - 0.16 * repeats, 0.52)
	if amount < 0.25 * toll:
		return
	_habit[attacker] = kind
	_repeats[attacker] = repeats
	if amount > 1.3 * toll:   # A graze does not spoil a dodge.
		_dodge_test[victim] = -1.0
	amount = minf(amount, 24.0 * lerpf(toll, 1.0, 0.15))
	blows[attacker][Temper.habit(limb, _dip[arm], _weight[arm], hit.target in [Seg.CHEST, Seg.ABDOMEN, Seg.PELVIS])] += amount
	hit.weight = _weight[arm]
	_loaded[arm] = false
	if _weight[arm] > 0.2:
		hit.defender.receive_shock(hit.target, hit.impulse * 0.8 * _weight[arm])
	if hit.target in [Seg.CHEST, Seg.ABDOMEN, Seg.PELVIS]:
		# Body shots empty the lungs, the belly most of all.
		stamina[victim] = maxf(stamina[victim] - amount / toll * (0.022 if hit.target == Seg.ABDOMEN else 0.012), 0.0)
	var force := clampf((amount / toll - 4.5) / 8.0, 0.0, 1.0)
	if _weight[arm] > 0.45 and amount / toll > 2.5 * minf(hit.attacker.profile.total_mass / hit.defender.profile.total_mass, 1.0):
		force = maxf(force, 0.42 * _weight[arm] + 0.10)     # All his weight was behind it.
	if force > 0.0 or kick and hit.target in [Seg.CHEST, Seg.ABDOMEN, Seg.PELVIS]:
		var clean := 1.0 if hit.target in [Seg.HEAD, Seg.NECK, Seg.ABDOMEN] else 0.85
		_send(hit, maxf(lerpf(1.7, 4.8, force), 3.4 if kick else 0.0), clean * _fresh[arm] * _weight[arm] + (0.15 if counter else 0.0))
	landed[attacker] += 1
	combo[attacker] += 1
	best_combo[attacker] = maxi(best_combo[attacker], combo[attacker])
	_combo_left[attacker] = COMBO_TIME
	combo[victim] = 0
	combo_changed.emit(attacker, combo[attacker])
	if counter:
		counter_left[attacker] = 0.0
		hit.defender.receive_shock(Seg.HEAD, 6.0)
	_last_blow[victim] = amount * (1.0 if hit.target in [Seg.HEAD, Seg.NECK] else 0.85)
	health[victim] = maxf(health[victim] - amount, 0.0)
	round_damage[attacker] += amount
	dealt[attacker] += amount
	if hit.target < Seg.THIGH_L:
		drew_blood.emit(hit, victim, clampf(amount / (8.0 * toll), 0.0, 1.0), 0.7 if kick else (_hands(attacker)[2] * (1.6 if stone else 1.0)))
	if stone:
		hit.defender.receive_shock(hit.target, 4.0)
		stoned.emit(attacker, hit)
	damaged.emit(victim, amount, hit, counter)
	if health[victim] <= 0.0 and last_word.is_valid() and last_word.call(victim):
		return
	if health[victim] <= 0.0:
		var head := hit.target in [Seg.HEAD, Seg.NECK]
		hit.defender.drop(hit.normal, head and (_weight[arm] > 0.45 or counter) and _dip[arm] < 0.4)
		downs[victim] += 1
		falls[victim] += 1
		round_downs[victim] += 1
		if can_rise(victim) and not mortal:
			active = false
			counted.emit(victim)
		else:
			knocked_out.emit(victim)
