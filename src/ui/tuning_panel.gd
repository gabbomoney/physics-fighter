class_name TuningPanel
extends PanelContainer
## Developer panel (F3): live sliders for every Tuning parameter, debug layers and
## a physics readout. Built from Tuning.PARAMS, so new knobs appear automatically.

var match_node: Node
var overlay: DebugOverlay
var player: Fighter
var opponent: Fighter
var tracker: ImpactTracker
var touch: TouchInput
var _sliders := {}
var _values := {}
var _readout: Label
var _status: Label


func _ready() -> void:
	custom_minimum_size = Vector2(400, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.11, 0.13, 0.90)
	style.set_content_margin_all(12)
	style.set_corner_radius_all(6)
	add_theme_stylebox_override(&"panel", style)
	var root := VBoxContainer.new()
	add_child(root)
	_readout = Label.new()
	_readout.add_theme_font_size_override(&"font_size", 14)
	_readout.custom_minimum_size.y = 215
	root.add_child(_readout)
	root.add_child(_build_layers())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var group := ""
	for p: Array in Tuning.PARAMS:
		if p[5] != group:
			group = p[5]
			var title := Label.new()
			title.text = group
			title.add_theme_font_size_override(&"font_size", 17)
			title.add_theme_color_override(&"font_color", Color(0.65, 0.78, 0.95))
			list.add_child(title)
		list.add_child(_build_row(p))
	root.add_child(_build_footer())
	Tuning.changed.connect(_on_changed)


func _build_layers() -> Control:
	var flow := HFlowContainer.new()
	var layers := {
		"Collisioni": &"show_shapes", "Giunti": &"show_joints", "Baricentro": &"show_balance",
		"Target braccia": &"show_targets", "Forze": &"show_forces",
	}
	for label: String in layers:
		var b := CheckBox.new()
		b.text = label
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override(&"font_size", 14)
		var box := StyleBoxFlat.new()
		box.bg_color = Color(1, 1, 1, 0.07)
		box.set_corner_radius_all(4)
		box.set_content_margin_all(6)
		b.add_theme_stylebox_override(&"normal", box)
		b.add_theme_stylebox_override(&"pressed", box)
		b.toggled.connect(func(on: bool) -> void: overlay.set(layers[label], on))
		flow.add_child(b)
	return flow


func _build_row(p: Array) -> Control:
	var row := HBoxContainer.new()
	var name_label := Label.new()
	name_label.text = p[1]
	name_label.custom_minimum_size.x = 175
	name_label.add_theme_font_size_override(&"font_size", 14)
	row.add_child(name_label)
	var slider := HSlider.new()
	slider.min_value = p[2]
	slider.max_value = p[3]
	slider.step = p[4]
	slider.value = Tuning.get(p[0])
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size.y = 30
	slider.focus_mode = Control.FOCUS_NONE
	slider.scrollable = false
	slider.value_changed.connect(func(v: float) -> void: Tuning.set_param(p[0], v))
	row.add_child(slider)
	var value := Label.new()
	value.custom_minimum_size.x = 48
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_font_size_override(&"font_size", 14)
	value.text = _format(Tuning.get(p[0]))
	row.add_child(value)
	_sliders[p[0]] = slider
	_values[p[0]] = value
	return row


func _build_footer() -> Control:
	var box := VBoxContainer.new()
	var row := HBoxContainer.new()
	box.add_child(row)
	var actions := {
		"Salva": func() -> void: _say("Salvato" if Tuning.save_to_disk() == OK else "Salvataggio non riuscito"),
		"Carica": func() -> void: _say("Caricato" if Tuning.load_from_disk() == OK else "Nessun salvataggio trovato"),
		"Valori base": func() -> void:
			Tuning.reset_to_defaults()
			_say("Valori base ripristinati"),
	}
	for label: String in actions:
		var b := Button.new()
		b.text = label
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 40
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(actions[label])
		row.add_child(b)
	_status = Label.new()
	_status.add_theme_font_size_override(&"font_size", 13)
	box.add_child(_status)
	return box


func _say(text: String) -> void:
	_status.text = text


func _on_changed(param: StringName) -> void:
	if _sliders.has(param):
		_sliders[param].set_value_no_signal(Tuning.get(param))
		_values[param].text = _format(Tuning.get(param))


static func _format(v: float) -> String:
	return ("%.3f" % v) if absf(v) < 0.1 and v != 0.0 else ("%.2f" % v)


func _process(_dt: float) -> void:
	if not visible or player == null:
		return
	var L := BodyProfile.Seg.HAND_L
	var R := BodyProfile.Seg.HAND_R
	var lines := PackedStringArray()
	lines.append("FPS %d   Fisica %d Hz   Controllo %.0f+%.0f µs" % [
		Engine.get_frames_per_second(), Engine.physics_ticks_per_second, player.control_usec, opponent.control_usec])
	lines.append("Target SX %s   DX %s" % [_v(player.arms.hand_target[0]), _v(player.arms.hand_target[1])])
	lines.append("Velocità mani  SX %.1f   DX %.1f m/s" % [player.rig.vel[L].length(), player.rig.vel[R].length()])
	lines.append("Giocatore: %s   shock %.2f" % [Fighter.STATE_NAMES[player.state], player.shock])
	lines.append("Avversario: %s   shock %.2f" % [Fighter.STATE_NAMES[opponent.state], opponent.shock])
	lines.append("Margine equilibrio: %.2f m   passi %d" % [-player.balance.capture_offset, player.steps.steps_taken])
	var h := tracker.last_hit
	if h:
		lines.append("Ultimo colpo: %s su %s%s" % [BodyProfile.SEGMENT_NAMES[h.striker], BodyProfile.SEGMENT_NAMES[h.target], " (parato)" if h.blocked else ""])
		lines.append("  %.1f m/s   %.1f N·s   picco %.0f N   massa eff. %.1f kg" % [h.approach_speed, h.impulse, h.peak_force, h.effective_mass()])
	else:
		lines.append("Ultimo colpo: nessuno\n")
	var touches := PackedStringArray()
	for i: int in touch.fingers:
		var at: Vector2 = touch.fingers[i].pos
		touches.append("%d:%s (%d,%d)" % [i, TouchInput.Role.keys()[touch.fingers[i].role], at.x, at.y])
	lines.append("Tocchi attivi: %s" % (", ".join(touches) if touches.size() else "nessuno"))
	_readout.text = "\n".join(lines)


static func _v(p: Vector3) -> String:
	return "(%.2f, %.2f, %.2f)" % [p.x, p.y, p.z]
