class_name TouchHud
extends Control
## Draws the touch controls. Purely visual: TouchInput owns layout and state.

const LINE := Color(1, 1, 1, 0.55)
const FILL := Color(1, 1, 1, 0.07)
const FILL_ON := Color(1, 1, 1, 0.24)

var touch: TouchInput
var _font: Font


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font


func _process(_dt: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	if touch == null:
		return
	draw_circle(touch.stick_origin, TouchInput.STICK_RADIUS, FILL)
	draw_arc(touch.stick_origin, TouchInput.STICK_RADIUS, 0, TAU, 48, LINE, 2.0, true)
	var knob := touch.stick_origin
	for i: int in touch.fingers:
		if touch.fingers[i].role == TouchInput.Role.STICK:
			knob = touch.fingers[i].pos
	draw_circle(knob, 40.0, FILL_ON)
	_button(TouchInput.Role.ARM_L, "SX", touch.arms[0].active)
	_button(TouchInput.Role.ARM_R, "DX", touch.arms[1].active)
	_button(TouchInput.Role.GUARD, "Guardia", touch.guard)
	_button(TouchInput.Role.DODGE, "Schiva", touch.dodge)
	# While dragging, a tether shows the displacement from the anchor.
	for i: int in touch.fingers:
		var f: Dictionary = touch.fingers[i]
		if f.role == TouchInput.Role.ARM_L or f.role == TouchInput.Role.ARM_R:
			draw_line(f.start, f.pos, LINE, 3.0, true)
			draw_arc(f.pos, 34.0, 0, TAU, 32, LINE, 3.0, true)


func _button(role: TouchInput.Role, label: String, on: bool) -> void:
	var c: Vector2 = touch.centers[role]
	draw_circle(c, TouchInput.BUTTON_RADIUS, FILL_ON if on else FILL)
	draw_arc(c, TouchInput.BUTTON_RADIUS, 0, TAU, 40, LINE, 2.0, true)
	var font_size := 26 if label.length() <= 2 else 18
	var w := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size).x
	draw_string(_font, c + Vector2(-w * 0.5, font_size * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 1, 1, 0.8))
