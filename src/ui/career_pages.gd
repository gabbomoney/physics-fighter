class_name CareerPages
extends RefCounted
## Everything a career shows: the gym, the road travelled, the people beside him, the
## envelopes on the table and whoever comes to talk. Drawn with the pieces of MenuScreen.

const SALMON := Color("e0857c")
const KINDS := {"normal": "INCONTRO", "hard": "PIÙ DURO, PAGA MEGLIO", "rival": "IL TUO NEMICO", "boss": "IL PADRONE DI CASA", "title": "PER LA CINTURA", "defence": "DIFENDI LA CINTURA", "final": "LA NOTTE DEI RE"}

var m: MenuScreen
var flow: GameFlow:
	get: return m.flow


func _init(menu: MenuScreen) -> void:
	m = menu


# --- The hub ------------------------------------------------------------------------------------------

func hub() -> void:
	m._new_page(0.1)
	m._side_shades()
	var c := flow.career
	var room := m._room()
	m._turntable(Rect2(490, 0, room.x - 960.0, room.y - 90.0))
	m._title(c.entry().name, 46, 0, 28, Style.CREAM, 460)
	m._text("%s, %s" % [c.place_name(), Circuits.fame_name(c.fame).to_lower()], 21, 2, 86, Style.GOLD, true)
	match flow.hub_tab:
		0: _gym(c, room)
		1: _road(c, room)
		2: _ladder(c, room)
		3: _corner(c, room)
		_: _trophies(c, room)
	m._tabs(GameFlow.CAREER_TABS, flow.hub_tab, flow.open_hub_tab)


func _money(c: Career, x: float, y: float) -> void:
	m._text("In cassa", 18, x, y + 3, Style.DIM)
	m._text(Circuits.money(c.money), 24, x + 84, y - 2, Style.GOLD, true)


