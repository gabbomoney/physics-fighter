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


## Big display words are drawn in the lettering of the game, everything else is plain text.
func _title(content: String, tall: float, x: float, y: float, color := Style.CREAM, room := 0.0) -> void:
	_put(Slab.heading(content.to_upper(), tall, color, room), x, y)


func _text(content: String, size: int, x: float, y: float, color := Style.CREAM, display := false, width := 0.0) -> Label:
	if display and size >= 40:
		_title(content, size * 0.74, x, y + size * 0.26, color)
		return null
	var l := Style.text(content, size, color, display)
	if width > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size.x = width
	_put(l, x, y)
	return l


func _bottom(buttons: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 22)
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
	var b := _button(label, action, false, 20)
	if on:
		for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"]:
			b.add_theme_color_override(state, Style.INK)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var box: StyleBoxFlat = b.get_theme_stylebox(state)
		box.skew = Vector2(0.16, 0)
		if on:
			box.bg_color = Style.CREAM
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
		for state: StringName in [&"normal", &"hover", &"pressed"]:
			b.get_theme_stylebox(state).content_margin_left = 6
			b.get_theme_stylebox(state).content_margin_right = 6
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
func _turntable(where := Rect2()) -> void:
	var c := Control.new()
	_page.add_child(c)
	var left := Platform.safe_rect().position.x + PANEL
	c.position = Vector2(left, 0)
	c.size = Vector2(get_viewport_rect().size.x - left, get_viewport_rect().size.y)
	if where.has_area():
		c.position = Platform.safe_rect().position + Vector2(LEFT, 0) + where.position
		c.size = where.size
	c.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			flow.turn_figure(e.relative.x))
	if where.has_area():
		return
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
	_title("PHYSICS", 88, 6, 50)
	_title("FIGHTER", 88, 0, 154, Style.RED.lightened(0.10))
	var c := flow.career
	var story := flow.story
	var bars := [["CARRIERA", "%s, %s" % [(c.entry().name as String).get_slice(" ", 0), "campione" if c.rank == 0 else ("fuori classifica" if c.rank > 10 else c.place_name().to_lower())] if c.active else "Parti dal basso", flow.open_careers, 98.0, 44.0],
		["COLOSSEO", "%s, %s" % ["Sopravvivi", "record %d" % story.best if story.best else "a mani nude"], flow.open_colosseum, 84.0, 36.0],
		["INCONTRO", "Subito, contro chi vuoi", flow.open_free, 84.0, 36.0]]
	var y := 278.0
	for i in 3:
		var tall: float = bars[i][3]
		var b := _slab(Vector2(590, tall), bars[i][2], -8.0 * i, y)
		if i == 0:
			b.fill = Style.RED
		b.title = bars[i][0]
		b.title_size = bars[i][4]
		b.title_at = Vector2(42, (tall - b.title_size) * 0.5)
		b.put(bars[i][1], 18, Vector2(352, tall * 0.5 - 13.0), Style.CREAM if i == 0 else Style.DIM, false, 204, HORIZONTAL_ALIGNMENT_RIGHT, TextServer.AUTOWRAP_OFF)
		y += tall + 18.0
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 22)
	row.add_child(_small("Comandi", func() -> void: show_controls(show_title), false, 150))
	row.add_child(_small("Impostazioni", func() -> void: show_settings(show_title), false, 190))
	_put(row, -14, 612)
	if OS.has_feature("web"):
		_text("versione %s" % JavaScriptBridge.eval("window.PF_BUILD || ''"), 17, 400, 624, Style.DIM)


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
		["Schivata", "Scorri a destra: indietro, giù, di lato. Al muro, verso di lui" if touch else "%s e una direzione. Al muro, verso di lui" % DesktopInput.label_of(&"dodge")],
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
			_palette("Pelle", Build.SKINS.slice(0, Build.SKINS_TO_CHOOSE), b.skin, y, set_key.call("skin"))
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


## A slanted plate placed on the page. With an action it clicks.
func _slab(size_px: Vector2, action: Callable, x: float, y: float) -> Slab:
	var s := Slab.make(size_px, func() -> void:
		flow.sound.play(&"tick")
		action.call()) if action.is_valid() else Slab.make(size_px)
	_put(s, x, y)
	return s


## Width of the page to the right of the left margin, and its height.
func _room() -> Vector2:
	var r := Platform.safe_rect()
	return Vector2(r.size.x - LEFT, r.size.y)


## The strip with the rooms of a place.
func _tabs(names: Array, selected: int, choose: Callable) -> void:
	var room := _room()
	var strip := ColorRect.new()
	strip.color = Color(0.03, 0.03, 0.035, 0.94)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(strip)
	var top := Platform.safe_rect().position.y + room.y - 80.0
	strip.position = Vector2(0, top)
	strip.size = Vector2(get_viewport_rect().size.x, get_viewport_rect().size.y - top)
	var back := _slab(Vector2(96, 56), flow.leave_hub, -26, room.y - 68.0)
	back.pen = 0.0
	back.fill = Color(1, 1, 1, 0.08)
	back.put("‹", 34, Vector2(38, 2))
	var width := (room.x - 26.0 - 84.0) / names.size()
	for i in names.size():
		var on := i == selected
		var b := _slab(Vector2(width - 10.0, 56), func() -> void: choose.call(i), 80 + i * width, room.y - 68.0)
		b.pen = 0.0
		b.lean = 16.0
		b.fill = Style.CREAM if on else Color(1, 1, 1, 0.03)
		b.put(names[i], 23, Vector2(0, 12), Style.INK if on else Style.DIM, true, width - 10.0, HORIZONTAL_ALIGNMENT_CENTER, TextServer.AUTOWRAP_OFF)


