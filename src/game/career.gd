class_name Career
extends RefCounted
## Career progress: one fighter climbs ten ranks to the belt, class after class.
## Ranks: 10..1 contenders, 0 = champion.

const OLD_PATH := "user://career.cfg"
const SLOTS := 4
const TRAININGS: Array[Dictionary] = [
	{id = &"bag", name = "Sacco pesante", text = "Potenza", stat = 0, body = "Spalle e braccia", how = "Colpisci dove si accende, più forte che puoi."},
	{id = &"mitts", name = "Riflessi", text = "Velocità", stat = 1, body = "Asciuga", how = "Il maestro tira piano ma non avvisa: schiva ogni colpo."},
	{id = &"rope", name = "Corda", text = "Fiato", stat = 2, body = "Brucia grasso, tira fuori gli addominali", how = "Tocca quando la corda arriva ai piedi. Accelera sempre."},
	{id = &"squat", name = "Bilanciere", text = "Resistenza", stat = 3, body = "Petto, gambe e schiena", how = "Tieni premuto per scendere, lascia nel verde per risalire."}]
const TOP_STAT := 12
const GRADES: Array[String] = ["Svogliato", "Buono", "Ottimo", "Perfetto"]
const GAIN: Array[int] = [40, 70, 100, 150]      ## A hundred is one step of the quality.
## Asked by the trainer before each fight. Done and won: one more training session.
const TASKS: Array[Dictionary] = [
	{id = "dodges", text = "Fai 3 schivate perfette"},
	{id = "body", text = "Fai un terzo del danno al corpo"},
	{id = "upright", text = "Non finire mai al tappeto"},
	{id = "upper", text = "Usa il montante: un quarto del danno"},
	{id = "aim", text = "Metti a segno metà dei colpi"},
	{id = "kicks", text = "Fai un quinto del danno con i calci"},
	{id = "short", text = "Vinci entro il secondo round"},
	{id = "series", text = "Fai una serie di 5 colpi"}]
const PHYSIQUES: Array[String] = ["Ragazzo di strada", "In forma", "Atleta", "Scolpito", "Statua greca"]
const KEYS: Array[String] = ["active", "base", "weight", "rank", "stats", "outfit", "wins", "losses", "kos", "points", "belts", "log", "met", "memo", "xp", "best", "done", "defences"]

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
var memo := {}                      ## Opponent -> kind of blow (Temper.habit) that beat him.
var xp: Array = [0, 0, 0, 0]        ## Hundredths of the next step, per quality.
var best: Array = [0, 0, 0, 0]      ## Best score of each training.
var done: Array = [0, 0, 0, 0]      ## Sessions done: they get harder.
var defences := 0                   ## Challengers sent home since the belt.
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
	_shape()
	wins = 0
	losses = 0
	kos = 0
	points = 2
	belts = []
	log = []
	met = {}
	memo = {}
	xp = [0, 0, 0, 0]
	best = [0, 0, 0, 0]
	done = [0, 0, 0, 0]
	defences = 0
	save()


## The body is the sum of the work done: strength and weights build it, running and
## speed uncover it.
func _shape() -> void:
	var g := func(i: int) -> float: return clampf((stats[i] - 2.0) / 9.0, 0.0, 1.0)
	outfit["muscle"] = lerpf(0.14, 1.0, clampf(0.45 * g.call(0) + 0.55 * g.call(3), 0.0, 1.0))
	outfit["fat"] = lerpf(0.40 + 0.06 * weight, 0.0, pow(clampf(0.70 * g.call(2) + 0.30 * g.call(1), 0.0, 1.0), 0.75))
	outfit["tone"] = clampf(0.55 * g.call(2) + 0.30 * g.call(3) + 0.15 * g.call(0), 0.0, 1.0)


## 0..1 from the street to the museum.
func physique() -> float:
	return clampf(0.40 * outfit.get("muscle", 0.0) + 0.45 * outfit.get("tone", 0.0) + 0.15 * (1.0 - 2.2 * outfit.get("fat", 0.4)), 0.0, 1.0)


func physique_name() -> String:
	return PHYSIQUES[clampi(int(physique() * 5.6), 0, 4)]


func body_fat() -> int:
	return roundi(lerpf(7.0, 27.0, clampf(outfit.get("fat", 0.4) / 0.46, 0.0, 1.0)))


func entry() -> Dictionary:
	var e: Dictionary = Roster.FIGHTERS[base].duplicate()
	e.weight = weight
	e.kg = clampi(e.kg, Roster.CLASS_KG[weight] - 6, Roster.CLASS_KG[weight])
	return e


