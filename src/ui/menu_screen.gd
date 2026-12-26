class_name MenuScreen
extends Control
## Every page outside the ring. Pages float over the live scene, so what is chosen is
## always visible on the real fighter in the real place.

const LEFT := 56.0
const PANEL := 660.0             ## Menu width on the pages that show the whole figure.
const TABS: Array[String] = ["Testa", "Sopra", "Sotto", "Mani", "Extra"]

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


## A titled group of choices, wrapped in columns. Returns where the next group starts.
func _chips(label: String, names: Array, selected: int, y: float, columns: int, choose: Callable) -> float:
	_text(label, 18, 0, y, Style.DIM)
	var width := (PANEL - LEFT - 34.0 - (columns - 1) * 8.0) / columns
	for i in names.size():
		var b := _small(names[i], func() -> void: choose.call(i), i == selected, width)
		b.custom_minimum_size.y = 46
		b.clip_text = true
		_put(b, (i % columns) * (width + 8.0), y + 28 + (i / columns) * 54.0)
	return y + 28 + ceilf(names.size() / float(columns)) * 54.0 + 14


func _palette(label: String, colors: Array[Color], selected: int, y: float, choose: Callable) -> float:
	_text(label, 18, 0, y, Style.DIM)
	var step := minf((PANEL - LEFT - 34.0) / colors.size(), 56.0)
	for i in colors.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(step - 7.0, 42)
		for state: StringName in [&"normal", &"hover", &"pressed"]:
			var box := StyleBoxFlat.new()
			box.bg_color = colors[i]
			box.set_border_width_all(4 if i == selected else 1)
			box.border_color = Style.GOLD if i == selected else Color(1, 1, 1, 0.22)
			box.set_corner_radius_all(3)
			b.add_theme_stylebox_override(state, box)
		b.pressed.connect(func() -> void:
			flow.sound.play(&"tick")
			choose.call(i))
		_put(b, i * step, y + 28)
	return y + 28 + 42 + 16


## The free part of the screen: dragging there turns the figure.
func _turntable() -> void:
	var c := Control.new()
	_page.add_child(c)
	var left := Platform.safe_rect().position.x + PANEL
	c.position = Vector2(left, 0)
	c.size = Vector2(get_viewport_rect().size.x - left, get_viewport_rect().size.y)
	c.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			flow.turn_figure(e.relative.x))
	var hint := Style.text("Trascina per girarlo", 17, Style.DIM)
	c.add_child(hint)
	hint.size.x = c.size.x
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position.y = 24.0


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
	if OS.has_feature("web"):
		_text("versione %s" % JavaScriptBridge.eval("window.PF_BUILD || ''"), 17, 4, 668, Style.DIM)
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 12)
	var c := flow.career
	list.add_child(_button("Continua la carriera" if c.active else "Carriera", flow.open_career, true, 32))
	var fights := HBoxContainer.new()
	fights.add_theme_constant_override(&"separation", 12)
	fights.add_child(_button("Incontro libero", flow.open_free, false, 26))
	fights.add_child(_button("Colosseo", flow.open_colosseum, false, 26))
	list.add_child(fights)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	row.add_child(_button("Comandi", func() -> void: show_controls(show_title), false, 22))
	row.add_child(_button("Impostazioni", func() -> void: show_settings(show_title), false, 22))
	list.add_child(row)
	_put(list, 0, 392)


func show_controls(back: Callable) -> void:
	_new_page(980)
	_text("COMANDI", 60, 0, 46, Style.CREAM, true)
	var touch := Platform.show_touch_controls
	var rows := [
		["Pugno", "Tieni SX o DX e trascina: la mano segue il dito" if touch else "Tieni %s o %s e muovi il mouse" % [DesktopInput.label_of(&"arm_left").to_lower(), DesktopInput.label_of(&"arm_right").to_lower()]],
		["Caricare", "Tira indietro, poi lancia: più carichi, più fa male"],
		["Montante", "Mano in basso, poi strappa in alto e avanti"],
		["Addome", "Colpisci in basso: toglie il fiato e passa la guardia"],
		["Calci", "Tocca il tasto sopra la levetta: SX e DX diventano gambe" if touch else "%s: il mouse passa dalle braccia alle gambe" % DesktopInput.label_of(&"switch")],
		["Schivata", "Scorri a destra dello schermo: indietro, giù, di lato" if touch else "%s insieme a una direzione" % DesktopInput.label_of(&"dodge")],
		["Guardia", "Tieni fermo il dito a destra, fuori dai pulsanti" if touch else "Tieni %s" % DesktopInput.label_of(&"guard")],
		["Contrattacco", "Schiva: quando leggi ORA! colpisci, fa più male"],
		["Fiato", "Barra chiara: se è vuota i pugni sono deboli"]]
	for i in rows.size():
		_text(rows[i][0], 23, 0, 128 + i * 52, Style.GOLD, true)
		_text(rows[i][1], 21, 170, 129 + i * 52, Style.CREAM, false, 640)
	_bottom([_button("Indietro", back)])