## One card, one man. The whole card is the button.
func _bout_card(c: Career, b: Dictionary, i: int, y: float, tall: float) -> void:
	var foe: Dictionary = b.foe
	var hot: bool = b.kind in ["rival", "boss", "title", "final"]
	var card := m._slab(Vector2(476, tall), func() -> void: flow.career_fight(i), -10.0 - i * 8.0, y)
	card.lean = 26.0
	if hot:
		card.line = Style.GOLD
		card.pen = 5.0
	card.put(KINDS[b.kind], 17, Vector2(46, 10), Style.GOLD if hot else Style.DIM, true)
	card.put(Circuits.money(b.purse), 20, Vector2(276, 8), Style.GOLD, true, 176, HORIZONTAL_ALIGNMENT_RIGHT, TextServer.AUTOWRAP_OFF)
	card.title = (foe.name as String).to_upper()
	card.title_size = minf(30.0, 400.0 / maxf(Lettering.width_of(card.title), 1.0) * Lettering.TALL)
	card.title_at = Vector2(42, 40)
	card.put("%s, %d kg, %d cm" % [Temper.of(foe.temper).name, foe.kg, roundi(foe.tall * 178.0)], 18, Vector2(39, 74), Style.CREAM, false, 420, HORIZONTAL_ALIGNMENT_LEFT, TextServer.AUTOWRAP_OFF)
	var past := c.history(foe.name)
	var line: String = foe.get("bio", "") if foe.get("bio", "") != "" else Temper.of(foe.temper).text
	if past[0] + past[1] > 0:
		line = "Contro di lui %s e %s." % [MenuScreen._count(past[0], "vinto", "vinti"), MenuScreen._count(past[1], "perso", "persi")]
	card.put(line, 16, Vector2(35, 99), SALMON if past[0] + past[1] > 0 else Style.DIM, false, 262 if tall < 175 else 410)
	var about: Label = card.get_child(card.get_child_count() - 1)
	about.max_lines_visible = 2
	about.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	var go := Style.text("COMBATTI", 22, Style.CREAM, true)
	var plate := Slab.make(Vector2(154, 44))
	plate.fill = Style.RED
	plate.lean = 12.0
	plate.pen = 0.0
	card.add_child(plate)
	plate.position = Vector2(296, tall - 54.0)
	plate.add_child(go)
	go.position = Vector2(0, 6)
	go.size.x = 154
	go.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _gym(c: Career, room: Vector2) -> void:
	var list := c.bouts()
	var y := 124.0
	if c.needs_deal():
		var card := m._slab(Vector2(470, 96 if list.size() else 170), flow.open_offers, -10, y)
		card.fill = Style.RED
		card.title = "OFFERTE"
		card.title_size = 38.0
		card.title_at = Vector2(46, 22)
		card.put("%s ha portato le buste" % People.MANAGERS[c.manager].name if c.manager != "" else "Ci sono delle buste", 18, Vector2(40, 64), Style.CREAM)
		if list.is_empty():
			card.put("Scegli con chi firmare: ogni lega ha le sue regole, i suoi soldi e i suoi uomini.", 19, Vector2(30, 98), Style.CREAM, false, 390)
		y += card.size.y + 12.0
	var tall := 158.0 if list.size() > 1 or c.needs_deal() else 200.0
	for i in mini(list.size(), 2):
		_bout_card(c, list[i], i, y, tall)
		y += tall + 12.0
	if c.licensed() and c.left > 0:
		m._text("%s, ancora %s. %s" % [Circuits.PLACES[c.league].name, MenuScreen._count(c.left, "incontro", "incontri"), Circuits.CLAUSES[c.deal.get("clause", "")].name + "."], 17, 0, y + 1, Style.DIM)
	elif not c.licensed():
		m._text(Circuits.PLACES[c.here()].rules, 16, 0, y - 2, Style.DIM, false, 440)
	# The body, and the class it belongs to.
	m._text(c.physique_name(), 20, 0, 510, Style.CREAM, true)
	m._text("%d kg, grasso %d%%" % [c.entry().kg, c.body_fat()], 17, 270, 513, Style.DIM)
	m._bar(0, 543, 440, c.physique())
	for w in 3:
		var chip := m._small(["Leggero", "Medio", "Massimo"][w], func() -> void: flow.career_weight(w), w == c.weight, 0)
		chip.custom_minimum_size = Vector2(108, 44)
		m._put(chip, w * 114, 562)
	if not c.build().dressed:
		var shirt := m._small("Maglia", flow.toggle_shirt, false, 92)
		shirt.custom_minimum_size.y = 44
		m._put(shirt, 346, 562)
	var x := room.x - 440.0
	_money(c, x + 30, 14)
	m._text("%d allenament%s" % [c.points, "o" if c.points == 1 else "i"] if c.points else "Allenamenti finiti: combatti", 23, x + 30, 44, Style.CREAM if c.points else Style.DIM, true)
	for i in 4:
		var t: Dictionary = Career.TRAININGS[i]
		var full: bool = c.stats[i] >= Career.TOP_STAT
		var yy := 84 + i * 106.0
		var b := m._slab(Vector2(318, 92), func() -> void: flow.train(i), x - i * 6.0, yy)
		b.disabled = c.points <= 0 or full
		b.icon = MenuScreen.ICONS[i]
		b.put(t.name, 22, Vector2(98, 8), Color(Style.CREAM, 0.5 if b.disabled else 1.0), true)
		b.put("%s %d%s" % [t.text, c.stats[i], "" if c.best[i] == 0 else ", record %d" % c.best[i]], 17, Vector2(95, 38), Style.DIM)
		m._bar(x - i * 6.0 + 96, yy + 70, 190, 1.0 if full else c.xp[i] / 100.0, Color(Style.GOLD, 0.5 if b.disabled else 1.0))
		var fast := m._slab(Vector2(92, 92), func() -> void: flow.train_quickly(i), x - i * 6.0 + 318, yy)
		fast.disabled = b.disabled
		fast.pen = 2.0
		fast.put("Alla\nsvelta", 17, Vector2(4, 20), Color(Style.DIM, 0.5 if b.disabled else 1.0), false, 80, HORIZONTAL_ALIGNMENT_CENTER)
	var can := not c.bought and c.money >= c.session_price()
	var more := m._slab(Vector2(404, 60), flow.buy_session, x - 28.0, 516)
	more.disabled = not can
	more.pen = 2.0
	more.put("Una seduta in più" if not c.bought else "Seduta già comprata: prima combatti", 19, Vector2(34, 15), Style.CREAM if can else Color(1, 1, 1, 0.4), true)
	if not c.bought:
		more.put(Circuits.money(c.session_price()), 19, Vector2(240, 15), Style.GOLD if can else Color(1, 1, 1, 0.4), true, 146, HORIZONTAL_ALIGNMENT_RIGHT, TextServer.AUTOWRAP_OFF)


