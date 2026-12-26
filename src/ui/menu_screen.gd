class_name MenuScreen
extends Control
## Every page outside the ring. Pages float over the live scene, so what is chosen is
## always visible on the real fighter in the real place.

const LEFT := 56.0

var flow: GameFlow
var _page: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func clear() -> void:
	if _page:
		_page.queue_free()
		_page = null


# --- Building blocks -------------------------------------------------------------------

func _new_page(width: float) -> void:
	clear()
	_page = Control.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.02, 0.02, 0.025, 0.94), Color(0.02, 0.02, 0.025, 0.88), Color(0.02, 0.02, 0.025, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.72, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 128
	t.height = 4
	shade.texture = t
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(shade)
	shade.size = Vector2(Platform.safe_rect().position.x + width, get_viewport_rect().size.y)


func _put(c: Control, x: float, y: float) -> Control:
	_page.add_child(c)
	c.position = Platform.safe_rect().position + Vector2(LEFT + x, y)
	return c


func _text(content: String, size: int, x: float, y: float, color := Style.CREAM, display := false, width := 0.0) -> Label:
	var l := Style.text(content, size, color, display)
	if width > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size.x = width
	_put(l, x, y)
	return l


func _bottom(buttons: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	for b: Button in buttons:
		row.add_child(b)
	_page.add_child(row)
	var r := Platform.safe_rect()
	row.position = Vector2(r.position.x + LEFT, r.end.y - 92.0)


func _button(label: String, action: Callable, primary := false, size := 27) -> Button:
	return Style.button(label, func() -> void:
		flow.sound.play(&"tick")
		action.call(), primary, size)


func _small(label: String, action: Callable, on := false, width := 0.0) -> Button:
	var b := _button(label, action, on, 20)
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		var box: StyleBoxFlat = b.get_theme_stylebox(state)
		box.content_margin_left = 14
		box.content_margin_right = 14
		box.content_margin_top = 9
		box.content_margin_bottom = 9
	b.custom_minimum_size.x = width
	return b


## "Label   < value >"
func _stepper(label: String, value: String, y: float, change: Callable, x := 0.0) -> void:
	_text(label, 21, x, y + 9, Style.DIM)
	_put(_small("‹", func() -> void: change.call(-1), false, 46), x + 178, y)
	var l := _text(value, 21, x + 232, y + 9, Style.CREAM, true)
	l.custom_minimum_size.x = 190
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_put(_small("›", func() -> void: change.call(1), false, 46), x + 428, y)


func _swatches(label: String, selected: int, y: float, choose: Callable) -> void:
	_text(label, 21, 0, y + 9, Style.DIM)
	for i in Build.CLOTH_COLORS.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(33, 40)
		for state: StringName in [&"normal", &"hover", &"pressed"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Build.CLOTH_COLORS[i]
			box.set_border_width_all(3 if i == selected else 1)
			box.border_color = Style.GOLD if i == selected else Color(1, 1, 1, 0.22)
			box.set_corner_radius_all(2)
			b.add_theme_stylebox_override(state, box)
		b.pressed.connect(func() -> void:
			flow.sound.play(&"tick")
			choose.call(i))
		_put(b, 178 + i * 37, y)


func _stat_bars(stats: Array, x: float, y: float, step := 34.0) -> void:
	for i in 4:
		_text(Roster.STAT_NAMES[i], 20, x, y + i * step, Style.DIM)
		var back := ColorRect.new()
		back.color = Color(1, 1, 1, 0.10)
		back.size = Vector2(230, 9)
		_put(back, x + 140, y + i * step + 11)
		var bar := ColorRect.new()
		bar.color = Style.GOLD if stats[i] <= 10 else Style.RED.lightened(0.2)
		bar.size = Vector2(230.0 * minf(stats[i] / 12.0, 1.0), 9)
		_put(bar, x + 140, y + i * step + 11)


# --- Pages -------------------------------------------------------------------------------

func show_title() -> void:
	_new_page(760)
	_text("PHYSICS", 108, 0, 84, Style.CREAM, true)
	_text("FIGHTER", 108, 0, 182, Style.RED.lightened(0.12), true)
	_text("Il pugno va dove lo porti tu.", 25, 4, 318, Style.DIM)
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 12)
	var c := flow.career
	list.add_child(_button("Continua la carriera" if c.active else "Carriera", flow.open_career, true, 32))
	list.add_child(_button("Incontro libero", flow.open_free, false, 28))
	list.add_child(_button("Comandi", func() -> void: show_controls(show_title), false, 22))
	_put(list, 0, 392)


func show_controls(back: Callable) -> void:
	_new_page(980)
	_text("COMANDI", 60, 0, 46, Style.CREAM, true)
	var touch := Platform.show_touch_controls
	var rows := [
		["Pugno", "Tieni SX o DX e trascina: la mano ripete sullo schermo il movimento del dito" if touch else "Tieni il tasto sinistro o destro del mouse e muovi: la mano ripete il gesto"],
		["Altezza", "In alto la testa, dritto il petto, in basso l'addome: i colpi al corpo tolgono il fiato"],
		["Caricare", "Tira indietro e poi lancia: più carichi, più fa male. I colpetti a raffica valgono poco"],
		["Montante", "Porta la mano in basso, poi strappa verso l'alto e avanti: le anche spingono il pugno sotto il mento"],
		["Schivata", "Scorri nella metà destra, lontano dai pulsanti: indietro, giù, di lato" if touch else "Spazio insieme ad A, D, S o W"],
		["Guardia", "Tieni fermo il dito nella metà destra" if touch else "Tieni Maiusc"],
		["Contrattacco", "Schiva mentre l'altro carica: per un secondo colpisci molto più forte"],
		["Fiato", "La barra chiara: se si svuota i pugni diventano lenti e deboli"]]
	for i in rows.size():
		_text(rows[i][0], 23, 0, 138 + i * 56, Style.GOLD, true)
		_text(rows[i][1], 21, 170, 139 + i * 56, Style.CREAM, false, 640)
	_stepper("Sensibilità", "%d%%" % roundi(Tuning.arm_sensitivity * 100.0), 584, func(d: int) -> void:
		flow.set_sensitivity(Tuning.arm_sensitivity + d * 0.1)
		show_controls(back))
	_bottom([_button("Indietro", back)])


func show_fighters(title: String, selected: int, next_label: String, customise: bool) -> void:
	_new_page(860)
	_text(title, 23, 0, 30, Style.DIM)
	var e: Dictionary = Roster.FIGHTERS[selected]
	_text((e.name as String).to_upper(), 54, 0, 56, Style.CREAM, true)
	_text("“%s”   %s, %d kg" % [e.nick, Roster.CLASSES[e.weight], e.kg], 23, 2, 128, Style.GOLD)
	_stat_bars(e.stats, 0, 182)
	for w in 3:
		_text(Roster.CLASSES[w], 19, w * 208, 340, Style.DIM)
		var ids := Roster.of_class(w)
		for k in ids.size():
			var id := ids[k]
			_put(_small(Roster.FIGHTERS[id].name, func() -> void: flow.pick_fighter(id), id == selected, 196), w * 208, 372 + k * 54)
	var buttons := [_button("Indietro", flow.go_back)]
	if customise:
		buttons.append(_button("Aspetto", flow.open_outfit))
	buttons.append(_button(next_label, flow.go_next, true))
	_bottom(buttons)


func show_outfit(b: Build) -> void:
	_new_page(760)
	_text("ASPETTO", 48, 0, 26, Style.CREAM, true)
	var y := 104.0
	var step := 51.0
	_stepper("Sopra", Build.TOP_NAMES[b.top], y, func(d: int) -> void: flow.restyle("top", posmod(b.top + d, Build.TOPS.size())))
	if b.top > 0:
		y += step
		_swatches("Colore", b.top_color, y, func(i: int) -> void: flow.restyle("top_color", i))
	y += step
	_stepper("Sotto", Build.BOTTOM_NAMES[b.bottom], y, func(d: int) -> void: flow.restyle("bottom", posmod(b.bottom + d, 2)))
	y += step
	_swatches("Colore", b.bottom_color, y, func(i: int) -> void: flow.restyle("bottom_color", i))
	y += step
	_stepper("Mani", Build.HAND_NAMES[b.hands], y, func(d: int) -> void: flow.restyle("hands", posmod(b.hands + d, 3)))
	if Build.HANDS[b.hands] != &"nude":
		y += step
		_swatches("Colore guanti", b.glove_color, y, func(i: int) -> void: flow.restyle("glove_color", i))
	y += step
	_stepper("Piedi", "Nudi" if b.barefoot else "Scarpe", y, func(_d: int) -> void: flow.restyle("barefoot", not b.barefoot))
	y += step
	_stepper("Capelli", ["Rasati", "Corti", "Cresta", "All'indietro", "Ricci", "Calvo"][b.hair], y, func(d: int) -> void: flow.restyle("hair", posmod(b.hair + d, 6)))
	y += step
	_stepper("Barba", ["Nessuna", "Ispida", "Piena", "Baffi", "Pizzetto"][b.beard], y, func(d: int) -> void: flow.restyle("beard", posmod(b.beard + d, 5)))
	y += step
	_stepper("Tatuaggi", ["Nessuno", "Braccio", "Petto e braccia"][b.tattoo], y, func(d: int) -> void: flow.restyle("tattoo", posmod(b.tattoo + d, 3)))
	_bottom([_button("Fatto", flow.close_outfit, true)])


func show_setup() -> void:
	_new_page(720)
	_text("L'INCONTRO", 54, 0, 36, Style.CREAM, true)
	_stepper("Luogo", Arena.NAMES[flow.place], 140, func(d: int) -> void: flow.set_place(posmod(flow.place + d, Arena.IDS.size())))
	_text(Arena.BLURBS[flow.place], 18, 180, 192, Style.DIM, false, 300)
	_stepper("Durata", GameFlow.FORMATS[flow.format].name, 262, func(d: int) -> void:
		flow.format = posmod(flow.format + d, GameFlow.FORMATS.size())
		show_setup())
	_text(GameFlow.FORMATS[flow.format].text, 18, 180, 314, Style.DIM, false, 300)
	_stepper("Avversario", GameFlow.LEVELS[flow.difficulty].name, 384, func(d: int) -> void:
		flow.difficulty = posmod(flow.difficulty + d, GameFlow.LEVELS.size())
		show_setup())
	_stepper("Sangue", ["Spento", "Ridotto", "Pieno"][flow.gore], 446, func(d: int) -> void:
		flow.set_gore(posmod(flow.gore + d, 3))
		show_setup())
	_bottom([_button("Indietro", flow.go_back), _button("Combatti", flow.go_next, true, 32)])


func show_career() -> void:
	var c := flow.career
	_new_page(1010)
	_text((c.entry().name as String).to_upper(), 44, 0, 20, Style.CREAM, true)
	var place := "Campione" if c.rank == 0 else ("N. %d" % c.rank if c.rank < 11 else "Fuori classifica")
	_text("Pesi %s   %s   %d vinti (%d KO), %d persi%s" % [Roster.CLASSES[c.weight].to_lower(), place, c.wins, c.kos, c.losses,
		"   Cinture: %d" % c.belts.size() if c.belts.size() else ""], 20, 2, 78, Style.GOLD)
	# Ladder.
	for at in range(0, 11):
		var y := 116.0 + at * 42.0
		if at == c.rank:
			_text("%s   %s" % ["C" if at == 0 else str(at), c.entry().name], 20, 14, y + 8, Style.GOLD, true)
			continue
		var foe := c.opponent(at)
		var label := "%s   %s" % ["C" if at == 0 else str(at), foe.name]
		if c.can_challenge(at):
			var b := _small(label, func() -> void: flow.career_fight(at), at == c.rank - 1, 330)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size.y = 38
			_put(b, 0, y)
		else:
			_text(label, 20, 14, y + 8, Color(1, 1, 1, 0.34))
	# Training.
	_text("Allenamenti disponibili: %d" % c.points, 23, 372, 118, Style.CREAM if c.points else Style.DIM, true)
	for i in 4:
		var y := 160.0 + i * 74.0
		var t: Dictionary = Career.TRAININGS[i]
		var b := _small(t.name, func() -> void: flow.train(i), c.points > 0, 196)
		b.disabled = c.points <= 0
		_put(b, 372, y)
		_text(t.text, 17, 582, y - 2, Style.DIM)
		var back := ColorRect.new()
		back.color = Color(1, 1, 1, 0.10)
		back.size = Vector2(210, 10)
		_put(back, 582, y + 26)
		var bar := ColorRect.new()
		bar.color = Style.GOLD
		bar.size = Vector2(210.0 * c.stats[i] / 12.0, 10)
		_put(bar, 582, y + 26)
	if c.log.size():
		_text("\n".join(c.log.slice(0, 4)), 17, 372, 462, Style.DIM)
	var buttons := [_button("Menu", flow.show_title), _button("Aspetto", flow.open_outfit)]
	if c.can_move_up():
		buttons.append(_button("Sali ai pesi %s" % Roster.CLASSES[c.weight + 1].to_lower(), flow.career_move_up, true))
	elif c.rank > 0:
		var next := mini(c.rank - 1, 10)
		buttons.append(_button("Sfida %s" % c.opponent(next).name, func() -> void: flow.career_fight(next), true))
	buttons.append(_button("Nuova", func() -> void: show_restart()))
	_bottom(buttons)


func show_restart() -> void:
	_new_page(760)
	_text("RICOMINCIARE?", 60, 0, 120, Style.CREAM, true)
	_text("La carriera di %s verrà cancellata per sempre." % flow.career.entry().name, 24, 0, 210, Style.DIM, false, 520)
	_bottom([_button("No, continua", flow.open_career, true), _button("Ricomincia", flow.career_restart)])


func show_result(won: bool, how: String, detail: String, rules: FightRules, buttons: Array) -> void:
	_new_page(780)
	_text("VITTORIA" if won else "SCONFITTA", 92, 0, 50, Style.GOLD if won else Style.RED.lightened(0.15), true)
	_text(how, 29, 2, 170, Style.CREAM, true)
	_text(detail, 22, 2, 216, Style.DIM, false, 560)
	var rows := [["Colpi a segno", rules.landed], ["Serie più lunga", rules.best_combo], ["Schivate perfette", rules.perfects]]
	for i in rows.size():
		var y := 322.0 + i * 46.0
		_text(str(rows[i][1][0]), 32, 0, y - 4, Style.GOLD, true)
		_text(rows[i][0], 23, 86, y + 2)
		_text(str(rows[i][1][1]), 32, 330, y - 4, Style.DIM, true)
	_text("Tu", 18, 0, 290, Style.DIM)
	_text("Lui", 18, 330, 290, Style.DIM)
	_bottom(buttons)


func show_pause() -> void:
	_new_page(640)
	_text("PAUSA", 84, 0, 80, Style.CREAM, true)
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 14)
	list.add_child(_button("Riprendi", flow.toggle_pause, true, 32))
	list.add_child(_button("Comandi", func() -> void: show_controls(show_pause)))
	list.add_child(_button("Abbandona", flow.give_up))
	_put(list, 0, 236)