# --- Settings ----------------------------------------------------------------------------

var _settings_tab := 0
var _waiting: StringName = &""        ## Action whose new key is being asked for.
var _settings_back: Callable


func show_settings(back: Callable) -> void:
	_settings_back = back
	_waiting = &""
	_new_page(800)
	_text("IMPOSTAZIONI", 46, 0, 26, Style.CREAM, true)
	var tabs := ["Audio", "Gioco"] if Platform.show_touch_controls else ["Audio", "Gioco", "Tasti"]
	for i in tabs.size():
		_put(_small(tabs[i], func() -> void:
			_settings_tab = i
			show_settings(back), i == _settings_tab, 150), i * 158, 104)
	match tabs[mini(_settings_tab, tabs.size() - 1)]:
		"Audio":
			var names := ["Volume generale", "Effetti sonori", "Musica"]
			for i in 3:
				_slider(names[i], SoundKit.levels[i], 0.0, 1.0, 0.05, 206.0 + i * 88.0, func(v: float) -> void: SoundKit.set_level(i, v),
					func() -> void: flow.sound.play(&"head", 0.8) if i < 2 else null)
		"Gioco":
			_slider("Sensibilità", Tuning.arm_sensitivity, 0.5, 2.0, 0.05, 206.0, func(v: float) -> void: Tuning.set_param(&"arm_sensitivity", v))
			_text("Più alta: basta un movimento più corto per lo stesso pugno.", 18, 0, 268, Style.DIM)
			_stepper("Sangue", ["Spento", "Ridotto", "Pieno"][flow.gore], 322, func(d: int) -> void:
				flow.set_gore(posmod(flow.gore + d, 3))
				show_settings(back))
		"Tasti":
			var k := 0
			for action: StringName in DesktopInput.DEFAULTS:
				var x := (k % 2) * 350.0
				var y := 176.0 + (k / 2) * 74.0
				_text(DesktopInput.LABELS[action], 18, x, y, Style.DIM)
				var b := _small(DesktopInput.label_of(action), func() -> void: pass, false, 320)
				b.custom_minimum_size.y = 42
				b.pressed.connect(func() -> void:
					if _waiting == &"":
						b.text = "Premi un tasto…"
						_ask.call_deferred(action))
				_put(b, x, y + 23)
				k += 1
			_text("Clicca un comando, poi premi il tasto o il pulsante del mouse. Esc annulla.", 18, 0, 544, Style.GOLD)
	var buttons := [_button("Fatto", func() -> void:
		flow.save_settings()
		back.call(), true)]
	if tabs[mini(_settings_tab, tabs.size() - 1)] == "Tasti":
		buttons.append(_button("Ripristina", func() -> void:
			DesktopInput.bindings = DesktopInput.DEFAULTS.duplicate()
			DesktopInput.apply()
			show_settings(back)))
	_bottom(buttons)


func _ask(action: StringName) -> void:
	_waiting = action


func _input(event: InputEvent) -> void:
	if _waiting == &"" or not (event is InputEventKey or event is InputEventMouseButton) or not event.is_pressed() or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	var code := DesktopInput.code_of(event)
	if code != KEY_ESCAPE and code != 0 and not code in [-MOUSE_BUTTON_WHEEL_UP, -MOUSE_BUTTON_WHEEL_DOWN]:
		DesktopInput.bind(_waiting, code)
		flow.save_settings()
	show_settings(_settings_back)


