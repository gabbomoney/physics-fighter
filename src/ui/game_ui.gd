class_name GameUI
extends CanvasLayer
## Screen-space layer: top bar, touch controls, developer panel, pause veil.

signal reset_requested
signal pause_requested
signal slow_motion_requested
signal opponent_mode_requested
signal portrait_entered

const TOP_BAR_HEIGHT := 52.0

var touch_hud: TouchHud
var panel: TuningPanel
var _bar: HBoxContainer
var _veil: ColorRect
var _slow: Button
var _mode: Button
var _hint: Label
var _rotate: ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	touch_hud = TouchHud.new()
	touch_hud.visible = Platform.show_touch_controls
	add_child(touch_hud)
	_veil = ColorRect.new()
	_veil.color = Color(0, 0, 0, 0.45)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.visible = false
	var paused := Label.new()
	paused.text = "Pausa"
	paused.add_theme_font_size_override(&"font_size", 44)
	paused.set_anchors_preset(Control.PRESET_FULL_RECT)
	paused.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	paused.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_veil.add_child(paused)
	add_child(_veil)
	panel = TuningPanel.new()
	panel.visible = false
	add_child(panel)
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override(&"separation", 8)
	add_child(_bar)
	_button("Pausa", func() -> void: pause_requested.emit())
	_button("Ricomincia", func() -> void: reset_requested.emit())
	_slow = _button("Rallentatore", func() -> void: slow_motion_requested.emit())
	_mode = _button("Avversario: Passivo", func() -> void: opponent_mode_requested.emit())
	_button("Pannello", toggle_panel)
	_hint = Label.new()
	_hint.text = "Tieni premuto il tasto sinistro o destro del mouse e muovi: controlli quel braccio. Clic secco: pugno diretto.\nA/D cammina   W/S busto   Maiusc guardia   Spazio + direzione schiva   R ricomincia   T rallenta   F3 pannello"
	_hint.add_theme_font_size_override(&"font_size", 15)
	_hint.modulate = Color(1, 1, 1, 0.65)
	_hint.visible = not Platform.show_touch_controls
	add_child(_hint)
	_rotate = _build_rotate_notice()
	add_child(_rotate)
	get_viewport().size_changed.connect(_layout)
	_bar.resized.connect(_layout)
	_layout.call_deferred()


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(96, TOP_BAR_HEIGHT)
	b.focus_mode = Control.FOCUS_NONE   # Space/Enter must stay gameplay keys.
	b.pressed.connect(action)
	_bar.add_child(b)
	return b


## Browsers (iPhone above all) cannot be forced into landscape, so ask for it.
func _build_rotate_notice() -> ColorRect:
	var cover := ColorRect.new()
	cover.color = Color(0.12, 0.13, 0.15)
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.visible = false
	var label := Label.new()
	label.text = "Ruota il telefono\nin orizzontale"
	label.add_theme_font_size_override(&"font_size", 72)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cover.add_child(label)
	return cover


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	var portrait := Platform.is_mobile and view.y > view.x
	if portrait and not _rotate.visible:
		portrait_entered.emit()
	_rotate.visible = portrait
	var r := Platform.safe_rect()
	_bar.position = Vector2(r.end.x - _bar.size.x - 14.0, r.position.y + 12.0)
	panel.position = r.position + Vector2(12, 12)
	panel.size = Vector2(400, r.size.y - 24.0)
	_hint.position = Vector2(r.position.x + 20.0, r.end.y - 56.0)


func toggle_panel() -> void:
	panel.visible = not panel.visible
	_update_hint()


func toggle_touch_controls() -> void:
	touch_hud.visible = not touch_hud.visible
	_update_hint()


func _update_hint() -> void:
	_hint.visible = not touch_hud.visible and not panel.visible


func set_paused(on: bool) -> void:
	_veil.visible = on


func set_slow_motion(on: bool) -> void:
	_slow.text = "Velocità normale" if on else "Rallentatore"


func set_opponent_mode(text: String) -> void:
	_mode.text = "Avversario: " + text


## Screen areas where gameplay touches must be ignored.
func bar_rect() -> Rect2:
	return _bar.get_global_rect().grow(6)


func panel_rect() -> Rect2:
	return panel.get_global_rect() if panel.visible else Rect2()