func build() -> Build:
	return Build.from_dict(outfit)


## Named fighters of the class hold the top of the ladder; the rest are generated.
## A champion has a queue of challengers (at -1), each one hungrier.
func opponent(at: int) -> Dictionary:
	var e := _man(at).duplicate()
	# Who has lost to you has been training ever since.
	var again: int = history(e.name)[0]
	e.stats = e.stats.map(func(v: int) -> int: return mini(v + mini(again, 3), TOP_STAT))
	return e


func _man(at: int) -> Dictionary:
	if at < 0:
		return Roster.contender(weight, -3 - defences)
	var stars: Array[int] = []
	for i in Roster.of_class(weight):
		if i != base:
			stars.append(i)
	if at < stars.size():
		return Roster.FIGHTERS[stars[at]]
	return Roster.contender(weight, at)


## Up to three places above can be challenged.
func can_challenge(at: int) -> bool:
	if at < 0:
		return rank == 0
	return at < rank and at >= rank - 3 or at == 0 and rank == 1


func level_of(at: int) -> int:
	if at < 0:
		return 17 + weight * 4 + defences
	return 3 + weight * 4 + int((10 - at) * 1.35) + 2 * mini(history(_man(at).name)[0], 3)


## What the trainer asks for this fight. Changes from man to man and time to time.
func task(at: int) -> Dictionary:
	var foe: String = _man(at).name
	return TASKS[(absi(hash(foe)) + history(foe)[0] + history(foe)[1]) % TASKS.size()]


static func task_done(id: String, rules: FightRules, rounds: int) -> bool:
	var all := maxf(rules.dealt[0], 0.01)
	match id:
		"dodges": return rules.perfects[0] >= 3
		"body": return rules.blows[0][3] / all >= 0.33
		"upright": return rules.falls[0] == 0
		"upper": return rules.blows[0][2] / all >= 0.25
		"aim": return rules.landed[0] >= rules.thrown[0] * 0.5
		"kicks": return rules.blows[0][4] / all >= 0.20
		"short": return rounds <= 2
		"series": return rules.best_combo[0] >= 5
	return false


## grade 0..3, how well the session went. Returns whether it counted.
func train(which: int, grade := 2) -> bool:
	if points <= 0 or stats[which] >= TOP_STAT:
		return false
	points -= 1
	done[which] += 1
	xp[which] += GAIN[clampi(grade, 0, 3)]
	while xp[which] >= 100 and stats[which] < TOP_STAT:
		xp[which] -= 100
		stats[which] += 1
	if stats[which] >= TOP_STAT:
		xp[which] = 0
	_shape()
	save()
	return true


## with: kind of blow that did most of the damage (Temper.habit), bonus: task done.
func record_fight(at: int, won: bool, ko: bool, with := -1, bonus := false) -> void:
	var foe: String = _man(at).name
	var past := history(foe).duplicate()
	past[0 if won else 1] += 1
	met[foe] = past
	if won:
		wins += 1
		kos += 1 if ko else 0
		points += (2 if at < rank - 1 or at <= 0 else 1) + int(bonus)
		if with >= 0:
			memo[foe] = with
		if at < 0:
			defences += 1
		else:
			rank = mini(rank, at)
		if at == 0 and not weight in belts:
			belts.append(weight)
	else:
		losses += 1
		points += 1
		rank = mini(rank + 1, 11)
		defences = 0
	log.push_front("%s  %s%s" % ["V" if won else "S", foe, "  (KO)" if ko else ""])
	log.resize(mini(log.size(), 5))
	save()


## The blow this man will be waiting for, or -1.
func grudge(who: String) -> int:
	return int(memo.get(who, -1)) if history(who)[0] > 0 else -1


func can_move_up() -> bool:
	return rank == 0 and weight < 2


func move_up() -> void:
	weight += 1
	rank = 11
	points += 3
	defences = 0
	_shape()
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
	for key: String in ["wins", "losses", "kos", "points", "defences"]:
		set(key, maxi(int(d.get(key, 0)), 0))
	for key: String in ["xp", "best", "done"]:
		var row: Array = [0, 0, 0, 0]
		if d.get(key) is Array and d[key].size() == 4:
			row = d[key].map(func(v: Variant) -> int: return clampi(int(v), 0, 99 if key == "xp" else 999999))
		set(key, row)
	if active:
		outfit["dressed"] = Roster.build(base).dressed
		_shape()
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
	memo = {}
	if d.get("memo") is Dictionary:
		for who: Variant in d.memo:
			memo[str(who)] = clampi(int(d.memo[who]), 0, Temper.HABITS.size() - 1)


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