static func _count(n: int, one: String, many: String) -> String:
	return "%d %s" % [n, one if n == 1 else many]


## Darkness at both sides, so that words can be read in front of any place.
func _side_shades(both := true) -> void:
	var view := get_viewport_rect().size
	for right in (2 if both else 1):
		var g := Gradient.new()
		var dark := Color(0.02, 0.02, 0.025, 0.86)
		g.colors = PackedColorArray([dark, Color(dark, 0.62), Color(dark, 0.0)])
		g.offsets = PackedFloat32Array([0.0, 0.60, 1.0])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 128
		t.height = 4
		var shade := TextureRect.new()
		shade.texture = t
		shade.stretch_mode = TextureRect.STRETCH_SCALE
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.flip_h = right == 1
		_page.add_child(shade)
		shade.size = Vector2(610.0, view.y)
		shade.position.x = view.x - 610.0 if right else 0.0


func _saved_note(x: float, y: float) -> void:
	if SaveStore.last_saved != "":
		_text("Salvato alle %s" % SaveStore.last_saved, 17, x, y, Style.DIM)


func _bar(x: float, y: float, width: float, amount: float, color := Style.GOLD) -> void:
	for part: Array in [[width, Color(1, 1, 1, 0.13)], [width * clampf(amount, 0.0, 1.0), color]]:
		var b := ColorRect.new()
		b.color = part[1]
		b.size = Vector2(part[0], 9)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_put(b, x, y)


# --- Careers ----------------------------------------------------------------------------------

func show_careers() -> void:
	_new_page(200)
	var veil := ColorRect.new()
	veil.color = Color(0.03, 0.03, 0.04, 0.90)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(veil)
	veil.size = get_viewport_rect().size
	var room := _room()
	_title("CARRIERE", 54, 0, 34)
	_text("Si salvano da sole a ogni passo", 21, 430, 56, Style.DIM)
	var gap := 26.0
	var width := (room.x - 40.0 - gap * 3.0) / 4.0
	var tall := room.y - 250.0
	for i in Career.SLOTS:
		var c := flow.careers[i]
		var card := _slab(Vector2(width, tall), func() -> void: flow.pick_slot(i), i * (width + gap) - 6.0, 120)
		card.lean = 34.0
		if i == flow.career_slot:
			card.line = Style.GOLD
			card.pen = 6.0
		if not c.active:
			card.title = "NUOVA"
			card.title_size = 40.0
			card.title_at = Vector2(-1, tall * 0.40)
			card.put("Scegli chi portare in cima", 19, Vector2(10, tall * 0.40 + 58.0), Style.DIM, false, width - 30.0, HORIZONTAL_ALIGNMENT_CENTER)
			continue
		card.picture = flow.portraits.get(flow.portrait_key(c))
		card.title = (c.entry().name as String).to_upper()
		card.title_size = 34.0
		card.title_at = Vector2(24, tall - 126.0)
		card.put(c.place_name(), 18, Vector2(20, tall - 80.0), Style.GOLD, true)
		card.put("%s (%d KO), %s" % [_count(c.wins, "vinto", "vinti"), c.kos, _count(c.losses, "perso", "persi")], 18, Vector2(16, tall - 48.0), Style.CREAM)
	var chosen := flow.career
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 22)
	row.add_child(_button("Indietro", flow.show_title, false, 23))
	if chosen.active:
		row.add_child(_button("Codice", func() -> void: show_code("career"), false, 23))
		row.add_child(_button("Cancella", show_restart, false, 23))
	else:
		row.add_child(_button("Ho un codice", flow.ask_code, false, 23))
	_put(row, -4, room.y - 100.0)
	var go := _slab(Vector2(330, 82), flow.continue_career, room.x - 366.0, room.y - 108.0)
	go.fill = Style.RED
	go.title = "CONTINUA" if chosen.active else "INIZIA"


## Portraits arrive one at a time: the cards are drawn again when they do.
func refresh_careers() -> void:
	if flow.page == GameFlow.Page.CAREERS:
		show_careers()


func show_restart() -> void:
	_new_page(820)
	_title("CANCELLARE?", 50, 0, 120)
	_text("La carriera di %s sparirà per sempre. Se pensi di volerla riprendere, copia prima il suo codice." % flow.career.entry().name, 24, 0, 210, Style.DIM, false, 560)
	_bottom([_button("No, tienila", flow.open_careers, true), _button("Codice", func() -> void: show_code("career")), _button("Cancella", flow.erase_career)])


func show_code(kind: String) -> void:
	var back := flow.open_careers if kind == "career" else flow.open_colosseum
	_new_page(980)
	_title("CODICE DI RECUPERO", 42, 0, 60)
	_text("È la tua partita intera in una riga di testo. Copialo e tienilo in una nota o mandatelo in chat: se cambi telefono o cancelli i dati, con quello riprendi da qui.", 22, 0, 134, Style.DIM, false, 720)
	var code := flow.make_code(kind)
	var box := _slab(Vector2(760, 190), Callable(), -10, 262)
	box.put(code.left(330) + "…" if code.length() > 330 else code, 17, Vector2(34, 18), Style.GOLD, false, 690, HORIZONTAL_ALIGNMENT_LEFT, TextServer.AUTOWRAP_ARBITRARY)
	_bottom([_button("Copia", func() -> void:
		var ok := flow.copy_code(code)
		_text("Copiato." if ok else "Copia non riuscita.", 22, 0, 478, Style.GOLD, true), true), _button("Ho un codice", flow.ask_code), _button("Indietro", back)])


func show_message(title: String, words: String, back: Callable) -> void:
	_new_page(820)
	_title(title, 50, 0, 120)
	_text(words, 24, 0, 210, Style.DIM, false, 560)
	_bottom([_button("Va bene", back, true)])