func _slider(label: String, value: float, from: float, to: float, step: float, y: float, change: Callable, done := Callable()) -> void:
	_text(label, 23, 0, y, Style.CREAM, true)
	var shown := _text("%d%%" % roundi(value * 100.0), 23, 560, y, Style.GOLD, true)
	var s := HSlider.new()
	s.min_value = from
	s.max_value = to
	s.step = step
	s.value = value
	s.focus_mode = Control.FOCUS_NONE
	s.custom_minimum_size = Vector2(640, 40)
	for part: Array in [[&"slider", Color(1, 1, 1, 0.16)], [&"grabber_area", Style.GOLD], [&"grabber_area_highlight", Style.GOLD]]:
		var box := StyleBoxFlat.new()
		box.bg_color = part[1]
		box.set_corner_radius_all(5)
		box.content_margin_top = 5
		box.content_margin_bottom = 5
		s.add_theme_stylebox_override(part[0], box)
	var knob := _knob()
	for icon: StringName in [&"grabber", &"grabber_highlight", &"grabber_disabled"]:
		s.add_theme_icon_override(icon, knob)
	s.value_changed.connect(func(v: float) -> void:
		shown.text = "%d%%" % roundi(v * 100.0)
		change.call(v))
	s.drag_ended.connect(func(_changed: bool) -> void:
		if done.is_valid():
			done.call()
		flow.save_settings())
	_put(s, 0, y + 28)


static var _knob_texture: ImageTexture

static func _knob() -> ImageTexture:
	if _knob_texture == null:
		var img := Image.create(34, 34, false, Image.FORMAT_RGBA8)
		for y in 34:
			for x in 34:
				var k := clampf(16.5 - Vector2(x - 16.5, y - 16.5).length(), 0.0, 1.0)
				img.set_pixel(x, y, Color(Style.CREAM, k))
		_knob_texture = ImageTexture.create_from_image(img)
	return _knob_texture


func show_fighters(title: String, selected: int, next_label: String, customise: bool) -> void:
	_new_page(PANEL)
	_turntable()
	_text(title, 21, 0, 24, Style.DIM)
	var e: Dictionary = Roster.FIGHTERS[selected]
	_text((e.name as String).to_upper(), 50, 0, 48, Style.CREAM, true)
	_text("“%s”   %d kg" % [e.nick, e.kg], 21, 2, 114, Style.GOLD)
	_stat_bars(e.stats, 0, 156, 31.0)
	# One weight class at a time.
	var weight: int = e.weight
	for w in 3:
		var tab := _small(Roster.CLASSES[w], func() -> void: flow.pick_fighter(Roster.of_class(w)[0]), w == weight, 184)
		_put(tab, w * 192, 298)
	var ids := Roster.of_class(weight)
	for k in ids.size():
		var id := ids[k]
		var b := _small(Roster.FIGHTERS[id].name, func() -> void: flow.pick_fighter(id), id == selected, 280)
		b.custom_minimum_size.y = 48
		_put(b, (k % 2) * 288, 364 + (k / 2) * 56)
	var buttons := [_button("Indietro", flow.go_back)]
	if customise:
		buttons.append(_button("Aspetto", flow.open_outfit))
	buttons.append(_button(next_label, flow.go_next, true))
	_bottom(buttons)


