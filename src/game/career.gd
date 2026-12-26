class_name Career
extends RefCounted
## Career progress: one fighter climbs ten ranks to the belt, class after class.
## Ranks: 10..1 contenders, 0 = champion.

const OLD_PATH := "user://career.cfg"
const SLOTS := 4
const TRAININGS: Array[Dictionary] = [
	{name = "Sacco pesante", text = "Potenza", stat = 0},
	{name = "Corda e riflessi", text = "Velocità", stat = 1},
	{name = "Corsa all'alba", text = "Fiato", stat = 2},
	{name = "Pesi", text = "Resistenza e muscoli", stat = 3}]
const KEYS: Array[String] = ["active", "base", "weight", "rank", "stats", "outfit", "wins", "losses", "kos", "points", "belts", "log", "met"]

var active := false
var base := 0                       ## Roster index the career started from.
var weight := 0
var rank := 11                      ## 11 = unranked, 0 = champion.
var stats: Array = [3, 3, 3, 3]
var outfit := {}
var wins := 0
var losses := 0
var kos := 0
var points := 0                     ## Training sessions available.
var belts: Array = []
var log: Array = []                 ## Last results, newest first.
var met := {}                       ## Opponent -> [won, lost] against him.
var slot := 0
var persist := true


func start(index: int, look: Build) -> void:
	active = true
	base = index
	weight = Roster.FIGHTERS[index].weight
	rank = 11
	# Everybody begins raw, keeping a hint of their natural talent.
	stats = []
	for s: int in Roster.FIGHTERS[index].stats:
		stats.append(clampi(roundi(s * 0.45), 1, 5))
	outfit = look.to_dict()
	outfit["muscle"] = minf(outfit["muscle"], 0.34)
	wins = 0
	losses = 0
	kos = 0
	points = 2
	belts = []
	log = []
	met = {}
	save()


func entry() -> Dictionary:
	var e: Dictionary = Roster.FIGHTERS[base].duplicate()
	e.weight = weight
	e.kg = clampi(e.kg, Roster.CLASS_KG[weight] - 6, Roster.CLASS_KG[weight])
	return e


func build() -> Build:
	return Build.from_dict(outfit)


## Named fighters of the class hold the top of the ladder; the rest are generated.
func opponent(at: int) -> Dictionary:
	var stars: Array[int] = []
	for i in Roster.of_class(weight):
		if i != base:
			stars.append(i)
	if at < stars.size():
		return Roster.FIGHTERS[stars[at]]
	return Roster.contender(weight, at)


## Up to three places above can be challenged.
func can_challenge(at: int) -> bool:
	return at < rank and at >= rank - 3 or at == 0 and rank == 1


func level_of(at: int) -> int:
	return weight * 4 + int((10 - at) * 1.25)


func train(which: int) -> bool:
	if points <= 0 or stats[which] >= 12:
		return false
	points -= 1
	stats[which] += 1
	# The body tells the story: every session shows a little, weights show most.
	outfit["muscle"] = minf(outfit["muscle"] + (0.075 if which == 3 else 0.028), 1.0)
	outfit["fat"] = maxf(outfit["fat"] - (0.05 if which == 2 else 0.015), 0.0)
	save()
	return true


func record_fight(at: int, won: bool, ko: bool) -> void:
	var foe: String = opponent(at).name
	var past := history(foe).duplicate()
	past[0 if won else 1] += 1
	met[foe] = past
	if won:
		wins += 1
		kos += 1 if ko else 0
		points += 2 if at < rank - 1 or at == 0 else 1
		rank = mini(rank, at)
		if at == 0 and not weight in belts:
			belts.append(weight)
	else:
		losses += 1
		points += 1
		rank = mini(rank + 1, 11)
	log.push_front("%s  %s%s" % ["V" if won else "S", foe, "  (KO)" if ko else ""])
	log.resize(mini(log.size(), 5))
	save()


func can_move_up() -> bool:
	return rank == 0 and weight < 2


func move_up() -> void:
	weight += 1
	rank = 11
	points += 3
	outfit["muscle"] = minf(outfit["muscle"] + 0.1, 1.0)
	save()


func to_dict() -> Dictionary:
	var d := {}
	for key in KEYS:
		d[key] = get(key)
	return d


## Accepts only what makes sense: an old or hand-typed save must never break the game.
func from_dict(d: Dictionary) -> void:
	active = bool(d.get("active", false))
	base = clampi(int(d.get("base", 0)), 0, Roster.FIGHTERS.size() - 1)
	weight = clampi(int(d.get("weight", 0)), 0, 2)
	rank = clampi(int(d.get("rank", 11)), 0, 11)
	stats = [3, 3, 3, 3]
	if d.get("stats") is Array and d.stats.size() == 4:
		stats = d.stats.map(func(v: Variant) -> int: return clampi(int(v), 1, 12))
	outfit = Build.sanitize(d.outfit) if d.get("outfit") is Dictionary else {}
	if active and outfit.is_empty():
		outfit = Roster.build(base).to_dict()
	for key: String in ["wins", "losses", "kos", "points"]:
		set(key, maxi(int(d.get(key, 0)), 0))
	belts = []
	if d.get("belts") is Array:
		for w: Variant in d.belts:
			if int(w) in [0, 1, 2] and not int(w) in belts:
				belts.append(int(w))
	log = d.log.filter(func(v: Variant) -> bool: return v is String).slice(0, 5) if d.get("log") is Array else []
	met = {}
	if d.get("met") is Dictionary:
		for who: Variant in d.met:
			if d.met[who] is Array and d.met[who].size() == 2:
				met[str(who)] = [int(d.met[who][0]), int(d.met[who][1])]


## Won and lost against this man.
func history(who: String) -> Array:
	return met.get(who, [0, 0])


func place_name() -> String:
	var of := Roster.CLASSES[weight].to_lower()
	return "Campione dei %s" % of if rank == 0 else ("N. %d dei %s" % [rank, of] if rank < 11 else "Fuori classifica, %s" % of)


func erase() -> void:
	from_dict({})
	save()


func save() -> void:
	if persist:
		SaveStore.write("career_%d" % slot, to_dict())


func load_saved() -> void:
	var d := SaveStore.read("career_%d" % slot)
	if d.is_empty() and slot == 0:
		# The single career of the versions before the four slots.
		var cfg := ConfigFile.new()
		if cfg.load(OLD_PATH) == OK:
			for key in KEYS:
				if cfg.has_section_key("career", key):
					d[key] = cfg.get_value("career", key)
	if not d.is_empty():
		from_dict(d)