# --- The road ----------------------------------------------------------------------------------------------

func _road(c: Career, room: Vector2) -> void:
	var t := c.tale()
	m._title(t.title, 30, 0, 128, Style.GOLD, 460)
	m._text(t.tale, 19, 0, 172, Style.CREAM, false, 440)
	var y := 238.0
	for i in t.route.size():
		var id: String = t.route[i]
		var here: bool = i == c.act
		var b := m._slab(Vector2(470, 84), Callable(), -10 - i * 8.0, y)
		b.lean = 20.0
		b.pen = 5.0 if here else 2.0
		b.line = Style.GOLD if here else Color(1, 1, 1, 0.55 if i < c.act else 0.18)
		var tone := Style.CREAM if i <= c.act else Color(1, 1, 1, 0.35)
		if id == "leghe":
			b.put("Le leghe", 24, Vector2(40, 10), tone, true)
			b.put(MenuScreen._count(c.titles.size(), "cintura", "cinture") + (", ne servono due per l'ultima notte" if not c.legend and c.titles.size() < 2 else "") if here else "Cinque campionati, tre pesi", 17, Vector2(36, 45), Style.GOLD if here else tone)
		else:
			var p: Dictionary = Circuits.PLACES[id]
			b.put(p.name if i <= c.act + 1 else "???", 24, Vector2(40, 10), tone, true)
			b.put("%s, %d di %d" % [p.city, c.step, p.fights] if here else ("Conquistato" if i < c.act else p.city), 17, Vector2(36, 45), Style.GOLD if here else tone)
		y += 94.0
	if c.legend:
		m._text("Il campione dei campioni. Stagione %d." % (c.season + 1), 20, 0, y + 6, Style.GOLD, true)
	var x := room.x - 420.0
	_money(c, x, 14)
	m._text("Fama %d, %s" % [c.fame, Circuits.fame_name(c.fame).to_lower()], 21, x, 50, Style.CREAM, true)
	m._text("Guadagnati in tutto %s" % Circuits.money(c.earned), 17, x, 82, Style.DIM)
	var rival := Rivals.find(t.rival)
	var foe := m._slab(Vector2(400, 128), Callable(), x - 14, 122)
	foe.line = SALMON
	foe.put("IL TUO NEMICO", 16, Vector2(40, 10), Style.DIM, true)
	var known: bool = c.seen.any(func(s: Variant) -> bool: return str(s).begins_with("meet"))
	foe.put(rival.name if known else "Non l'hai ancora incontrato", 23, Vector2(36, 34), Style.CREAM, true)
	foe.put("%s. Tu %d, lui %d" % [rival.nick, c.rival_score[0], c.rival_score[1]] if known else "Ma lui sa già chi sei.", 17, Vector2(30, 70), Style.GOLD)
	if c.manager != "":
		var man: Dictionary = People.MANAGERS[c.manager]
		var card := m._slab(Vector2(400, 116), Callable(), x - 20, 264)
		card.put(man.name, 22, Vector2(38, 12), Style.CREAM, true)
		card.put("«%s»" % man.say[c.fights() % man.say.size()], 17, Vector2(32, 44), Style.DIM, false, 340)
	if c.needs_deal():
		var go := m._slab(Vector2(400, 74), flow.open_offers, x - 26, 396)
		go.fill = Style.RED
		go.title = "OFFERTE"
	elif c.licensed():
		var clause: Dictionary = Circuits.CLAUSES[c.deal.get("clause", "")]
		var card := m._slab(Vector2(400, 150), Callable(), x - 26, 396)
		card.line = Style.GOLD
		card.put(Circuits.PLACES[c.league].name, 21, Vector2(40, 10), Style.CREAM, true)
		card.put("%s a incontro, ne restano %d" % [Circuits.money(c.deal.purse), c.left], 18, Vector2(36, 42), Style.GOLD)
		card.put("%s. %s" % [clause.name, clause.text], 17, Vector2(30, 72), Style.DIM, false, 340)
	m._text("\n".join(c.log.slice(0, 4)), 17, x, 556 if c.licensed() and not c.needs_deal() else 486, Style.DIM)