func show_outfit(b: Build) -> void:
	_new_page(PANEL)
	_turntable()
	_text("ASPETTO", 42, 0, 18, Style.CREAM, true)
	for i in TABS.size():
		_put(_small(TABS[i], func() -> void: flow.show_outfit_tab(i), i == flow.outfit_tab, 108), i * 115, 82)
	var set_key := func(key: String) -> Callable: return func(i: int) -> void: flow.restyle(key, i)
	var y := 152.0
	match TABS[flow.outfit_tab]:
		"Testa":
			y = _chips("Capelli", Build.HAIR_NAMES, b.hair, y, 5, set_key.call("hair"))
			y = _palette("Colore", Build.HAIR_COLORS, b.hair_color, y, set_key.call("hair_color"))
			y = _chips("Barba", Build.BEARD_NAMES, b.beard, y, 5, set_key.call("beard"))
			_palette("Pelle", Build.SKINS, b.skin, y, set_key.call("skin"))
		"Sopra":
			var allowed := b.wardrobe()
			var names := allowed.map(func(i: int) -> String: return Build.TOP_NAMES[i])
			y = _chips("Cosa indossa", names, allowed.find(b.top), y, 3, func(i: int) -> void: flow.restyle("top", allowed[i]))
			if b.top > 0:
				y = _palette("Colore", Build.CLOTH_COLORS, b.top_color, y, set_key.call("top_color"))
			if b.top > 1 and Build.TOPS[b.top] != &"felpa":
				_palette("Dettagli", Build.CLOTH_COLORS, b.top_accent, y, set_key.call("top_accent"))
		"Sotto":
			y = _chips("Cosa indossa", Build.BOTTOM_NAMES, b.bottom, y, 3, set_key.call("bottom"))
			y = _palette("Colore", Build.CLOTH_COLORS, b.bottom_color, y, set_key.call("bottom_color"))
			y = _chips("Piedi", ["Nudi", "Scarpe"], 0 if b.barefoot else 1, y, 3, func(i: int) -> void: flow.restyle("barefoot", i == 0))
			if not b.barefoot:
				_palette("Colore scarpe", Build.CLOTH_COLORS, b.shoes, y, set_key.call("shoes"))
			else:
				_palette("Fusciacca (tocca di nuovo per toglierla)", Build.CLOTH_COLORS, b.sash, y, func(i: int) -> void: flow.restyle("sash", -1 if i == b.sash else i))
		"Mani":
			y = _chips("Con cosa colpisce", Build.HAND_NAMES, b.hands, y, 2, set_key.call("hands"))
			if Build.HANDS[b.hands] != &"nude":
				y = _palette("Colore", Build.CLOTH_COLORS, b.glove_color, y, set_key.call("glove_color"))
			_text(["Più ammortizzati: stordiscono, tagliano poco.", "Equilibrati.", "Tagliano di più, stordiscono meno.", "Più secche dei guantini, tagliano un po' di più."][b.hands], 19, 0, y + 4, Style.GOLD, false, 520)
		"Extra":
			y = _chips("Tatuaggi", Build.TATTOO_NAMES, b.tattoo, y, 2, set_key.call("tattoo"))
			if b.tattoo > 0 and b.long_sleeves():
				_text("Coperto dalle maniche lunghe.", 18, 0, y - 6, Style.GOLD)
				y += 26
			y = _toggles("Accessori", [["Occhiali", "glasses", b.glasses], ["Catenina", "chain", b.chain], ["Orecchini", "studs", b.studs]], y)
	_bottom([_button("Fatto", flow.close_outfit, true)])


func _toggles(label: String, items: Array, y: float) -> float:
	_text(label, 18, 0, y, Style.DIM)
	for i in items.size():
		var b := _small(items[i][0], func() -> void: flow.restyle(items[i][1], not items[i][2]), items[i][2], 180)
		b.custom_minimum_size.y = 46
		_put(b, i * 188, y + 28)
	return y + 88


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


func show_colosseum() -> void:
	_new_page(PANEL)
	_turntable()
	_text("COLOSSEO", 58, 0, 22, Style.CREAM, true)
	_text("Spada con DX, scudo con SX. Prima versione.", 20, 2, 96, Style.DIM)
	for i in Gladiators.FOES.size():
		var foe := Gladiators.FOES[i]
		var open := i <= flow.arena_wins
		var b := _small("%s, %s%s" % [foe.name, foe.nick, "   (battuto)" if i < flow.arena_wins else ("" if open else "   (chiuso)")], func() -> void: flow.pick_gladiator(i), i == flow.arena_foe, 480)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = not open
		b.custom_minimum_size.y = 50
		_put(b, 0, 140 + i * 58)
	_text(Gladiators.FOES[flow.arena_foe].text, 22, 0, 384, Style.GOLD, false, 520)
	_text("L'armatura para finché non si rompe. Una ferita profonda, poi un fendente carico e pulito nello stesso braccio: solo così lo perde.", 19, 0, 462, Style.DIM, false, 520)
	_bottom([_button("Menu", flow.show_title), _button("Combatti", flow.colosseum_fight, true, 32)])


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
	list.add_child(_button("Impostazioni", func() -> void: show_settings(show_pause)))
	list.add_child(_button("Comandi", func() -> void: show_controls(show_pause)))
	list.add_child(_button("Abbandona", flow.give_up))
	_put(list, 0, 236)
