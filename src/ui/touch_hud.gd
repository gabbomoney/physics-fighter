class_name TouchHud
extends Control
## Draws the touch controls. Purely visual: TouchInput owns layout and state.

const LINE := Color(1, 1, 1, 0.85)
const FILL := Color(0.08, 0.07, 0.06, 0.34)
const FILL_ON := Color(0.89, 0.27, 0.17, 0.72)

var touch: TouchInput
var show_caption := true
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
			knob += (touch.fingers[i].pos - knob).limit_length(TouchInput.STICK_RADIUS)
	draw_circle(knob, 40.0, FILL_ON)
	_button(TouchInput.Role.ARM_L, "SX", touch.arms[0].active, touch.arms[1].active)
	_button(TouchInput.Role.ARM_R, "DX", touch.arms[1].active, touch.arms[0].active)
	_draw_free_area()
	# While dragging, the tether shows exactly what the hand is told to do.
	for i: int in touch.fingers:
		var f: Dictionary = touch.fingers[i]
		if f.role == TouchInput.Role.ARM_L or f.role == TouchInput.Role.ARM_R:
			var origin: Vector2 = f.pos - touch.arms[0 if f.role == TouchInput.Role.ARM_L else 1].pull
			draw_circle(origin, 9.0, LINE)
			draw_line(origin, f.pos, LINE, 3.0, true)
			draw_arc(f.pos, 34.0, 0, TAU, 32, LINE, 3.0, true)


## No button here on purpose: the whole free area reacts. The caption explains it and
## the finger gets immediate feedback.
func _draw_free_area() -> void:
	var view := get_viewport_rect().size
	var caption := "Scorri: schiva     Tieni: guardia" if show_caption else ""
	var w := _font.get_string_size(caption, HORIZONTAL_ALIGNMENT_CENTER, -1, 19).x
	draw_string_outline(_font, Vector2(view.x * 0.78 - w * 0.5, view.y * 0.52), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 6, Color(0.08, 0.07, 0.06, 0.7))
	draw_string(_font, Vector2(view.x * 0.78 - w * 0.5, view.y * 0.52), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1, 1, 1, 0.75))
	for i: int in touch.fingers:
		var f: Dictionary = touch.fingers[i]
		if f.role != TouchInput.Role.FREE:
			continue
		draw_arc(f.pos, 52.0, 0, TAU, 40, LINE, 6.0 if touch.guard else 2.0, true)
		if touch.dodge != Vector2.ZERO:
			var d := Vector2(touch.dodge.x, -touch.dodge.y)
			var tip: Vector2 = f.pos + d * 105.0
			draw_line(f.pos + d * 56.0, tip, Color.WHITE, 6.0, true)
			draw_line(tip, tip - d.rotated(0.6) * 28.0, Color.WHITE, 6.0, true)
			draw_line(tip, tip - d.rotated(-0.6) * 28.0, Color.WHITE, 6.0, true)


func _button(role: TouchInput.Role, label: String, on: bool, other: bool) -> void:
	var c: Vector2 = touch.centers[role]
	# The button a wound-up punch passes over steps aside.
	var seen := 0.30 if other and not on else 1.0
	draw_circle(c, TouchInput.BUTTON_RADIUS, FILL_ON if on else Color(FILL, FILL.a * seen))
	draw_arc(c, TouchInput.BUTTON_RADIUS, 0, TAU, 40, Color(LINE, LINE.a * seen), 2.0, true)
	var font_size := 30 if label.length() <= 2 else 18
	var w := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size).x
	draw_string(_font, c + Vector2(-w * 0.5, font_size * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 1, 1, 0.8 * seen))
