class_name Career
extends RefCounted
## One fighter's life: where he comes from (see Saga), who stands beside him (People), where he
## fights and for how much (Circuits). The street, the places without a licence, then the
## leagues, with contracts that end and new ones to choose. It never runs out.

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
const TRAITS: Array[String] = ["ko", "pulito", "calci", "corpo", "cuore"]
const KEYS: Array[String] = ["active", "base", "weight", "stats", "outfit", "wins", "losses", "kos", "points", "log", "met", "memo", "xp", "best", "done",
	"origin", "act", "step", "league", "left", "deal", "table", "titles", "defences", "money", "earned", "fame", "coach", "coaches", "manager", "managers", "bond", "style", "edge",
	"won_run", "lost_run", "luck", "season", "next", "queue", "seen", "recent", "rival_met", "rival_score", "rival_grew", "bought", "offers", "legend"]

var active := false
var base := 0                       ## Roster index the career started from.
var weight := 1                     ## 0 light, 1 middle, 2 heavy. His to change whenever he likes.
var stats: Array = [3, 3, 3, 3]
var outfit := {}
var wins := 0
var losses := 0
var kos := 0
var points := 0                     ## Training sessions available.
var log: Array = []                 ## Last results, newest first.
var met := {}                       ## Opponent -> [won, lost] against him.
var memo := {}                      ## Opponent -> kind of blow (Temper.habit) that beat him.
var xp: Array = [0, 0, 0, 0]        ## Hundredths of the next step, per quality.
var best: Array = [0, 0, 0, 0]      ## Best score of each training.
var done: Array = [0, 0, 0, 0]      ## Sessions done: they get harder.

var origin := "marciapiede"
var act := 0                        ## Stage of the road (Saga.ORIGINS[origin].route).
var step := 0                       ## Fights won at this stage.
var league := ""                    ## The one he is under contract with, or was last.
var left := 0                       ## Fights left on the contract.
var deal := {}                      ## The contract: { league, purse, fights, clause }.
var table := {}                     ## League -> his rank in each weight. 11 = outside, 0 = champion.
var titles: Array = []              ## "league|weight", in the order they were won.
var defences := 0
var money := 0
var earned := 0                     ## Everything that ever came in.
var fame := 0
var coach := "don"
var coaches: Array = []             ## Whoever has already said yes.
var manager := ""
var managers: Array = []
var bond := 0                       ## Fights with this trainer: he gives a little more each time.
var style := {}                     ## What people know him for (TRAITS).
var edge := 0.0                     ## How much stronger than expected he has shown to be. The others notice.
var won_run := 0
var lost_run := 0
var luck := 0
var season := 0
var next := {}                      ## What the last days have done to him, for one fight.
var queue: Array = []               ## Scenes waiting to be seen.
var seen: Array = []
var recent: Array = []
var rival_met := 0
var rival_score: Array = [0, 0]
var rival_grew := 0
var bought := false                 ## One paid session between two fights.
var offers: Array = []
var legend := false                 ## The last chapter has been written. The fights go on.
var moved := false                  ## Just brought here from a version without a story.
var slot := 0
var persist := true

## Rank in the league and the weight he is in now.
var rank: int:
	get: return int(table.get(league, [11, 11, 11])[weight]) if league != "" else 11
	set(v):
		if league == "":
			return
		if not table.has(league):
			table[league] = [11, 11, 11]
		table[league][weight] = clampi(v, 0, 11)


## taken: stories already being lived in the other slots. form: what he has shown elsewhere, 0..1.
func start(index: int, look: Build, heavy := -1, taken: Array = [], form := 0.0) -> void:
	var fresh := Career.new()
	for key in KEYS:
		set(key, fresh.get(key))
	active = true
	base = index
	weight = heavy if heavy >= 0 else Roster.FIGHTERS[index].weight
	# Everybody begins raw, keeping a hint of their natural talent.
	stats = []
	for s: int in Roster.FIGHTERS[index].stats:
		stats.append(clampi(roundi(s * 0.45), 1, 5))
	outfit = look.to_dict()
	luck = randi() % 100000
	points = 2
	edge = clampf(form, 0.0, 1.0)
	_begin_story(Saga.origin_for(Roster.FIGHTERS[index].name, taken, luck))
	_shape()
	save()


func _begin_story(id: String) -> void:
	origin = id
	act = 0
	step = 0
	coach = tale().coach
	coaches = [coach]
	for i in tale().intro.size():
		queue.append("intro:%d" % i)