# --- The gym ---------------------------------------------------------------------------------------

const ICONS: Array[StringName] = [&"sacco", &"corda", &"corsa", &"pesi"]

func show_career() -> void:
	_new_page(0.1)
	_side_shades()
	var c := flow.career
	var room := _room()
	_turntable(Rect2(470, 0, room.x - 940.0, room.y - 90.0))
	_title(c.entry().name, 46, 0, 28, Style.CREAM, 460)
	_text("%s, %s, %d KO" % [c.place_name(), _count(c.wins, "vinto", "vinti"), c.kos], 21, 2, 86, Style.GOLD, true)
	match flow.hub_tab:
		0: _gym(c, room)
		1: _ladder(c, room)
		3: _trophies(c, room)
	_tabs(["Palestra", "Classifica", "Spogliatoio", "Trofei"], flow.hub_tab, flow.open_hub_tab)


func _gym(c: Career, room: Vector2) -> void:
	if c.can_move_up():
		var card := _slab(Vector2(470, 200), Callable(), -10, 136)
		card.put("LA CINTURA È TUA", 18, Vector2(56, 18), Style.DIM, true)
		card.put("Puoi restare campione, oppure salire tra i pesi %s e ricominciare dal basso contro gente più grossa." % Roster.CLASSES[c.weight + 1].to_lower(), 21, Vector2(48, 52), Style.CREAM, false, 390)
		var up := _slab(Vector2(440, 88), flow.career_move_up, -22, 362)
		up.fill = Style.RED
		up.title = "SALI DI PESO"
	elif c.rank > 0:
		var next := mini(c.rank - 1, 10)
		var foe := c.opponent(next)
		var card := _slab(Vector2(470, 232), Callable(), -10, 136)
		card.lean = 30.0
		card.put("PROSSIMO INCONTRO" if next > 0 else "PER LA CINTURA", 18, Vector2(50, 16), Style.DIM, true)
		card.title = (foe.name as String).to_upper()
		card.title_size = 34.0
		card.title_at = Vector2(46, 48)
		var who := Temper.of(foe.temper)
		card.put(who.name, 21, Vector2(42, 92), Style.GOLD, true)
		card.put(who.text, 19, Vector2(38, 122), Style.CREAM, false, 400)
		var past := c.history(foe.name)
		if past[0] + past[1] > 0:
			card.put("Rivale: contro di lui %s e %s." % [_count(past[0], "vinto", "vinti"), _count(past[1], "perso", "persi")], 20, Vector2(24, 188), Color("e0857c"), false, 400)
		var go := _slab(Vector2(440, 92), func() -> void: flow.career_fight(next), -22, 392)
		go.fill = Style.RED
		go.title = "COMBATTI"
		go.title_size = 42.0
	else:
		var foe := c.opponent(-1)
		var card := _slab(Vector2(470, 232), Callable(), -10, 136)
		card.lean = 30.0
		card.put("DIFENDI LA CINTURA" + (" (%d)" % c.defences if c.defences else ""), 18, Vector2(50, 16), Style.DIM, true)
		card.title = (foe.name as String).to_upper()
		card.title_size = 34.0
		card.title_at = Vector2(46, 48)
		card.put(Temper.of(foe.temper).name, 21, Vector2(42, 92), Style.GOLD, true)
		card.put(Temper.of(foe.temper).text, 19, Vector2(38, 122), Style.CREAM, false, 400)
		var go := _slab(Vector2(440, 92), func() -> void: flow.career_fight(-1), -22, 392)
		go.fill = Style.RED
		go.title = "COMBATTI"
		go.title_size = 42.0
	# The body, in one line, and the shirt.
	_text(c.physique_name(), 21, 0, 500, Style.CREAM, true)
	_text("Grasso %d%%" % c.body_fat(), 18, 172, 528, Style.DIM)
	_bar(0, 538, 155, c.physique())
	if not c.build().dressed:
		_put(_small("Maglia su" if c.outfit.get("top", 0) == 0 else "Maglia via", flow.toggle_shirt, false, 150), 290, 500)
	var x := room.x - 440.0
	_text("%d allenament%s" % [c.points, "o" if c.points == 1 else "i"] if c.points else "Allenamenti finiti: combatti", 23, x + 30, 40, Style.GOLD if c.points else Style.DIM, true)
	for i in 4:
		var t: Dictionary = Career.TRAININGS[i]
		var full: bool = c.stats[i] >= Career.TOP_STAT
		var y := 84 + i * 114.0
		var b := _slab(Vector2(318, 96), func() -> void: flow.train(i), x - i * 6.0, y)
		b.disabled = c.points <= 0 or full
		b.icon = ICONS[i]
		b.put(t.name, 22, Vector2(98, 10), Color(Style.CREAM, 0.5 if b.disabled else 1.0), true)
		b.put("%s %d%s" % [t.text, c.stats[i], "" if c.best[i] == 0 else ", record %d" % c.best[i]], 17, Vector2(95, 40), Style.DIM)
		_bar(x - i * 6.0 + 96, y + 72, 190, 1.0 if full else c.xp[i] / 100.0, Color(Style.GOLD, 0.5 if b.disabled else 1.0))
		var fast := _slab(Vector2(92, 96), func() -> void: flow.train_quickly(i), x - i * 6.0 + 318, y)
		fast.disabled = b.disabled
		fast.pen = 2.0
		fast.put("Alla\nsvelta", 17, Vector2(4, 22), Color(Style.DIM, 0.5 if b.disabled else 1.0), false, 80, HORIZONTAL_ALIGNMENT_CENTER)


