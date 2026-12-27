class_name Story
extends RefCounted
## Survival in the arena. A run is one life: man after man, wounds stay, every victory
## earns a gift. Death ends the run, never what was learned. Saved at every change.

const KEYS: Array[String] = ["best", "wins", "losses", "limbs", "stats", "owned", "worn", "log", "run", "look", "beaten", "pride", "crowned"]
## What can be chosen: chest and feet stay bare.
const LOOKS: Array[String] = ["hair", "hair_color", "beard", "skin", "bottom_color"]
const GROWS: Array[int] = [0, 3, 1, 2]        ## Which quality each new record improves, in turn.
const REST := 22.0                            ## Life that comes back on its own between two men.
const DEEPEST := 999

var best := 0                         ## Most men beaten in one life.
var wins := 0
var losses := 0
var limbs := 0
var stats: Array = [4, 4, 4, 4]
var owned: Array = ["rudis"]          ## Armour won in the first version, kept for when it returns.
var worn := {"arma": "rudis"}
var log: Array = []
var beaten := {}                      ## Kind of man -> how many of them he has put down.
var pride := 0                        ## Honours he wears: 0 all, 1 only what is on the skin, 2 none.
var crowned := 0                      ## Highest rank already celebrated.
var look := {}                        ## How the player wants him: only what he changed.
var run := {}                         ## { depth, health, gifts, seed, owed, next: gifts that only last for the next man }
var persist := true


func _init() -> void:
	begin(0)


func reset() -> void:
	var fresh := Story.new()
	for key in KEYS:
		set(key, fresh.get(key))
	save()


## A new life. Whoever has already beaten five, ten... men may start from there.
func begin(from := 0) -> void:
	from = clampi(from, 0, best / 5 * 5) / 5 * 5
	run = {depth = from, health = 100.0, gifts = [], owed = 0, seed = randi() % 1000000, next = []}
	for i in from * 3 / 5:
		_some_gift(i)


## Something that stays, chosen by chance. Nothing when he already has everything.
func _some_gift(salt: int) -> void:
	for k in 12:
		for id: String in Gladiators.offers(salt + k * 1000, run.seed, 100.0, run.gifts, stats):
			if lasting(id):
				run.gifts.append(id)
				return


static func lasting(id: String) -> bool:
	return not Gladiators.GIFTS[id].has("heal") and not Gladiators.GIFTS[id].has("next")


## What he can choose from now. A second choice is made among different things.
func offers() -> Array:
	return Gladiators.offers(run.depth, int(run.seed) + (7919 if giant_behind() and owed() == 1 else 0), run.health, run.gifts, stats)


## Gifts still to be chosen: one for a man, two for a giant.
func owed() -> int:
	return int(run.get("owed", 0))


func giant_behind() -> bool:
	return run.depth > 0 and Gladiators.is_giant(run.depth - 1)


## Everything he has been given, put to work in the fight that is about to begin. The part
## that changes while they fight is in GameFlow._might.
func arm(rules: FightRules, brain: OpponentBrain, drops: SkyDrops) -> void:
	var n := gift_count
	var next: Array = run.get("next", [])
	rules.counter_time += 0.35 * n.call("occhio")
	rules.rooted[0] = 1.0 - 0.24 * n.call("radici")
	rules.craft[0] = [1.0 + 0.10 * n.call("diretto"), 1.0 + 0.10 * n.call("catapulta"), 1.0 + 0.10 * n.call("montante"), 1.0 + 0.10 * n.call("fegato"), 1.0 + 0.10 * n.call("mulo")]
	rules.rhythm[0] = 0.06 + 0.03 * n.call("serie")
	var chin: float = 1.0 - 0.09 * n.call("mento")
	rules.softness[0] = {"head": chin, "chin": chin, "body": 1.0 - 0.10 * n.call("costato"), "legs": 1.0 - 0.25 * n.call("stinchi")}
	rules.effort[0] = 1.0 - 0.09 * n.call("braccia")
	rules.agility[0] = 1.0 - 0.28 * n.call("passo")
	rules.bruise = [1.0 - 0.30 * n.call("muro"), 1.0 + 0.40 * n.call("muro")]
	rules.breath[0] = 1.55 if "notte" in next else 1.0
	drops.favour = n.call("folla")
	drops.firm = n.call("presa")
	brain.dazed = 7.0 if "sabbia" in next else 0.0
	if "anfora" in next:
		brain.tipsy = maxf(brain.tipsy, 0.8)