func tale() -> Dictionary:
	return Saga.ORIGINS[origin]


## The body is the sum of the work done, on the frame of the class he has chosen.
func _shape() -> void:
	Physique.shape(outfit, weight, stats)


## Always his choice. Each class keeps its own ladder.
func set_weight(to: int) -> void:
	weight = clampi(to, 0, 2)
	_shape()
	offers = []
	save()


func physique() -> float:
	return Physique.progress(outfit, weight)


func physique_name() -> String:
	return Physique.rate(outfit, weight)


func body_fat() -> int:
	return Physique.body_fat(outfit)


func entry() -> Dictionary:
	var e: Dictionary = Roster.FIGHTERS[base].duplicate()
	e.weight = weight
	e.kg = Physique.kilos(weight, stats)
	return e


func profile() -> BodyProfile:
	var p := Roster.profile(entry(), stats)
	Physique.gift(p, weight)
	return p


func build() -> Build:
	return Build.from_dict(outfit)


func fights() -> int:
	return wins + losses


# --- Where he is ------------------------------------------------------------------------------

## Id of the place where he fights now (see Circuits), or "" between two contracts.
func here() -> String:
	var stage: String = tale().route[mini(act, tale().route.size() - 1)]
	return league if stage == "leghe" else stage


func licensed() -> bool:
	return tale().route[mini(act, tale().route.size() - 1)] == "leghe"


func place_name() -> String:
	if not licensed():
		return Circuits.PLACES[here()].name
	if league == "":
		return "In cerca di contratto"
	var short: String = Circuits.PLACES[league].short
	return "Campione %s" % short if rank == 0 else ("N. %d %s" % [rank, short] if rank < 11 else "Esordiente %s" % short)


func has_title(which: String, heavy: int) -> bool:
	return "%s|%d" % [which, heavy] in titles


## Who may be met tonight. Each: { foe, level, purse, fame, kind, at, place, rounds, time }.
## kind: normal, hard, rival, boss, title, defence, final.
func bouts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if licensed():
		_league_bouts(out)
	else:
		_dark_bouts(out)
	return out


func _dark_bouts(out: Array[Dictionary]) -> void:
	var place: Dictionary = Circuits.PLACES[here()]
	var level: float = place.level + step * 1.3 + act * 2.0
	var purse: float = place.purse * (1.0 + 0.25 * step) * (1.0 + 0.5 * act)
	if step >= int(place.fights) - 1:
		var boss: Dictionary = Rivals.of(here()).filter(func(p: Dictionary) -> bool: return p.get("boss", false))[0]
		out.append(_bout(boss, level + 2.5, purse * 2.5, 8, "boss"))
		return
	if step == 2 and rival_met == act:
		out.append(_rival(level + 1.5, purse * 1.6))
		return
	var pool := Rivals.of(here()).filter(func(p: Dictionary) -> bool: return not p.get("boss", false))
	_shuffle(pool, hash("%d %s" % [luck, here()]))
	var fresh := pool.filter(func(p: Dictionary) -> bool: return history(p.name)[0] == 0)
	if fresh.size() >= 2:
		pool = fresh
	var two := [pool[0], pool[1]]
	two.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _worth(a) < _worth(b))
	out.append(_bout(two[0], level, purse, 3, "normal"))
	out.append(_bout(two[1], level + 2.0, purse * 1.6, 5, "hard"))


func _league_bouts(out: Array[Dictionary]) -> void:
	if ready_for_last():
		out.append(_rival(27.0, 60000.0, "final"))
	if left <= 0 or league == "":
		return
	var pay := float(deal.get("purse", 3000))
	if rival_met == 1 and tale().route.size() == 2 and fights() >= 9:
		out.append(_rival(_level(3), pay * 2.2))
	if rank == 0:
		var man := Rivals.ranked(league, weight, 1 + defences % 4, season + 1 + defences / 4 + int(luck % 50))
		out.append(_bout(man, _level(0) + 1.0 + 0.5 * defences, pay * 2.8, 6, "defence", -1))
	elif rank == 1 or deal.get("clause", "") == "titolo" and left == 1:
		out.append(_bout(champion(), _level(0) + 2.0, pay * 3.0, 15, "title", 0))
	else:
		out.append(_bout(ranked(rank - 1), _level(rank - 1), pay * _climb(rank - 1), 3, "normal", rank - 1))
		if rank > 3:
			out.append(_bout(ranked(rank - 3), _level(rank - 3) + 1.0, pay * _climb(rank - 3) * 1.25, 5, "hard", rank - 3))