func _ladder(c: Career, room: Vector2) -> void:
	var tall := minf((room.y - 220.0) / 11.0, 46.0)
	for at in 11:
		var y := 124.0 + at * tall
		var mark := "C" if at == 0 else str(at)
		if at == c.rank:
			var me := _slab(Vector2(430, tall - 5.0), Callable(), -8, y)
			me.lean = 12.0
			me.pen = 0.0
			me.fill = Style.GOLD
			me.put("%s    %s" % [mark, c.entry().name], 20, Vector2(26, tall * 0.5 - 17.0), Style.INK, true)
			continue
		var open := c.can_challenge(at)
		var b := _slab(Vector2(430, tall - 5.0), (func() -> void: flow.career_fight(at)) if open else Callable(), -8, y)
		b.lean = 12.0
		b.pen = 2.0 if open else 0.0
		b.fill = Color(0.085, 0.08, 0.085, 0.92 if open else 0.55)
		b.put("%s    %s" % [mark, c.opponent(at).name], 20, Vector2(26, tall * 0.5 - 17.0), Style.CREAM if open else Color(1, 1, 1, 0.38), open)
		if open:
			b.put("Sfida", 18, Vector2(346, tall * 0.5 - 16.0), Style.RED.lightened(0.35), true)
	var x := room.x - 400.0
	_text("Puoi sfidare chi sta fino a tre posti sopra di te. Più in alto miri, più impari se vinci.", 20, x, 60, Style.DIM, false, 350)
	_text("Ultimi incontri", 23, x, 176, Style.CREAM, true)
	_text("\n".join(c.log) if c.log.size() else "Ancora nessuno.", 20, x, 212, Style.DIM)


func _trophies(c: Career, room: Vector2) -> void:
	for w in 3:
		var won: bool = w in c.belts
		var b := _slab(Vector2(430, 88), Callable(), -8 - w * 5.0, 136 + w * 108.0)
		b.fill = Color(0.42, 0.30, 0.08, 0.95) if won else Color(0.085, 0.08, 0.085, 0.7)
		b.line = Style.GOLD if won else Color(1, 1, 1, 0.25)
		b.put("Cintura dei pesi %s" % Roster.CLASSES[w].to_lower(), 23, Vector2(40, 14), Style.CREAM if won else Style.DIM, true)
		b.put("Vinta" if won else "Ancora da vincere", 18, Vector2(36, 46), Style.GOLD if won else Style.DIM)
	var x := room.x - 400.0
	var total := maxi(c.wins + c.losses, 1)
	var rows := [["Incontri", str(c.wins + c.losses)], ["Vittorie", "%d%%" % roundi(100.0 * c.wins / total)], ["KO", str(c.kos)], ["Cinture", str(c.belts.size())]]
	for i in 4:
		_text(rows[i][0], 23, x, 66 + i * 58.0, Style.DIM)
		_title(rows[i][1].replace("%", ""), 34, x + 210, 64 + i * 58.0, Style.GOLD)
		if rows[i][1].ends_with("%"):
			_text("su 100", 18, x + 290, 74 + i * 58.0, Style.DIM)
	_put(_small("Codice di recupero", func() -> void: show_code("career"), false, 300), x, 330)
	_saved_note(x, 392)


# --- Colosseum: survival -------------------------------------------------------------------------------

func show_colosseum() -> void:
	_new_page(0.1)
	if flow.hub_tab >= 3:
		_new_page(4000)
	else:
		_side_shades(flow.hub_tab != 1)
	var s := flow.story
	var room := _room()
	_turntable(Rect2(490, 0, room.x - 960.0, room.y - 90.0))
	_title(Gladiators.HERO.name, 46, 0, 28)
	_text("%s, record %s" % [s.rank().name, _count(s.best, "uomo", "uomini")], 21, 2, 86, Style.GOLD, true)
	match flow.hub_tab:
		0: _arena_page(s, room)
		1: _looks_page(s)
		2: _deeds_page(s, room)
		3: _album_page(s, room)
		_: _gifts_page(s, room)
	_tabs(["Arena", "Aspetto", "Gesta", "Album", "Doni"], flow.hub_tab, flow.open_hub_tab)


func _arena_page(s: Story, room: Vector2) -> void:
	var foe := flow.arena_foe
	if s.owed() > 0:
		_text("Prima scegli il dono che hai vinto" if s.owed() == 1 else "Per un gigante, due doni", 21, 0, 134, Style.CREAM, true)
		_gifts(s, 0, 176, 440.0)
	else:
		var giant := Gladiators.is_giant(s.run.depth)
		var card := _slab(Vector2(490, 258), Callable(), -10, 128)
		card.lean = 32.0
		card.put("UOMO %d" % (s.run.depth + 1), 18, Vector2(52, 14), Style.DIM, true)
		card.title = (foe.title as String).to_upper()
		card.title_size = 38.0
		card.title_at = Vector2(48, 44)
		if giant:
			card.line = Style.RED.lightened(0.2)
			card.pen = 6.0
		card.put("%s, %d kg, %d cm" % [foe.name, foe.kg, roundi(foe.tall * 178.0)], 18, Vector2(42, 92), Style.DIM)
		card.put(foe.text, 20, Vector2(38, 122), Style.CREAM, false, 420)
		card.put(foe.weak, 19, Vector2(28, 182), Style.GOLD, false, 420)
		var go := _slab(Vector2(460, 92), flow.colosseum_fight, -26, 412)
		go.fill = Style.RED
		go.title = "NELL'ARENA"
		go.title_size = 42.0
	var x := room.x - 400.0
	_text("Questa vita", 23, x, 40, Style.CREAM, true)
	_text("Vita", 19, x, 84, Style.DIM)
	_bar(x + 70, 96, 250, s.run.health / 100.0, Style.RED.lightened(0.15) if s.run.health < 35.0 else Style.GOLD)
	_text("Uomini battuti: %d" % s.run.depth, 19, x, 116, Style.DIM)
	_stat_bars(s.hero().stats, x, 158, 32.0)
	var lines := []
	for id: String in Gladiators.GIFTS:
		if s.gift_count(id) and not Gladiators.GIFTS[id].has("stat"):
			var most := int(Gladiators.GIFTS[id].get("most", 1))
			lines.append(Gladiators.GIFTS[id].name + (" %d/%d" % [s.gift_count(id), most] if most > 1 else ""))
	if lines.size() > 3:               # The rest is in their own room.
		var more := lines.size() - 2
		lines.resize(2)
		lines.append("e altri %d, vedi Doni" % more)
	for id: String in s.run.get("next", []):
		lines.push_front(Gladiators.GIFTS[id].name + ", per il prossimo")
		if lines.size() > 3:
			lines.remove_at(lines.size() - 2)
	if lines.size():
		_text("\n".join(lines), 19, x, 300, Style.GOLD)
	if s.starts().size() > 1 and s.run.depth in s.starts() and s.run.health >= 100.0:
		_text("Parti da", 19, x, 404, Style.DIM)
		var list: Array = s.starts().slice(-4) if s.starts().size() > 4 else s.starts()
		for i in list.size():
			_put(_small("%d" % (int(list[i]) + 1), func() -> void: flow.start_from(list[i]), s.run.depth == list[i], 64), x + i * 82.0, 436)