# --- Ladder ----------------------------------------------------------------------------------------------------

func _ladder(c: Career, room: Vector2) -> void:
	if c.licensed() and c.league != "":
		var tall := minf((room.y - 220.0) / 11.0, 46.0)
		var able := c.bouts()
		for at in 11:
			var y := 124.0 + at * tall
			var mark := "C" if at == 0 else str(at)
			if at == c.rank:
				var me := m._slab(Vector2(450, tall - 5.0), Callable(), -8, y)
				me.lean = 12.0
				me.pen = 0.0
				me.fill = Style.GOLD
				me.put("%s    %s" % [mark, c.entry().name], 20, Vector2(26, tall * 0.5 - 17.0), Style.INK, true)
				continue
			var man := c.ranked(at)
			var which := able.find_custom(func(b: Dictionary) -> bool: return b.at == at)
			var b := m._slab(Vector2(450, tall - 5.0), (func() -> void: flow.career_fight(which)) if which >= 0 else Callable(), -8, y)
			b.lean = 12.0
			b.pen = 2.0 if which >= 0 else 0.0
			b.fill = Color(0.085, 0.08, 0.085, 0.92 if which >= 0 else 0.55)
			b.put("%s    %s" % [mark, man.name], 20, Vector2(26, tall * 0.5 - 17.0), Style.CREAM if which >= 0 else Color(1, 1, 1, 0.42), which >= 0)
			b.put("Sfida" if which >= 0 else Temper.of(man.temper).name, 17, Vector2(300, tall * 0.5 - 15.0), Style.RED.lightened(0.35) if which >= 0 else Color(1, 1, 1, 0.30), which >= 0, 128, HORIZONTAL_ALIGNMENT_RIGHT, TextServer.AUTOWRAP_OFF)
		var x := room.x - 400.0
		var p: Dictionary = Circuits.PLACES[c.league]
		m._text(p.name, 23, x, 40, Style.CREAM, true)
		m._text("%s. %s" % [p.city, p.text], 19, x, 76, Style.DIM, false, 350)
		m._text(p.rules, 19, x, 190, Style.GOLD, false, 350)
		m._text("Pesi %s. Se cambi peso hai una classifica diversa in ogni lega." % Roster.CLASSES[c.weight].to_lower(), 18, x, 290, Style.DIM, false, 350)
		return
	var id := c.here()
	if id == "":
		m._text("Nessun contratto, nessuna classifica. Guarda le offerte.", 22, 0, 140, Style.CREAM, false, 420)
		return
	# Down there nobody keeps a ladder: only names, and who has fallen.
	var men := Rivals.of(id)
	for i in men.size():
		var man: Dictionary = men[i]
		var past := c.history(man.name)
		var y := 124.0 + i * 50.0
		var b := m._slab(Vector2(460, 45), Callable(), -8, y)
		b.lean = 12.0
		b.pen = 2.0 if past[0] else 0.0
		b.line = Style.GOLD
		b.put(man.name, 20, Vector2(24, 8), Style.CREAM if past[0] else (SALMON if past[1] else Color(1, 1, 1, 0.55)), past[0] > 0)
		b.put("Battuto" if past[0] else ("Ti ha battuto" if past[1] else ("Comanda lui" if man.get("boss", false) else "%d kg" % man.kg)), 17, Vector2(300, 10), Style.GOLD if past[0] else Style.DIM, false, 136, HORIZONTAL_ALIGNMENT_RIGHT, TextServer.AUTOWRAP_OFF)
	var x := room.x - 400.0
	var p: Dictionary = Circuits.PLACES[id]
	m._text(p.name, 23, x, 40, Style.CREAM, true)
	m._text(p.city, 19, x, 72, Style.GOLD)
	m._text(p.text, 19, x, 106, Style.DIM, false, 350)
	m._text(p.rules, 19, x, 220, Style.CREAM, false, 350)


# --- The corner ---------------------------------------------------------------------------------------------------

