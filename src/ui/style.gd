class_name Style
extends RefCounted
## Shared look of menus and HUD: fight poster, cream and red on near-black.

const INK := Color("0b0b0c")
const CREAM := Color("e9e4d8")
const RED := Color("b3231d")
const BLUE := Color("3f6fa8")
const GOLD := Color("cfa24a")
const DIM := Color(0.95, 0.92, 0.84, 0.62)

static var _display: FontVariation


## Heavy slanted face built from the default font: no font files to ship.
static func display_font() -> Font:
	if _display == null:
		_display = FontVariation.new()
		_display.base_font = ThemeDB.fallback_font
		_display.variation_embolden = 0.75
		_display.variation_transform = Transform2D(Vector2(0.92, 0), Vector2(0, 1), Vector2.ZERO)
		_display.spacing_glyph = 0
	return _display


static func text(content: String, size: int, color := CREAM, display := false) -> Label:
	var l := Label.new()
	l.text = content
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if display:
		l.add_theme_font_override(&"font", display_font())
	return l


static func button(content: String, action: Callable, primary := false, size := 30) -> Button:
	var b := Button.new()
	b.text = content
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override(&"font", display_font())
	b.add_theme_font_size_override(&"font_size", size)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
		b.add_theme_color_override(state, CREAM)
	b.add_theme_color_override(&"font_disabled_color", Color(CREAM, 0.35))
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = RED if primary else Color(0.085, 0.08, 0.085, 0.90)
		if state == &"hover":
			box.bg_color = box.bg_color.lightened(0.10)
		elif state == &"pressed":
			box.bg_color = box.bg_color.lightened(0.28)
		elif state == &"disabled":
			box.bg_color.a = 0.5
		box.skew = Vector2(0.24, 0)
		box.set_border_width_all(3 if primary else 2)
		box.border_color = CREAM if primary else (Color(CREAM, 0.62) if state != &"disabled" else Color(CREAM, 0.2))
		box.content_margin_left = 34
		box.content_margin_right = 34
		box.content_margin_top = 12
		box.content_margin_bottom = 12
		b.add_theme_stylebox_override(state, box)
	b.pressed.connect(action)
	return b