## Bare chest and bare feet like everybody down there; the rest is up to him.
func _looks_page(s: Story) -> void:
	var b := Gladiators.build(s.hero())
	var set_key := func(key: String) -> Callable: return func(i: int) -> void: flow.restyle_hero(key, i)
	var y := _chips("Capelli", Build.HAIR_NAMES, b.hair, 112.0, 5, set_key.call("hair")) - 20.0
	y = _palette("Colore di capelli e barba", Build.HAIR_COLORS, b.hair_color, y, set_key.call("hair_color")) - 20.0
	y = _chips("Barba e baffi", Build.BEARD_NAMES, b.beard, y, 5, set_key.call("beard")) - 20.0
	y = _palette("Pelle", Build.SKINS.slice(0, Build.SKINS_TO_CHOOSE), b.skin, y, set_key.call("skin")) - 20.0
	y = _palette("Pantaloncini", Build.CLOTH_COLORS, b.bottom_color, y, set_key.call("bottom_color")) - 20.0
	if s.best >= int(Gladiators.RANKS[1].at):
		_chips("Onori", ["Tutti", "Solo sulla pelle", "Nessuno"], s.pride, y, 3, set_key.call("pride"))


## Several gifts, one hand.
func _gifts(s: Story, x: float, y: float, width: float) -> void:
	var offers := s.offers()
	for i in offers.size():
		var id: String = offers[i]
		var it: Dictionary = Gladiators.GIFTS[id]
		var b := _slab(Vector2(width, 68), func() -> void: flow.take_gift(id), x - 6.0 - i * 5.0, y + i * 76.0)
		b.lean = 22.0
		if it.has("heal"):
			b.line = Style.RED.lightened(0.25)
			b.fill = Color(0.30, 0.075, 0.065, 0.95)
			b.pen = 5.0
		b.put(it.name, 22, Vector2(40, 5), Style.CREAM, true)
		var most := int(it.get("most", 1))
		if most > 1:                   # How many he has and how many can add up.
			b.put("%d/%d" % [s.gift_count(id), most], 18, Vector2(width - 74.0, 9), Style.GOLD, true)
		b.put(it.text, 17, Vector2(36, 36), Style.CREAM if it.has("heal") else Style.DIM, false, width - 56.0, HORIZONTAL_ALIGNMENT_LEFT, TextServer.AUTOWRAP_OFF)


## Everything the gods may give, and what they have given him already.
func _gifts_page(s: Story, room: Vector2) -> void:
	var kept := Gladiators.GIFTS.keys().filter(func(id: String) -> bool: return Story.lasting(id))
	var mine := kept.filter(func(id: String) -> bool: return s.run.gifts.has(id)).size()
	_text("%d doni diversi su %d in questa vita" % [mine, kept.size()], 23, 420, 40, Style.GOLD, true)
	var held: String = _gift if _gift != "" else ""
	_text("%s: %s." % [Gladiators.GIFTS[held].name, (Gladiators.GIFTS[held].text as String).to_lower()] if held != "" else "Se ne sceglie uno dopo ogni uomo, due dopo un gigante. Tocca per leggere.", 20, 420, 76, Style.CREAM if held != "" else Style.DIM, false, room.x - 470.0)
	const COLUMNS := 4
	var wide := (room.x - 30.0) / COLUMNS
	var tall := (room.y - 90.0 - 138.0) / ceilf(kept.size() / float(COLUMNS))
	for i in kept.size():
		var id: String = kept[i]
		var it: Dictionary = Gladiators.GIFTS[id]
		var have: int = s.run.gifts.count(id) if it.has("stat") else s.gift_count(id)
		var b := _slab(Vector2(wide - 8.0, tall - 8.0), func() -> void:
			_gift = id
			show_colosseum(), (i % COLUMNS) * wide - 10.0, 138.0 + (i / COLUMNS) * tall)
		b.lean = 14.0
		b.pen = 2.0
		b.fill = Color(0.42, 0.30, 0.08, 0.95) if have else Color(1, 1, 1, 0.04)
		b.line = Style.GOLD if id == held else Color(1, 1, 1, 0.30 if have else 0.12)
		b.put(it.name, 18, Vector2(24, (tall - 8.0) * 0.5 - 14.0), Style.CREAM if have else Color(1, 1, 1, 0.45), have > 0, wide - 90.0, HORIZONTAL_ALIGNMENT_LEFT, TextServer.AUTOWRAP_OFF)
		var count := "+%d" % have if it.has("stat") else "%d/%d" % [have, int(it.most)]
		b.put(count, 18, Vector2(wide - 74.0, (tall - 8.0) * 0.5 - 14.0), Style.GOLD if have else Color(1, 1, 1, 0.30), true)