func _corner(c: Career, room: Vector2) -> void:
	m._text("Chi ti allena", 17, 0, 112, Style.DIM)
	var i := 0
	for id: String in People.COACHES:
		var p: Dictionary = People.COACHES[id]
		var on: bool = id == c.coach
		var free: bool = id in c.coaches
		var can: bool = on or free or c.money >= p.cost
		var b := m._slab(Vector2(476, 74), (func() -> void: flow.hire_coach(id)) if not on else Callable(), -8 - i * 4.0, 143 + i * 80.0)
		b.lean = 18.0
		b.pen = 5.0 if on else 2.0
		b.line = Style.GOLD if on else Color(1, 1, 1, 0.45 if can else 0.15)
		b.disabled = not can
		b.put(p.name, 21, Vector2(34, 8), Style.CREAM if can else Color(1, 1, 1, 0.45), true)
		b.put(("Con te da %s" % MenuScreen._count(c.bond, "incontro", "incontri") if c.bond else "Con te") if on else ("Libero" if free else Circuits.money(p.cost)), 17, Vector2(270, 10), Style.GOLD if can else Color(1, 1, 1, 0.4), true, 182, HORIZONTAL_ALIGNMENT_RIGHT, TextServer.AUTOWRAP_OFF)
		b.put("%s: %s" % [p.perk, p.text], 15, Vector2(29, 40), Style.DIM, false, 420, HORIZONTAL_ALIGNMENT_LEFT, TextServer.AUTOWRAP_OFF)
		i += 1
	var x := room.x - 440.0
	_money(c, x + 30, 14)
	m._text("Chi tratta per te", 17, x + 30, 42, Style.DIM)
	i = 0
	for id: String in People.MANAGERS:
		var p: Dictionary = People.MANAGERS[id]
		var on: bool = id == c.manager
		var open := on or c.manager_open(id)
		var b := m._slab(Vector2(412, 104), (func() -> void: flow.pick_manager(id)) if open and not on else Callable(), x - i * 5.0, 74 + i * 110.0)
		b.lean = 20.0
		b.pen = 5.0 if on else 2.0
		b.line = Style.GOLD if on else Color(1, 1, 1, 0.45 if open else 0.12)
		b.put(p.name if open or c.fame > 10 else "???", 21, Vector2(40, 8), Style.CREAM if open else Color(1, 1, 1, 0.4), true)
		b.put("Trattiene %d%%" % p.cut, 17, Vector2(230, 11), Style.GOLD if open else Color(1, 1, 1, 0.3), true, 160, HORIZONTAL_ALIGNMENT_RIGHT, TextServer.AUTOWRAP_OFF)
		b.put(p.short if open else ("Si fa vivo quando arrivi alle leghe con fama %d." % maxi(p.fame, 30)), 15, Vector2(33, 38), Style.DIM if open else Color(1, 1, 1, 0.3), false, 356)
		i += 1


# --- Trophies ---------------------------------------------------------------------------------------------------------

func _trophies(c: Career, room: Vector2) -> void:
	for w in 3:
		m._text(["Leggeri", "Medi", "Massimi"][w], 17, 188 + w * 96, 124, Style.DIM)
	for i in Circuits.LEAGUES.size():
		var id: String = Circuits.LEAGUES[i]
		var y := 154 + i * 78.0
		m._text(Circuits.PLACES[id].name, 18, 0, y + 10, Style.CREAM if c.table.has(id) else Style.DIM, true, 176)
		for w in 3:
			var won := c.has_title(id, w)
			var b := m._slab(Vector2(90, 66), Callable(), 180 + w * 96, y)
			b.lean = 12.0
			b.pen = 4.0 if won else 1.5
			b.fill = Color(0.42, 0.30, 0.08, 0.95) if won else Color(0.085, 0.08, 0.085, 0.7)
			b.line = Style.GOLD if won else Color(1, 1, 1, 0.22)
			var at := int(c.table.get(id, [11, 11, 11])[w])
			b.put("C" if at == 0 else (str(at) if at < 11 else "-"), 26, Vector2(0, 12), Style.GOLD if won else Style.DIM, true, 90, HORIZONTAL_ALIGNMENT_CENTER, TextServer.AUTOWRAP_OFF)
	var x := room.x - 400.0
	var total := maxi(c.fights(), 1)
	var rows := [["Incontri", str(c.fights())], ["Vittorie su 100", str(roundi(100.0 * c.wins / total))], ["KO", str(c.kos)], ["Cinture", str(c.titles.size())], ["Fama", str(c.fame)]]
	for i in rows.size():
		m._text(rows[i][0], 22, x, 40 + i * 54.0, Style.DIM)
		m._title(rows[i][1], 32, x + 230, 38 + i * 54.0, Style.GOLD)
	m._text("Ultimi incontri", 21, x, 322, Style.CREAM, true)
	m._text("\n".join(c.log) if c.log.size() else "Ancora nessuno.", 17, x, 352, Style.DIM)
	m._put(m._small("Codice di recupero", func() -> void: m.show_code("career"), false, 300), x, 520)
	m._saved_note(x, 578)