## Life his name has already taken from whoever comes in.
func dread() -> float:
	return 5.0 * gift_count("nome")


## He was about to die and did not. It works once.
func not_yet() -> bool:
	if not "ancora" in run.gifts:
		return false
	run.gifts.erase("ancora")
	save()
	return true


func starts() -> Array:
	return range(0, best / 5 * 5 + 1, 5)


func rank() -> Dictionary:
	return Gladiators.RANKS[Gladiators.rank_at(best)]


## Men left before the next name, 0 when there is none.
func to_next_rank() -> int:
	var r := Gladiators.rank_at(best)
	return 0 if r == Gladiators.RANKS.size() - 1 else int(Gladiators.RANKS[r + 1].at) - best


func foe() -> Dictionary:
	var man := Gladiators.foe(run.depth, run.seed)
	if man.get("quirk", &"") == &"mirror":
		man.look = hero().look           # The same face, whatever the player has chosen.
		man.name = "Osurd"
	return man


func gift_count(id: String) -> int:
	return mini(run.gifts.count(id), int(Gladiators.GIFTS[id].get("most", 999)))


## Skin and bone the first day, a statue later: records and gifts both show.
func hero() -> Dictionary:
	var e: Dictionary = Gladiators.HERO.duplicate(true)
	e.stats = stats.duplicate()
	for id: String in run.gifts:
		if Gladiators.GIFTS[id].has("stat"):
			e.stats[Gladiators.GIFTS[id].stat] = mini(e.stats[Gladiators.GIFTS[id].stat] + 1, Gladiators.TOP_STAT)
	e.look.merge(look, true)
	var worn_now := Gladiators.honours(Gladiators.rank_at(best))
	for key: String in worn_now:
		if pride == 0 or pride == 1 and key in ["scars", "tattoo", "ink"]:
			e.look[key] = worn_now[key]
	e.look["muscle"] = clampf(0.42 + best * 0.035 + run.gifts.size() * 0.025, 0.42, 1.0)
	return e


## He is still standing. Returns what the records gave: { stat: -1 or index, rank: name or "" }.
func won(health: float, limb := 0) -> Dictionary:
	var prize := {stat = -1, rank = ""}
	var beaten_man := foe()
	limbs += limb
	wins += 1
	var kind := String(beaten_man.id)
	beaten[kind] = int(beaten.get(kind, 0)) + 1
	run.depth += 1
	run.health = minf(health + REST + 6.0 * gift_count("carne"), 100.0)
	run.next = []
	run.owed = 2 if Gladiators.is_giant(run.depth - 1) else 1      # A gift not chosen yet is not lost.
	if run.depth > best:
		var before: String = rank().name
		prize.stat = GROWS[best % 4]
		stats[prize.stat] = mini(stats[prize.stat] + 1, 10)
		best = run.depth
		if rank().name != before:
			prize.rank = rank().name
	_note("V  %s, %s" % [beaten_man.name, beaten_man.title])
	save()
	return prize


## Dead. Returns how many he had beaten in this life.
func died() -> int:
	var depth: int = run.depth
	losses += 1
	_note("S  %s, %s" % [foe().name, foe().title])
	begin(0)
	save()
	return depth


func take(id: String) -> void:
	if not Gladiators.GIFTS.has(id) or owed() <= 0:
		return
	run.owed = owed() - 1
	if id == "ristoro":
		run.health = minf(run.health + 45.0, 100.0)
	elif id == "medico":
		run.health = maxf(run.health, 90.0)
	elif Gladiators.GIFTS[id].has("next"):
		run.next = (run.get("next", []) as Array).filter(func(v: String) -> bool: return v != id) + [id]
	elif not Gladiators.useful(id, run.gifts, stats):
		pass
	else:
		run.gifts.append(id)
	save()