var _gift := ""


func _deeds_page(s: Story, room: Vector2) -> void:
	var now := Gladiators.rank_at(s.best)
	for i in Gladiators.RANKS.size():
		var r: Dictionary = Gladiators.RANKS[i]
		var y := 122 + i * 36.0 + (50.0 if i > now else 0.0)
		_text(r.name, 21, 0, y, Style.GOLD if i == now else (Style.CREAM if i < now else Color(1, 1, 1, 0.32)), true)
		if i > now:
			_text("%d uomini" % r.at, 18, 250, y + 4, Color(1, 1, 1, 0.32))
		if i == now:
			_text(r.text, 16, 0, y + 27, Style.DIM)
	var x := room.x - 400.0
	var rows := [["Record", s.best], ["Uomini battuti", s.wins], ["Morti", s.losses], ["Braccia tagliate", s.limbs]]
	for i in 4:
		_text(rows[i][0], 22, x, 52 + i * 50.0, Style.DIM)
		_title(str(rows[i][1]), 30, x + 230, 52 + i * 50.0, Style.GOLD)
	_text("Ultimi scontri", 22, x, 264, Style.CREAM, true)
	_text("\n".join(s.log) if s.log.size() else "Ancora nessuno.", 18, x, 298, Style.DIM)
	var send := _slab(Vector2(400, 62), flow.open_card, x - 14.0, room.y - 288.0)
	send.fill = Style.RED
	send.put("La tua carta, da mandare", 22, Vector2(0, 14), Style.CREAM, true, 400, HORIZONTAL_ALIGNMENT_CENTER)
	_put(_small("Codice", func() -> void: show_code("story"), false, 150), x, room.y - 210.0)
	_put(_small("Ricomincia", show_story_restart, false, 180), x + 170, room.y - 210.0)
	_saved_note(x + 6, room.y - 150.0)


var _held := &""                  ## Memento being looked at.

## One square for every kind of man: full once he has fallen.
func _album_page(s: Story, room: Vector2) -> void:
	var kinds := Mementos.all()
	_text("%d ricordi su %d" % [Mementos.found(s), kinds.size()], 23, 420, 40, Style.GOLD, true)
	if _held != &"":
		var man: Dictionary = kinds.filter(func(k: Dictionary) -> bool: return k.id == _held)[0]
		_text("%s, battuto %s. %s." % [man.title, "una volta" if s.beaten[String(_held)] == 1 else "%d volte" % s.beaten[String(_held)], Mementos.THINGS[_held]], 20, 420, 76, Style.CREAM, false, room.x - 470.0)
	else:
		_text("Di ogni tipo di uomo che batti tieni qualcosa. Tocca per vedere che cosa.", 20, 420, 76, Style.DIM, false, room.x - 470.0)
	const COLUMNS := 7
	var wide := (room.x - 30.0) / COLUMNS
	var tall := (room.y - 90.0 - 138.0) / ceilf(kinds.size() / float(COLUMNS))
	for i in kinds.size():
		var kind: Dictionary = kinds[i]
		var times := int(s.beaten.get(String(kind.id), 0))
		var b := _slab(Vector2(wide - 8.0, tall - 8.0), (func() -> void:
			_held = kind.id
			show_colosseum()) if times else Callable(), (i % COLUMNS) * wide - 10.0, 138.0 + (i / COLUMNS) * tall)
		b.lean = 12.0
		b.pen = 2.0
		b.fill = Color(0.42, 0.30, 0.08, 0.95) if times and i >= Gladiators.KINDS.size() else (Color(0.30, 0.075, 0.065, 0.95) if times else Color(1, 1, 1, 0.035))
		b.line = Style.GOLD if kind.id == _held else (Color(1, 1, 1, 0.30) if times else Color(1, 1, 1, 0.10))
		b.put(kind.title if times else "?", 17, Vector2(4, (tall - 8.0) * 0.5 - 13.0), Style.CREAM if times else Color(1, 1, 1, 0.25), times > 0, wide - 16.0, HORIZONTAL_ALIGNMENT_CENTER, TextServer.AUTOWRAP_OFF)


## They have a new name for him.
func show_ceremony(rank: Dictionary, gains: Array, after: Callable) -> void:
	_new_page(760)
	_text("%s in una vita sola" % _count(flow.story.best, "uomo", "uomini"), 23, 2, 66, Style.CREAM, true)
	_text("Da oggi ti chiamano", 23, 2, 122, Style.DIM)
	_title(rank.name, 78, 0, 164, Style.GOLD, 660.0)
	_text(rank.text, 25, 2, 272, Style.CREAM, true, 600)
	_text("Adesso sono tuoi" if gains.size() > 1 else "Adesso è tuo", 20, 2, 372, Style.DIM)
	for i in gains.size():
		var line := _text(gains[i], 23, 2, 404 + i * 42.0, Style.GOLD, true, 600)
		line.modulate.a = 0.0
		line.create_tween().tween_property(line, ^"modulate:a", 1.0, 0.45).set_delay(0.5 + i * 0.35)
	_bottom([_button("Avanti", after, true, 30)])