# --- Pages of their own -----------------------------------------------------------------------------------------------------

## Which of the three men he wants to become.
func weight(which: int) -> void:
	m._new_page(MenuScreen.PANEL)
	m._turntable()
	m._title("CHE PESO SEI?", 44, 0, 34, Style.CREAM, 560)
	m._text("Decide il corpo che ti farà l'allenamento. Lo cambi quando vuoi, dalla palestra.", 20, 0, 90, Style.DIM, false, 540)
	for w in 3:
		var on := w == which
		var b := m._slab(Vector2(560, 132), func() -> void: flow.pick_weight(w), -8 - w * 8.0, 160 + w * 144.0)
		b.line = Style.GOLD if on else Color(1, 1, 1, 0.35)
		b.pen = 6.0 if on else 2.0
		b.title = ["LEGGERO", "MEDIO", "MASSIMO"][w]
		b.title_size = 32.0
		b.title_at = Vector2(48, 18)
		b.put("%d - %d kg" % [Physique.RAW[w][5], Physique.DONE[w][5]], 20, Vector2(330, 18), Style.GOLD, true, 200, HORIZONTAL_ALIGNMENT_RIGHT, TextServer.AUTOWRAP_OFF)
		b.put(Physique.TEXTS[w], 19, Vector2(38, 62), Style.CREAM if on else Style.DIM, false, 480)
	m._bottom([m._button("Indietro", flow.go_back), m._button("Inizia la carriera", flow.begin_career, true, 30)])


## Somebody speaks, and waits for an answer.
func scene(s: Dictionary, who: String, reply: bool) -> void:
	m._new_page(860)
	var c := flow.career
	var p: Dictionary = Circuits.PLACES[s.place]
	var y := 56.0
	m._text(p.city, 19, 2, y, Style.DIM)
	y += 34.0
	if who == "":
		m._title(p.name, 48, 0, y, Style.CREAM, 640)
	else:
		var man := People.find(who)
		m._title(man.name, 48, 0, y, Style.CREAM, 640)
		m._text(man.role if man.has("role") else man.nick, 21, 2, y + 58, Style.GOLD, true)
	y += 100.0
	var spoken: String = s.say
	var words := m._text(spoken, 25 if spoken.length() < 260 else 23, 2, y, Style.CREAM, who != "" and spoken.length() < 170, 660)
	words.visible_ratio = 0.0
	words.create_tween().tween_property(words, ^"visible_ratio", 1.0, clampf(spoken.length() * 0.011, 0.4, 2.2))
	var answers: Array = s.get("choices", []) if not reply else []
	var room := m._room()
	if reply and s.get("gains", []).size():
		for i in s.gains.size():
			m._text(s.gains[i], 21, 2, y + 190 + i * 32, Style.GOLD, true)
	if answers.is_empty():
		var go := m._slab(Vector2(300, 74), func() -> void: flow.answer(-1) if not reply else flow.open_career(), -14, room.y - 112.0)
		go.fill = Style.RED
		go.title = "AVANTI"
		return
	for i in answers.size():
		var b := m._slab(Vector2(640, 66), func() -> void: flow.answer(i), -8.0 - i * 6.0, room.y - 34.0 - (answers.size() - i) * 76.0)
		b.lean = 20.0
		b.put(c.fill(answers[i][0]), 23, Vector2(40, 15), Style.CREAM, true, 570, HORIZONTAL_ALIGNMENT_LEFT, TextServer.AUTOWRAP_OFF)


