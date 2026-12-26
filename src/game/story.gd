class_name Story
extends RefCounted
## From slave to legend: how far he got, what he owns, what he wears. Saved at every change.

const KEYS: Array[String] = ["step", "wins", "losses", "limbs", "stats", "owned", "worn", "log"]
const GROWS: Array[int] = [0, 3, 1, 2]        ## Which quality each victory improves, in turn.

var step := 0                         ## Chapters completed.
var wins := 0
var losses := 0
var limbs := 0
var stats: Array = [4, 4, 4, 4]
var owned: Array = ["rudis"]
var worn := {"arma": "rudis"}
var log: Array = []
var persist := true


func reset() -> void:
	var fresh := Story.new()
	for key in KEYS:
		set(key, fresh.get(key))
	save()


func rank() -> Dictionary:
	return Gladiators.RANKS[Gladiators.rank_at(step)]


## Wins left before the next name, 0 when there is none.
func to_next_rank() -> int:
	var r := Gladiators.rank_at(step)
	return 0 if r == Gladiators.RANKS.size() - 1 else int(Gladiators.RANKS[r + 1].at) - step


func finished() -> bool:
	return step >= Gladiators.CHAPTERS.size()


## The slave is skin and bone; the champion is not.
func hero() -> Dictionary:
	var e: Dictionary = Gladiators.HERO.duplicate(true)
	e.stats = stats.duplicate()
	e.look["muscle"] = lerpf(0.30, 1.0, minf(step / 11.0, 1.0))
	return e


func kit() -> Dictionary:
	var k := worn.duplicate()
	k.crest = Color("9c211c")
	return k


func has_item(id: String) -> bool:
	return id in owned


func items_for(slot: String) -> Array:
	return owned.filter(func(id: String) -> bool: return Armoury.ITEMS[id].slot == slot)


## An empty id takes the piece off. A weapon is always in hand.
func wear(slot: String, id: String) -> void:
	if id == "":
		if slot != "arma":
			worn.erase(slot)
	elif has_item(id) and Armoury.ITEMS[id].slot == slot:
		worn[slot] = id
	save()


## Returns what was won: { items: [...], stat: -1 or index, rank: name or "" }.
func record(chapter: int, won: bool, limb := 0) -> Dictionary:
	var prize := {items = [], stat = -1, rank = ""}
	var foe := Gladiators.CHAPTERS[chapter]
	limbs += limb
	if won:
		wins += 1
		if chapter == step:
			var before: String = rank().name
			prize.stat = GROWS[step % 4]
			stats[prize.stat] = mini(stats[prize.stat] + 1, 10)
			step += 1
			for id: String in foe.reward:
				if not has_item(id):
					owned.append(id)
					prize.items.append(id)
			if rank().name != before:
				prize.rank = rank().name
	else:
		losses += 1
	log.push_front("%s  %s" % ["V" if won else "S", foe.name])
	log.resize(mini(log.size(), 6))
	save()
	return prize


func to_dict() -> Dictionary:
	var d := {}
	for key in KEYS:
		d[key] = get(key)
	return d


## Accepts only what makes sense: codes are typed by people.
func from_dict(d: Dictionary) -> void:
	step = clampi(int(d.get("step", 0)), 0, Gladiators.CHAPTERS.size())
	wins = maxi(int(d.get("wins", 0)), 0)
	losses = maxi(int(d.get("losses", 0)), 0)
	limbs = maxi(int(d.get("limbs", 0)), 0)
	stats = [4, 4, 4, 4]
	if d.get("stats") is Array and d.stats.size() == 4:
		stats = d.stats.map(func(v: Variant) -> int: return clampi(int(v), 1, 10))
	owned = ["rudis"]
	if d.get("owned") is Array:
		for id: Variant in d.owned:
			if id is String and Armoury.ITEMS.has(id) and not id in owned:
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


func save() -> void:
	if persist:
		SaveStore.write("story", to_dict())


func load_saved() -> void:
	var d := SaveStore.read("story")
	if not d.is_empty():
		from_dict(d)