func _climb(at: int) -> float:
	return 1.0 + (10 - at) * 0.12


func _level(at: int) -> float:
	return Circuits.PLACES[league].level + (10 - at) * 0.95 + season * 1.5


func champion() -> Dictionary:
	return ranked(0)


## Number `at` of the league he is in. The bigger ones come if the contract says so.
func ranked(at: int) -> Dictionary:
	var up := 1 if deal.get("clause", "") == "giganti" and at > 0 else 0
	return Rivals.ranked(league, mini(weight + up, 2), at, season)


func _bout(foe: Dictionary, level: float, purse: float, fame_won: int, kind: String, at := 99) -> Dictionary:
	var where := here() if kind != "final" else "acl"
	var place: Dictionary = Circuits.PLACES[where]
	var man := foe.duplicate(true)
	# Who has lost to you has been training ever since.
	var again: int = history(man.name)[0]
	man.stats = man.stats.map(func(v: int) -> int: return mini(v + mini(again, 3), TOP_STAT))
	level += 2.0 * mini(again, 3) + float(foe.get("extra", 0)) * 0.5
	if act == 0 and not licensed():        # The first ones are as green as he is, unless he is not.
		var green := lerpf(0.70, 1.0, clampf(edge / 0.5, 0.0, 1.0))
		man.stats = man.stats.map(func(v: int) -> int: return maxi(roundi(v * green), 1))
	return {foe = man, level = maxi(roundi(level + 11.0 * edge), 1), purse = _round(purse * float(next.get("purse", 1.0))), fame = fame_won, kind = kind, at = at, place = where,
		arena = &"stage" if kind == "final" else place.arena, rounds = (5 if kind == "final" or kind == "title" and where == "acl" else int(place.rounds) + (1 if kind == "title" else 0)), time = 90.0 if kind == "final" else float(place.time),
		boxing = bool(place.get("boxing", false)) and kind != "final"}


static func _round(v: float) -> int:
	return int(snappedf(v, 10.0 if v < 1000.0 else (50.0 if v < 10000.0 else 500.0)))


func _rival(level: float, purse: float, kind := "rival") -> Dictionary:
	var man := Rivals.find(tale().rival)
	# He has not been sleeping either.
	var grown: int = rival_met * 2 + rival_grew + rival_score[0]
	man.stats = man.stats.map(func(v: int) -> int: return mini(v + grown, 13))
	if kind == "final" or not licensed():
		pass
	# He is always of a size that makes sense against this one.
	man.kg = roundi(lerpf(man.kg, entry().kg * 1.05, 0.55))
	return _bout(man, level, purse, 10 if kind == "rival" else 40, kind)


## Two belts, wherever and in whatever class: the one who has been there from the start is waiting.
func ready_for_last() -> bool:
	return not legend and titles.size() >= 2 and rival_met >= 1


static func _worth(p: Dictionary) -> float:
	var sum := 0.0
	for v: float in p.stats:
		sum += v
	return sum + p.kg * 0.03