func show_card(picture: Texture2D) -> void:
	_new_page(4000)
	var room := _room()
	if picture == null:
		_text("Sto dipingendo...", 27, room.x * 0.5 - 140.0, room.y * 0.45, Style.GOLD, true)
		return
	var frame := TextureRect.new()
	frame.texture = picture
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size = Vector2((room.y - 40.0) * 0.8, room.y - 40.0)
	_put(frame, 0, 20)
	var x := frame.size.x + 60.0
	_title("LA TUA CARTA", 46, x, 120, Style.CREAM, room.x - x - 30.0)
	_text("Mandala a chi dice di essere più forte di te.", 24, x, 200, Style.DIM, false, room.x - x - 40.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 22)
	row.add_child(_button("Manda" if Platform.show_touch_controls else "Salva", flow.send_card, true, 32))
	row.add_child(_button("Indietro", flow.open_colosseum, false, 28))
	_put(row, x, 320)


func show_story_restart() -> void:
	_new_page(820)
	_title("TUTTO DA CAPO?", 46, 0, 120)
	_text("Record, forza e nome tornano a zero. Se vuoi conservarli, copia prima il codice.", 24, 0, 210, Style.DIM, false, 560)
	_bottom([_button("No, resta", flow.open_colosseum, true), _button("Codice", func() -> void: show_code("story")), _button("Ricomincia", flow.restart_story)])


## He is dead, you are not. Something to drink, and the gate opens again.
func show_spoils(foe: Dictionary, prize: Dictionary, s: Story, words := "") -> void:
	_new_page(780)
	_title("%d" % s.run.depth, 88, 0, 44, Style.GOLD)
	var x := 40.0 + 62.0 * str(s.run.depth).length()
	_text("%s, %s" % [foe.name, foe.title], 29, x, 34, Style.CREAM, true)
	if words != "":
		_text("«%s»" % words, 20, x, 120, Style.DIM, true, 560)
	var note := "Nuovo record." if prize.stat >= 0 else "Record: %d." % s.best
	if prize.stat >= 0:
		note += " %s +1 per sempre." % Roster.STAT_NAMES[prize.stat]
	if prize.rank != "":
		note = "Da oggi ti chiamano %s." % prize.rank
	_text(note, 21, x, 88, Style.GOLD, true, 560)
	_text("Vita", 19, 2, 160, Style.DIM)
	_bar(60, 172, 420, s.run.health / 100.0, Style.RED.lightened(0.15) if s.run.health < 35.0 else Style.GOLD)
	_text("Scegli un dono: poi il cancello si riapre" if s.owed() == 1 and not s.giant_behind() else ("Un gigante vale due doni. Il primo" if s.owed() == 2 else "E il secondo: poi il cancello si riapre"), 21, 2, 204, Style.CREAM, true)
	_gifts(s, 0, 240, 560.0)
	var next := s.foe()
	_text("Dopo: %s" % next.title, 20, 2, 552, Color("e0857c") if Gladiators.is_giant(s.run.depth) else Style.DIM, true)
	_bottom([_button("Esci, continuo dopo", flow.show_title, false, 23)])


func show_death(foe: Dictionary, beaten: int, best: int, s: Story, words := "") -> void:
	_new_page(780)
	_title("SEI MORTO", 76, 0, 60, Style.RED.lightened(0.15))
	_text("%s, %s" % [foe.name, foe.title], 29, 2, 152, Style.CREAM, true)
	if words != "":
		_text("«%s»" % words, 25, 2, 450, Style.CREAM, true, 600)
	_text("In questa vita ne hai abbattuti %d." % beaten if beaten != 1 else "In questa vita ne hai abbattuto uno.", 23, 2, 214, Style.CREAM)
	_text("È il tuo record." if beaten >= best and beaten > 0 else "Il tuo record è %d." % s.best, 23, 2, 248, Style.GOLD)
	_text(foe.weak, 23, 2, 306, Style.GOLD, true, 600)
	_text("Quello che i record ti hanno insegnato resta tuo.", 20, 2, 392, Style.DIM)
	var buttons := [_button("Un'altra vita", flow.colosseum_fight, true, 30)]
	if s.starts().size() > 1:
		buttons.append(_button("Parti dal %d" % (int(s.starts()[-1]) + 1), func() -> void:
			s.begin(s.starts()[-1])
			flow.colosseum_fight(), false, 28))
	buttons.append(_button("Menu", flow.show_title, false, 28))
	_bottom(buttons)


func show_result(won: bool, how: String, detail: String, rules: FightRules, buttons: Array, words := "") -> void:
	_new_page(780)
	_text("VITTORIA" if won else "SCONFITTA", 92, 0, 50, Style.GOLD if won else Style.RED.lightened(0.15), true)
	_text(how, 29, 2, 170, Style.CREAM, true)
	_text(detail, 20, 2, 212, Style.DIM, false, 620)
	if words != "":
		_text("«%s»" % words, 25, 2, 482, Style.CREAM, true, 600)
	var rows := [["Colpi a segno", rules.landed], ["Serie più lunga", rules.best_combo], ["Schivate perfette", rules.perfects]]
	for i in rows.size():
		var y := 336.0 + i * 44.0
		_text(str(rows[i][1][0]), 32, 0, y - 4, Style.GOLD, true)
		_text(rows[i][0], 23, 86, y + 2)
		_text(str(rows[i][1][1]), 32, 330, y - 4, Style.DIM, true)
	_text("Tu", 18, 0, 306, Style.DIM)
	_text("Lui", 18, 330, 306, Style.DIM)
	_bottom(buttons)