func _note(line: String) -> void:
	log.push_front(line)
	log.resize(mini(log.size(), 6))


func to_dict() -> Dictionary:
	var d := {}
	for key in KEYS:
		d[key] = get(key)
	return d


## Accepts only what makes sense: codes are typed by people. "step" is what the first
## version called the record.
func from_dict(d: Dictionary) -> void:
	best = clampi(int(d.get("best", d.get("step", 0))), 0, DEEPEST)
	wins = maxi(int(d.get("wins", 0)), 0)
	losses = maxi(int(d.get("losses", 0)), 0)
	limbs = maxi(int(d.get("limbs", 0)), 0)
	stats = [4, 4, 4, 4]
	if d.get("stats") is Array and d.stats.size() == 4:
		stats = d.stats.map(func(v: Variant) -> int: return clampi(int(v), 1, 10))
	owned = ["rudis"]
	if d.get("owned") is Array:
		for id: Variant in d.owned:
			if id is String and Armoury.ITEMS.has(id) and Armoury.ITEMS[id].slot in Armoury.SLOTS and not id in owned:
				owned.append(id)
	worn = {"arma": "rudis"}
	if d.get("worn") is Dictionary:
		for slot: String in Armoury.SLOTS:
			var id: Variant = d.worn.get(slot, "")
			if id is String and id in owned and Armoury.ITEMS[id].slot == slot:
				worn[slot] = id
	log = []
	if d.get("log") is Array:
		log = d.log.filter(func(v: Variant) -> bool: return v is String).slice(0, 6)
	beaten = {}
	if d.get("beaten") is Dictionary:
		for kind: Variant in d.beaten:
			if kind is String and Voices.LINES.has(StringName(kind)):
				beaten[kind] = maxi(int(d.beaten[kind]), 0)
	pride = clampi(int(d.get("pride", 0)), 0, 2)
	# Whoever was already beyond the old last rank has a ceremony waiting for him.
	crowned = clampi(int(d.get("crowned", mini(Gladiators.rank_at(best), 6))), 0, Gladiators.RANKS.size() - 1)
	look = {}
	if d.get("look") is Dictionary:
		var clean := Build.sanitize(d.look)
		for key in LOOKS:
			if clean.has(key):
				look[key] = clean[key]
	begin(0)
	var r: Variant = d.get("run")
	if r is Dictionary:
		run.depth = clampi(int(r.get("depth", 0)), 0, best)
		run.health = clampf(float(r.get("health", 100.0)), 1.0, 100.0)
		run.seed = absi(int(r.get("seed", run.seed))) % 1000000
		var due: Variant = r.get("owed", 0)      # It was yes or no, once.
		run.owed = clampi(int(due), 0, 2) if due is bool or due is int or due is float else 0
		run.gifts = []
		if r.get("gifts") is Array:
			run.gifts = r.gifts.filter(func(v: Variant) -> bool: return v is String and Gladiators.GIFTS.has(v) and lasting(v)).slice(0, run.depth + run.depth / 5)
			# Eight times the same gift was too much: what is over the limit becomes something else.
			var had: Array = run.gifts
			run.gifts = []
			var over := 0
			for id: String in had:
				if Gladiators.useful(id, run.gifts, stats):
					run.gifts.append(id)
				else:
					over += 1
			for i in over:
				_some_gift(i + 500)
		if r.get("next") is Array:
			run.next = r.next.filter(func(v: Variant) -> bool: return v is String and Gladiators.GIFTS.has(v) and Gladiators.GIFTS[v].has("next")).slice(0, 2)


func save() -> void:
	if persist:
		SaveStore.write("story", to_dict())


func load_saved() -> void:
	var d := SaveStore.read("story")
	if not d.is_empty():
		from_dict(d)