static func _shuffle(list: Array, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for i in range(list.size() - 1, 0, -1):
		var k := rng.randi() % (i + 1)
		var t: Variant = list[i]
		list[i] = list[k]
		list[k] = t


## What the trainer asks for this fight. Changes from man to man and time to time.
func task(bout: Dictionary) -> Dictionary:
	var foe: String = bout.foe.name
	var able := TASKS.filter(func(t: Dictionary) -> bool: return not (t.id == "kicks" and bout.boxing) and not (t.id == "short" and bout.time <= 0.0))
	return able[(absi(hash(foe)) + history(foe)[0] + history(foe)[1]) % able.size()]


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


## A session paid out of his own pocket.
func session_price() -> int:
	return 150 if not licensed() and act == 0 else (700 if not licensed() else 5000)


func buy_session() -> bool:
	if bought or money < session_price():
		return false
	money -= session_price()
	bought = true
	points += 1
	save()
	return true


# --- The people beside him ----------------------------------------------------------------------

func hire(id: String) -> bool:
	if id == coach:
		return false
	if not id in coaches:
		var price: int = People.COACHES[id].cost
		if money < price:
			return false
		money -= price
		coaches.append(id)
	coach = id
	bond = 0
	save()
	return true


func pick_manager(id: String) -> bool:
	if id == manager or not manager_open(id):
		return false
	manager = id
	if not id in managers:
		managers.append(id)
	offers = []
	save()
	return true


func manager_open(id: String) -> bool:
	return id in managers or licensed() and fame >= maxi(int(People.MANAGERS[id].fame), 30)


## How much the trainer gives, 1 on the first day, 1.4 after ten fights.
func trust() -> float:
	return 1.0 + 0.04 * mini(bond, 10)


## Everything the corner and the last days bring into the fight. Called after level_field().
func arm(rules: FightRules) -> void:
	var k := trust()
	match coach:
		"don": rules.effort[0] *= 1.0 - 0.13 * k
		"zurda":
			rules.craft[0][2] *= 1.0 + 0.12 * k
			rules.craft[0][3] *= 1.0 + 0.12 * k
		"zima": rules.guarded[0] *= 1.0 - 0.09 * k
		"kenji":
			rules.agility[0] *= 1.0 - 0.25 * k
			rules.counter_time += 0.30 * k
		"mabel": rules.rhythm[0] += 0.045 * k
		"ada":
			rules.mend[0] += 10.0 * k
			rules.guarded[0] *= 1.0 - 0.04 * k
	var gain := float(next.get("health", 0))
	if gain > 0.0:
		rules.guarded[0] *= 1.0 - 0.009 * gain
	rules.effort[0] /= float(next.get("breath", 1.0))
	rules.damage_scale[0] *= float(next.get("power", 1.0))
	var foe := float(next.get("foe", 1.0))
	rules.damage_scale[1] *= foe
	rules.guarded[1] /= foe


## Health missing at the first bell.
func bruises() -> float:
	return maxf(-float(next.get("health", 0)), 0.0)


# --- After the bell ------------------------------------------------------------------------------

## facts: { left (health), rounds, ko, perfects, kicks, body, downs, with, bonus }.
## Returns what to tell him: { money, cut, notes }.
func close(bout: Dictionary, won: bool, facts: Dictionary) -> Dictionary:
	var foe: String = bout.foe.name
	var ko: bool = facts.get("ko", false)
	var past := history(foe).duplicate()
	past[0 if won else 1] += 1
	met[foe] = past
	var notes: Array[String] = []
	var pay := _pay(bout, won, ko, facts, notes)
	var cut := int(pay * int(People.MANAGERS[manager].cut) / 100.0) if manager != "" else 0
	money += pay - cut
	earned += pay - cut
	_judge(won, ko, facts)
	if won:
		wins += 1
		kos += int(ko)
		points += (2 if bout.kind != "normal" else 1) + int(facts.get("bonus", false))
		fame += int(bout.fame) + int(ko)
		if int(facts.get("with", -1)) >= 0:
			memo[foe] = int(facts.with)
	else:
		losses += 1
		points += 1
		fame = maxi(fame - 1, 0)
	bond += 1
	next = {}
	bought = false
	log.push_front("%s  %s%s" % ["V" if won else "S", foe, "  (KO)" if ko else ""])
	log.resize(mini(log.size(), 6))
	if bout.kind in ["rival", "final"]:
		rival_score[0 if won else 1] += 1
		if won or bout.kind == "rival" and licensed():
			rival_met += 1
	if bout.kind == "final":
		if won:
			legend = true
			season += 1
			queue.append("end:0")
			notes.append("Il conto è chiuso. Da stanotte sei il campione dei campioni.")
	elif licensed():
		_climb_ladder(bout, won, notes)
	elif won:
		step += 1
		if bout.kind == "boss":
			_move_on(notes)
	if queue.is_empty() and randf() < 0.62:
		var e := Saga.event(self)
		if not e.is_empty():
			queue.append("event:%s" % e.id)
	announce()
	save()
	return {money = pay - cut, cut = cut, notes = notes}


func _pay(bout: Dictionary, won: bool, ko: bool, facts: Dictionary, notes: Array[String]) -> int:
	var pay := float(bout.purse)
	if not licensed():
		return int(pay) if won else 0
	var early: bool = ko or facts.get("rounds", 9) <= 2 and won and ko
	match deal.get("clause", ""):
		"ko":
			if won and ko:
				pay *= 1.5
				notes.append("Premio KO: metà borsa in più.")
		"fretta":
			if won and early and int(facts.get("rounds", 9)) <= 2:
				pay *= 2.0
				notes.append("Contro il tempo: borsa doppia.")
			elif not ko:
				pay *= 0.5
		"tutto":
			if not won:
				return 0
	return _round(pay * (1.0 if won else 0.4))


## He is measured by how he wins: whoever walks through them meets better ones.
func _judge(won: bool, ko: bool, facts: Dictionary) -> void:
	won_run = won_run + 1 if won else 0
	lost_run = 0 if won else lost_run + 1
	if won:
		var ease := float(facts.get("left", 50.0)) / 100.0 - 0.30 - 0.12 * int(facts.get("downs", 0))
		edge += clampf(ease * 0.34, -0.03, 0.20) + (0.05 if ko and int(facts.get("rounds", 1)) == 1 and ease > 0.2 else 0.0)
	else:
		edge -= 0.12 if lost_run < 2 else 0.20
	edge = clampf(edge, -0.45, 1.5)
	var add := func(key: String) -> void: style[key] = int(style.get(key, 0)) + 1
	if won and ko:
		add.call("ko")
	if int(facts.get("perfects", 0)) >= 3:
		add.call("pulito")
	if float(facts.get("kicks", 0.0)) >= 0.2:
		add.call("calci")
	if float(facts.get("body", 0.0)) >= 0.3:
		add.call("corpo")
	if won and (int(facts.get("downs", 0)) > 0 or float(facts.get("left", 100.0)) < 30.0):
		add.call("cuore")


func _climb_ladder(bout: Dictionary, won: bool, notes: Array[String]) -> void:
	if bout.kind == "rival":
		return
	left -= 1
	var before := rank
	if won:
		if bout.kind == "defence":
			defences += 1
			notes.append("La cintura resta a casa tua. Difesa numero %d." % defences)
		else:
			rank = mini(rank, int(bout.at))
			if bout.kind == "title":
				defences = 0
				var mark := "%s|%d" % [league, weight]
				if not mark in titles:
					titles.append(mark)
				notes.append("Sei il campione di %s, pesi %s." % [Circuits.PLACES[league].name, Roster.CLASSES[weight].to_lower()])
			else:
				notes.append("Sali dal %s al numero %d." % ["fuori classifica" if before > 10 else "numero %d" % before, rank])
	else:
		rank = 1 if before == 0 and bout.kind == "defence" else mini(rank + 1, 11)
		notes.append("La cintura cambia casa. Sei il numero uno, e la rivincita è tua." if before == 0 else "Scendi in classifica.")
	if left <= 0:
		offers = []
		notes.append("Contratto finito: sul tavolo ci sono nuove offerte.")


func _move_on(notes: Array[String]) -> void:
	act += 1
	step = 0
	var t := tale()
	if act == 1:
		manager = t.manager
		managers = [manager]
		for i in t.found.size():
			queue.append("found:%d" % i)
	var stage: String = t.route[act]
	for i in t.arrive.get(stage, []).size():
		queue.append("arrive:%s:%d" % [stage, i])
	notes.append("Qui non hai più niente da dimostrare.")


## The enemy shows himself before he fights.
func announce() -> void:
	var key := "meet:%d" % mini(rival_met, 2)
	if key in seen or key in queue:
		return
	if bouts().any(func(b: Dictionary) -> bool: return b.kind in ["rival", "final"]):
		if ready_for_last():
			key = "meet:2"
			if key in seen or key in queue:
				return
		queue.append(key)


# --- Scenes ------------------------------------------------------------------------------------------

## The next thing that happens to him: { who, place, say, choices }, words filled in. {} = nothing.
func scene() -> Dictionary:
	while queue.size():
		var part: PackedStringArray = str(queue[0]).split(":")
		var s := {}
		var t := tale()
		match part[0]:
			"intro", "found":
				var list: Array = t[part[0]]
				if int(part[1]) < list.size():
					s = list[int(part[1])]
			"arrive":
				var list: Array = t.arrive.get(part[1], [])
				if part.size() > 2 and int(part[2]) < list.size():
					s = list[int(part[2])]
			"meet": s = {who = t.rival, say = t.meet[clampi(int(part[1]), 0, 2)], place = here() if int(part[1]) < 2 else "sol", rival = true}
			"end": s = {who = t.rival, say = t.end, place = "sol", last = true}
			"event":
				for e in Saga.EVENTS:
					if e.id == part[1]:
						s = e
		if s.is_empty():
			queue.pop_front()
			continue
		s = s.duplicate(true)
		s.who = {"coach": coach, "manager": manager if manager != "" else coach}.get(s.who, s.who)
		if s.get("where", null) != null or not s.has("place"):
			s.place = here() if here() != "" else "europa"
		s.say = fill(s.say)
		return s
	return {}


func fill(words: String) -> String:
	return words.replace("{nome}", (entry().name as String).get_slice(" ", 0)).replace("{coach}", People.COACHES[coach].name) \
		.replace("{coach_role}", (People.COACHES[coach].role as String).to_lower()).replace("{rivale}", Rivals.find(tale().rival).name)


## Answers (or just moves on, -1). Returns what is said back and what it has changed.
func answer(which: int) -> Dictionary:
	var s := scene()
	if s.is_empty():
		return {}
	var id := str(queue.pop_front())
	seen.append(id.get_slice(":", 1) if id.begins_with("event") else id)
	recent.append(id.get_slice(":", 1))
	recent = recent.slice(-6)
	var out := {}
	if s.has("choices") and which >= 0 and which < s.choices.size():
		var c: Array = s.choices[which]
		out = {who = s.who, place = s.place, say = fill(c[2]), gains = apply(c[1])}
	save()
	return out


## What a choice does. Returns it in words.
func apply(effect: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if effect.has("money"):
		var sum: int = effect.money
		if sum < 0:
			sum = -mini(-sum, money)
		money += sum
		earned += maxi(sum, 0)
		out.append(("+" if sum >= 0 else "") + Circuits.money(sum))
	if effect.has("fame"):
		fame = maxi(fame + int(effect.fame), 0)
		out.append("Fama %+d" % int(effect.fame))
	if effect.has("points"):
		points += int(effect.points)
		out.append("%d allenament%s in più" % [effect.points, "o" if effect.points == 1 else "i"])
	if effect.has("xp"):
		_learn(int(effect.xp[0]), int(effect.xp[1]))
		_shape()
		out.append("%s +%d" % [Roster.STAT_NAMES[effect.xp[0]], effect.xp[1]])
	if effect.has("grudge"):
		rival_grew += int(effect.grudge)
		out.append("%s ringrazia e si allena" % Rivals.find(tale().rival).name)
	for key: String in effect.get("next", {}):
		var v: float = effect.next[key]
		next[key] = v + float(next.get(key, 0.0)) if key == "health" else v * float(next.get(key, 1.0))
		out.append("Prossimo incontro: " + {"health": "parti con meno energia" if v < 0.0 else "incassi meglio", "breath": "più fiato" if v > 1.0 else "meno fiato", "power": "colpi più forti" if v > 1.0 else "colpi più deboli",
			"foe": "lui più forte" if v > 1.0 else "lui più debole", "purse": "borsa x%s" % str(snappedf(v, 0.1))}[key])
	return out


# --- Contracts ----------------------------------------------------------------------------------------

func needs_deal() -> bool:
	return licensed() and left <= 0


## Three leagues that want him, and why. The same until he signs or fights.
func proposals() -> Array:
	if offers.size() or not needs_deal():
		return offers
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d %d %d" % [luck, fights(), weight])
	var list := []
	for id in Circuits.LEAGUES:
		var p: Dictionary = Circuits.PLACES[id]
		if fame < int(p.needs):
			continue
		var liked := int(style.get(p.loves, 0))
		var score: float = liked * 1.0 + rng.randf() * 4.0 + (2.5 if not table.has(id) else 0.0) - (3.0 if has_title(id, weight) else 0.0) + p.purse / 6000.0
		list.append([score, id, liked])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	list = list.slice(0, 3)
	var small := Circuits.CLAUSES.keys()
	_shuffle(small, rng.randi())
	for i in list.size():
		var id: String = list[i][1]
		var clause: String = small[i]
		if clause == "giganti" and weight == 2:
			clause = "ko"
		if clause == "titolo" and int(table.get(id, [11, 11, 11])[weight]) <= 1:
			clause = ""
		var worth: float = Circuits.PLACES[id].purse * (1.0 + minf(fame, 200.0) / 70.0) * float(People.MANAGERS[manager].weight if manager != "" else 1.0) * float(Circuits.CLAUSES[clause].pay) * rng.randf_range(0.9, 1.15)
		offers.append({league = id, purse = _round(worth), fights = rng.randi_range(3, 5), clause = clause, why = Circuits.PLACES[id].loves if list[i][2] >= 2 else "", haggled = 0})
	return offers


func sign_deal(i: int) -> void:
	deal = proposals()[i].duplicate()
	league = deal.league
	left = int(deal.fights)
	if not table.has(league):
		table[league] = [11, 11, 11]
	defences = defences if rank == 0 else 0
	offers = []
	announce()
	save()


## The manager asks for more. -1 they leave, 0 they do not move, 1 they pay.
func haggle(i: int) -> int:
	var o: Dictionary = proposals()[i]
	o.haggled = int(o.haggled) + 1
	var tongue := float(People.MANAGERS[manager].tongue if manager != "" else 0.4) + minf(fame, 100.0) * 0.0015 - 0.22 * (int(o.haggled) - 1)
	var r := randf()
	var result := 0
	if r < tongue:
		o.purse = _round(int(o.purse) * randf_range(1.15, 1.35))
		result = 1
	elif r > 0.80 and offers.size() > 1:
		offers.remove_at(i)
		result = -1
	else:
		o.haggled = 9
	save()
	return result


# --- Training ------------------------------------------------------------------------------------------

func _learn(which: int, amount: int) -> void:
	xp[which] += amount
	while xp[which] >= 100 and stats[which] < TOP_STAT:
		xp[which] -= 100
		stats[which] += 1
	if stats[which] >= TOP_STAT:
		xp[which] = 0


## grade 0..3, how well the session went. Returns whether it counted.
func train(which: int, grade := 2) -> bool:
	if points <= 0 or stats[which] >= TOP_STAT:
		return false
	points -= 1
	done[which] += 1
	_learn(which, GAIN[clampi(grade, 0, 3)])
	_shape()
	save()
	return true


## The blow this man will be waiting for, or -1.
func grudge(who: String) -> int:
	return int(memo.get(who, -1)) if history(who)[0] > 0 else -1


## Won and lost against this man.
func history(who: String) -> Array:
	return met.get(who, [0, 0])


# --- Saving ---------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var d := {}
	for key in KEYS:
		d[key] = get(key)
	return d


static func _words(v: Variant, most := 400) -> Array:
	return v.filter(func(x: Variant) -> bool: return x is String).slice(0, most) if v is Array else []


## Accepts only what makes sense: an old or hand-typed save must never break the game.
func from_dict(d: Dictionary) -> void:
	var fresh := Career.new()
	for key in KEYS:
		set(key, fresh.get(key))
	active = bool(d.get("active", false))
	base = clampi(int(d.get("base", 0)), 0, Roster.FIGHTERS.size() - 1)
	weight = clampi(int(d.get("weight", 1)), 0, 2)
	if d.get("stats") is Array and d.stats.size() == 4:
		stats = d.stats.map(func(v: Variant) -> int: return clampi(int(v), 1, 12))
	outfit = Build.sanitize(d.outfit) if d.get("outfit") is Dictionary else {}
	if active and outfit.is_empty():
		outfit = Roster.build(base).to_dict()
	for key: String in ["wins", "losses", "kos", "points", "defences", "act", "step", "left", "money", "earned", "fame", "bond", "won_run", "lost_run", "luck", "season", "rival_grew"]:
		set(key, maxi(int(d.get(key, 0)), 0))
	for key: String in ["xp", "best", "done"]:
		var row: Array = [0, 0, 0, 0]
		if d.get(key) is Array and d[key].size() == 4:
			row = d[key].map(func(v: Variant) -> int: return clampi(int(v), 0, 99 if key == "xp" else 999999))
		set(key, row)
	log = _words(d.get("log"), 6)
	if d.get("met") is Dictionary:
		for who: Variant in d.met:
			if d.met[who] is Array and d.met[who].size() == 2:
				met[str(who)] = [int(d.met[who][0]), int(d.met[who][1])]
	if d.get("memo") is Dictionary:
		for who: Variant in d.memo:
			memo[str(who)] = clampi(int(d.memo[who]), 0, Temper.HABITS.size() - 1)
	if not active:
		return
	outfit["dressed"] = Roster.build(base).dressed
	if not Saga.ORIGINS.has(d.get("origin", "")):
		_from_before(d)
		_shape()
		return
	origin = d.origin
	act = mini(act, tale().route.size() - 1)
	league = d.league if d.get("league", "") in Circuits.LEAGUES else ""
	if d.get("table") is Dictionary:
		for id: Variant in d.table:
			if id in Circuits.LEAGUES and d.table[id] is Array and d.table[id].size() == 3:
				table[id] = d.table[id].map(func(v: Variant) -> int: return clampi(int(v), 0, 11))
	for mark: String in _words(d.get("titles")):
		if mark.get_slice("|", 0) in Circuits.LEAGUES and mark.get_slice("|", 1) in ["0", "1", "2"] and not mark in titles:
			titles.append(mark)
	coach = d.coach if People.COACHES.has(d.get("coach", "")) else tale().coach
	coaches = _words(d.get("coaches")).filter(func(id: String) -> bool: return People.COACHES.has(id))
	if not coach in coaches:
		coaches.append(coach)
	manager = d.manager if People.MANAGERS.has(d.get("manager", "")) else (tale().manager if act > 0 else "")
	managers = _words(d.get("managers")).filter(func(id: String) -> bool: return People.MANAGERS.has(id))
	if manager != "" and not manager in managers:
		managers.append(manager)
	if d.get("style") is Dictionary:
		for key in TRAITS:
			if d.style.has(key):
				style[key] = maxi(int(d.style[key]), 0)
	edge = clampf(float(d.get("edge", 0.0)), -0.45, 1.5)
	if d.get("next") is Dictionary:
		for key: String in ["health", "breath", "power", "foe", "purse"]:
			if d.next.has(key):
				next[key] = clampf(float(d.next[key]), -40.0, 40.0) if key == "health" else clampf(float(d.next[key]), 0.5, 6.0)
	queue = _words(d.get("queue"), 12)
	seen = _words(d.get("seen"))
	recent = _words(d.get("recent"), 6)
	rival_met = clampi(int(d.get("rival_met", 0)), 0, 9)
	if d.get("rival_score") is Array and d.rival_score.size() == 2:
		rival_score = [maxi(int(d.rival_score[0]), 0), maxi(int(d.rival_score[1]), 0)]
	bought = bool(d.get("bought", false))
	legend = bool(d.get("legend", false))
	if d.get("offers") is Array:
		for o: Variant in d.offers:
			if _sound(o):
				offers.append(_deal(o))
	if _sound(d.get("deal")):
		deal = _deal(d.deal)
	elif league == "":
		left = 0
	_shape()


static func _sound(o: Variant) -> bool:
	return o is Dictionary and o.get("league", "") in Circuits.LEAGUES and Circuits.CLAUSES.has(o.get("clause", "")) and o.has("purse")


static func _deal(o: Dictionary) -> Dictionary:
	return {league = o.league, purse = maxi(int(o.get("purse", 3000)), 0), fights = clampi(int(o.get("fights", 3)), 1, 9), clause = o.get("clause", ""), why = str(o.get("why", "")), haggled = int(o.get("haggled", 0))}


## A career of the versions without a story. Who was already near the top goes straight to the
## leagues with his place and his belts; the others find out that the alley has a story.
func _from_before(d: Dictionary) -> void:
	var old := clampi(int(d.get("rank", 11)), 0, 11)
	var belts := []
	if d.get("belts") is Array:
		for w: Variant in d.belts:
			if int(w) in [0, 1, 2] and not int(w) in belts:
				belts.append(int(w))
	moved = true
	luck = randi() % 100000
	edge = clampf(0.10 * (wins - losses), 0.0, 0.8)
	fame = wins * 3 + belts.size() * 10
	_begin_story(Saga.origin_for(Roster.FIGHTERS[base].name, [], luck))
	if old > 7 and belts.is_empty():
		step = clampi(11 - old, 0, 2)
		return
	queue.clear()
	act = tale().route.size() - 1
	manager = tale().manager
	managers = [manager]
	rival_met = 2 if tale().route.size() > 2 else 1
	league = "europa"
	table["europa"] = [11, 11, 11]
	for w: int in belts:
		table["europa"][w] = 0
		titles.append("europa|%d" % w)
	table["europa"][weight] = old
	money = 1500 * wins
	earned = money
	deal = {league = "europa", purse = 4000, fights = 3, clause = "", why = "", haggled = 0}
	left = 3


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
			for key: String in cfg.get_section_keys("career") if cfg.has_section("career") else PackedStringArray():
				if cfg.has_section_key("career", key):
					d[key] = cfg.get_value("career", key)
	if not d.is_empty():
		from_dict(d)