## Before the first bell.
func show_versus(who: String, temper: Dictionary, words: String, task: String) -> void:
	_new_page(760)
	var all := Button.new()
	all.flat = true
	all.focus_mode = Control.FOCUS_NONE
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		all.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_page.add_child(all)
	all.size = get_viewport_rect().size
	all.pressed.connect(func() -> void: flow.choose(0))
	_text((temper.name as String).to_upper(), 23, 2, 62, Style.GOLD, true)
	_title(who, 62, 0, 100, Style.CREAM, 640)
	_text("«%s»" % words, 31, 2, 196, Style.CREAM, true, 600)
	_text(temper.text, 23, 2, 318, Style.CREAM, false, 580)
	_text(temper.weak, 23, 2, 388, Style.GOLD, false, 580)
	if task != "":
		var b := _slab(Vector2(560, 74), Callable(), -8, 478)
		b.line = Style.GOLD
		b.put("Il maestro ti chiede", 16, Vector2(40, 8), Style.DIM)
		b.put(task, 23, Vector2(38, 30), Style.CREAM, true)
	_text("Tocca per cominciare", 20, 2, 590, Style.DIM)


## On the stool between two rounds.
func show_corner(done: int, scores: Array[int], rules: FightRules, temper: Dictionary, advice: String) -> void:
	_new_page(800)
	_title("ALL'ANGOLO", 54, 0, 44)
	_text("Dopo %s: %d a %d per %s" % ["un round" if done == 1 else "%d round" % done, maxi(scores[0], scores[1]), mini(scores[0], scores[1]), "te" if scores[0] > scores[1] else "lui"] if scores[0] != scores[1] else "Siete pari", 21, 2, 112, Style.GOLD, true)
	_text("«%s»" % advice, 26, 2, 156, Style.CREAM, true, 620)
	var offers := [["Respira", "Il fiato torna più in fretta per tutto il round"], ["Ghiaccio", "Recuperi un po' di energia"], ["Ascolta i tempi", "Dopo una schivata hai più tempo per rispondere"]]
	for i in 3:
		var b := _slab(Vector2(600, 96), func() -> void: flow.choose(i), -6.0 - i * 6.0, 270 + i * 112.0)
		b.put(offers[i][0], 27, Vector2(48, 12), Style.CREAM, true)
		b.put(offers[i][1], 19, Vector2(43, 52), Style.DIM)


## After a session: what it was worth, and what it did to the body.
func show_trained(which: int, score: int, grade: int, record: bool, before: int, c: Career, shape: String) -> void:
	_new_page(780)
	var t: Dictionary = Career.TRAININGS[which]
	_text(t.name, 23, 2, 46, Style.GOLD, true)
	_title(Career.GRADES[grade], 70, 0, 84, Style.GOLD if grade >= 2 else Style.CREAM)
	_text("%d punti" % score + ("   Nuovo record!" if record else "   Record %d" % c.best[which]), 27, 2, 184, Style.CREAM, true)
	_text("%s: più %d" % [t.text, Career.GAIN[grade]], 23, 2, 262, Style.CREAM, true)
	_bar(0, 302, 420, 1.0 if c.stats[which] >= Career.TOP_STAT else c.xp[which] / 100.0)
	if c.stats[which] > before:
		_text("%s sale da %d a %d" % [t.text, before, c.stats[which]], 25, 2, 326, Style.GOLD, true)
	_text("Sul corpo: %s." % (t.body as String).to_lower(), 21, 2, 384, Style.DIM)
	var now := c.physique_name()
	_text("Il tuo fisico: %s, grasso %d%%" % [now.to_lower(), c.body_fat()], 23, 2, 420, Style.CREAM, true)
	_bar(0, 460, 420, c.physique())
	if now != shape:
		_text("Prima eri: %s" % shape.to_lower(), 20, 2, 480, Style.GOLD)
	var buttons := [_button("Palestra", flow.open_career, c.points <= 0, 28)]
	if c.points > 0 and c.stats[which] < Career.TOP_STAT:
		buttons.insert(0, _button("Ancora (%d)" % c.points, func() -> void: flow.train(which), true, 28))
	_bottom(buttons)


func show_pause() -> void:
	_new_page(0.1)
	_side_shades()
	_text("PAUSA", 84, 0, 80, Style.CREAM, true)
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 14)
	list.add_child(_button("Riprendi", flow.toggle_pause, true, 32))
	list.add_child(_button("Impostazioni", func() -> void: show_settings(show_pause)))
	list.add_child(_button("Comandi", func() -> void: show_controls(show_pause)))
	list.add_child(_button("Abbandona", flow.give_up))
	_put(list, 0, 236)
	# The man in front of you, for whoever skipped the introduction.
	var foe := flow.foe_card()
	var room := _room()
	var wide := minf(room.x - 470.0, 640.0)
	var x := room.x - wide - 34.0
	var card := _slab(Vector2(wide, 430), Callable(), x, 96)
	card.lean = 40.0
	card.put((foe.title as String).to_upper(), 20, Vector2(64, 22), Style.GOLD, true)
	card.title = (foe.name as String).to_upper()
	card.title_size = minf(44.0, (wide - 120.0) / maxf(Lettering.width_of(card.title), 1.0) * Lettering.TALL)
	card.title_at = Vector2(60, 56)
	card.put("«%s»" % foe.words, 25, Vector2(52, 118), Style.CREAM, true, wide - 120.0)
	card.put(foe.text, 21, Vector2(44, 200), Style.CREAM, false, wide - 110.0)
	card.put("Come batterlo", 17, Vector2(34, 276), Style.DIM)
	card.put(foe.weak if foe.weak != "" else "Nessun punto debole evidente: varia i colpi e schiva.", 22, Vector2(32, 300), Style.GOLD, false, wide - 100.0)
	card.put(foe.more, 17, Vector2(20, 388), Style.DIM, false, wide - 90.0)
