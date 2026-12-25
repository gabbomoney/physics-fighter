class_name MenuScreen
extends Control
## All menu pages. They float over the live 3D scene, which shows what is being chosen.

signal play_pressed
signal character_changed(index: int)
signal character_confirmed
signal place_changed(index: int)
signal place_confirmed
signal back_pressed
signal next_pressed
signal menu_pressed

const MARGIN := 64.0

var _page: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func clear() -> void:
	if _page:
		_page.queue_free()
		_page = null


func _new_page() -> Control:
	clear()
	_page = Control.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	return _page


## Dark slanted slab on the left where text sits, leaving the scene visible.
func _slab(width: float) -> void:
	var view := get_viewport_rect().size
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([Vector2.ZERO, Vector2(width + 90.0, 0), Vector2(width - 60.0, view.y), Vector2(0, view.y)])
	p.color = Color(Style.INK.r, Style.INK.g, Style.INK.b, 0.88)
	_page.add_child(p)
	var edge := Polygon2D.new()
	edge.polygon = PackedVector2Array([Vector2(width + 90.0, 0), Vector2(width + 104.0, 0), Vector2(width - 46.0, view.y), Vector2(width - 60.0, view.y)])
	edge.color = Style.RED
	_page.add_child(edge)


func _place(c: Control, at: Vector2) -> void:
	_page.add_child(c)
	c.position = Platform.safe_rect().position + at


func _bottom_bar(back: Callable, label: String, action: Callable) -> void:
	var r := Platform.safe_rect()
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 18)
	if back.is_valid():
		row.add_child(Style.button("Indietro", back))
	row.add_child(Style.button(label, action, true, 36))
	_page.add_child(row)
	row.position = Vector2(r.position.x + MARGIN, r.end.y - 112.0)


func show_title(level: int, best: int) -> void:
	_new_page()
	_slab(600.0)
	_place(Style.text("PHYSICS", 104, Style.CREAM, true), Vector2(MARGIN, 96))
	_place(Style.text("FIGHTER", 104, Style.RED, true), Vector2(MARGIN, 188))
	_place(Style.text("Ogni pugno lo tiri davvero tu.", 27, Style.DIM), Vector2(MARGIN, 318))
	_bottom_bar(Callable(), "Combatti", func() -> void: play_pressed.emit())
	if best > 0:
		_place(Style.text("Sfida %d     Serie migliore %d" % [level + 1, best], 25, Style.GOLD, true), Vector2(MARGIN, 372))


func show_character(index: int) -> void:
	_new_page()
	_slab(620.0)
	_place(Style.text("Scegli chi sei", 27, Style.DIM), Vector2(MARGIN, 40))
	_place(Style.text(Roster.NAMES[index].to_upper(), 62, Style.CREAM, true), Vector2(MARGIN, 76))
	_place(Style.text(Roster.TITLES[index], 28, Style.RED, true), Vector2(MARGIN, 160))
	var bio := Style.text(Roster.BIOS[index], 23, Style.DIM)
	bio.autowrap_mode = TextServer.AUTOWRAP_WORD
	bio.custom_minimum_size.x = 480
	_place(bio, Vector2(MARGIN, 208))
	for i in 4:
		var y := 298.0 + i * 38.0
		_place(Style.text(Roster.STAT_NAMES[i], 23), Vector2(MARGIN, y))
		for k in 5:
			var pip := Polygon2D.new()
			pip.polygon = PackedVector2Array([Vector2(6, 0), Vector2(46, 0), Vector2(40, 16), Vector2(0, 16)])
			pip.color = Style.GOLD if k < Roster.STATS[index][i] else Color(1, 1, 1, 0.13)
			pip.position = Platform.safe_rect().position + Vector2(MARGIN + 168 + k * 50, y + 10)
			_page.add_child(pip)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override(&"separation", 12)
	for i in Roster.NAMES.size():
		tabs.add_child(Style.button(Roster.NAMES[i].get_slice(" ", 0), func() -> void: character_changed.emit(i), i == index, 26))
	_place(tabs, Vector2(MARGIN, 474))
	_bottom_bar(func() -> void: back_pressed.emit(), "Scegli", func() -> void: character_confirmed.emit())


func show_place(index: int) -> void:
	_new_page()
	_slab(500.0)
	_place(Style.text("Dove si combatte", 27, Style.DIM), Vector2(MARGIN, 40))
	_place(Style.text(Arena.NAMES[index].to_upper(), 84, Style.CREAM, true), Vector2(MARGIN, 72))
	var blurb := Style.text(Arena.BLURBS[index], 24, Style.DIM)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD
	blurb.custom_minimum_size.x = 380
	_place(blurb, Vector2(MARGIN, 190))
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 10)
	for i in Arena.NAMES.size():
		var b := Style.button(Arena.NAMES[i], func() -> void: place_changed.emit(i), i == index, 28)
		b.custom_minimum_size.x = 260
		list.add_child(b)
	_place(list, Vector2(MARGIN, 290))
	_bottom_bar(func() -> void: back_pressed.emit(), "Inizia", func() -> void: place_confirmed.emit())


func show_result(won: bool, level: int, streak: int, best: int, rules: FightRules) -> void:
	_new_page()
	_slab(620.0)
	_place(Style.text("VITTORIA" if won else "SCONFITTA", 96, Style.GOLD if won else Style.RED, true), Vector2(MARGIN, 60))
	var line := "Serie di %d. La prossima sfida è più dura." % streak if won else "Serie finita. Record: %d." % best
	_place(Style.text(line, 26, Style.DIM), Vector2(MARGIN, 190))
	var rows := [["Colpi a segno", rules.landed[0]], ["Serie di colpi più lunga", rules.best_combo[0]], ["Schivate perfette", rules.perfects[0]]]
	for i in rows.size():
		_place(Style.text(rows[i][0], 27), Vector2(MARGIN, 262.0 + i * 50.0))
		_place(Style.text(str(rows[i][1]), 38, Style.GOLD, true), Vector2(MARGIN + 390, 252.0 + i * 50.0))
	if not won:
		var tip := Style.text(_tip(rules), 23, Style.CREAM)
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD
		tip.custom_minimum_size.x = 470
		_place(tip, Vector2(MARGIN, 430))
	var r := Platform.safe_rect()
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 18)
	row.add_child(Style.button("Sfida %d" % (level + 1) if won else "Rivincita", func() -> void: next_pressed.emit(), true, 36))
	row.add_child(Style.button("Cambia", func() -> void: menu_pressed.emit()))
	_page.add_child(row)
	row.position = Vector2(r.position.x + MARGIN, r.end.y - 112.0)


## Advice chosen from what actually happened in the fight.
func _tip(rules: FightRules) -> String:
	if rules.perfects[0] == 0:
		return "Guarda il braccio che si carica: schiva in quel momento e avrai un contrattacco molto più forte."
	if rules.landed[0] < 8:
		return "Colpisci quando ha appena mancato: in quell'istante è scoperto."
	return "Occhio alla barra gialla: senza fiato i pugni diventano lenti e deboli."


func show_pause(resume: Callable, quit: Callable) -> void:
	_new_page()
	_slab(500.0)
	_place(Style.text("PAUSA", 96, Style.CREAM, true), Vector2(MARGIN, 90))
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 14)
	list.add_child(Style.button("Riprendi", resume, true, 36))
	list.add_child(Style.button("Abbandona", quit))
	_place(list, Vector2(MARGIN, 260))