func offers(note: String) -> void:
	m._new_page(1240)
	var c := flow.career
	var list := c.proposals()
	var man: Dictionary = People.MANAGERS.get(c.manager, {name = "", cut = 0})
	m._title("LE OFFERTE", 44, 0, 26)
	m._text(note if note != "" else "%s, pesi %s. %s trattiene il %d per cento." % [Circuits.fame_name(c.fame), Roster.CLASSES[c.weight].to_lower(), man.name, man.cut], 21, 2, 80, Style.GOLD if note != "" else Style.DIM, note != "")
	var room := m._room()
	var wide := 334.0
	for i in list.size():
		var o: Dictionary = list[i]
		var p: Dictionary = Circuits.PLACES[o.league]
		var x := i * (wide + 8.0) - 8.0
		var card := m._slab(Vector2(wide, 400), Callable(), x, 122)
		card.lean = 14.0
		card.line = Style.GOLD if o.why != "" else Style.CREAM
		card.put(p.city, 16, Vector2(24, 12), Style.DIM)
		card.put(p.name, 23, Vector2(23, 34), Style.CREAM, true, wide - 44.0)
		card.put(Circuits.money(o.purse), 30, Vector2(20, 98), Style.GOLD, true)
		card.put("a incontro, per %d incontri" % o.fights, 17, Vector2(20, 138), Style.CREAM)
		card.put(p.rules, 17, Vector2(18, 170), Style.DIM, false, wide - 44.0)
		var clause: Dictionary = Circuits.CLAUSES[o.clause]
		card.put(clause.name, 19, Vector2(14, 252), Style.CREAM, true)
		card.put(clause.text, 16, Vector2(13, 278), Style.DIM, false, wide - 40.0)
		var foot: String = "Amano %s." % Circuits.TRAITS[o.why] if o.why != "" else ("Hai già la loro cintura." if c.has_title(o.league, c.weight) else p.text)
		card.put(foot, 15, Vector2(9, 340), SALMON if o.why != "" else Color(1, 1, 1, 0.45), false, wide - 34.0)
		var go := m._slab(Vector2(178, 62), func() -> void: flow.sign_offer(i), x - 4.0, 532)
		go.fill = Style.RED
		go.title = "FIRMA"
		go.title_size = 26.0
		var more := m._slab(Vector2(148, 62), func() -> void: flow.haggle(i), x + 180.0, 532)
		more.disabled = int(o.haggled) >= 3
		more.pen = 2.0
		more.put("Chiedi di più", 18, Vector2(2, 17), Style.CREAM if not more.disabled else Color(1, 1, 1, 0.3), true, 140, HORIZONTAL_ALIGNMENT_CENTER, TextServer.AUTOWRAP_OFF)
	m._put(m._small("Ci penso", flow.open_career, false, 150), 0, room.y - 66.0)


## What the night was worth.
func purse(won: bool, how: String, detail: String, paid: Dictionary, words: String) -> void:
	m._new_page(800)
	var c := flow.career
	var rules := flow.rules
	m._text("VITTORIA" if won else "SCONFITTA", 84, 0, 26, Style.GOLD if won else Style.RED.lightened(0.15), true)
	m._text(how, 25, 2, 132, Style.CREAM, true)
	m._title(Circuits.money(paid.money).replace(" €", ""), 40, 0, 178, Style.GOLD if paid.money else Style.CREAM)
	m._text("euro in cassa" + (", tolti %s di %s" % [Circuits.money(paid.cut), People.MANAGERS[c.manager].name] if paid.cut else "") if paid.money else ("Chi perde, qui, non prende niente" if not c.licensed() else "Nessuna borsa"), 19, 2, 226, Style.DIM)
	m._text(detail, 20, 2, 262, Style.CREAM, false, 640)
	if paid.task != "":
		m._text(paid.task, 19, 2, 338, Style.GOLD, false, 640)
	var rows := [["Colpi a segno", rules.landed], ["Serie più lunga", rules.best_combo], ["Schivate perfette", rules.perfects]]
	for i in 3:
		var y := 384.0 + i * 38.0
		m._text(str(rows[i][1][0]), 27, 0, y - 2, Style.GOLD, true)
		m._text(rows[i][0], 20, 76, y + 3)
		m._text(str(rows[i][1][1]), 27, 300, y - 2, Style.DIM, true)
	m._text("«%s»" % words, 23, 2, 512, Style.CREAM, true, 640)
	m._bottom([m._button("Avanti", flow.open_career, true, 30)])
