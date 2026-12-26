class_name Slab
extends BaseButton
## The slanted plate every screen is made of, drawn like the life bars: dark pen outside,
## cream line inside. With an action it is a button; without one it is a panel.

const INK := Color("0b0b0c")

var lean := 22.0
var fill := Color(0.085, 0.08, 0.085, 0.90)
var line := Style.CREAM
var pen := 3.5
var title := ""                        ## In the lettering of the game.
var title_size := 34.0
var title_color := Style.CREAM
var title_at := Vector2(-1, -1)        ## Negative x = centred, negative y = centred.
var picture: Texture2D
var icon := &""


static func make(size_px: Vector2, action := Callable()) -> Slab:
	var s := Slab.new()
	s.size = size_px
	s.custom_minimum_size = size_px
	s.focus_mode = Control.FOCUS_NONE
	if action.is_valid():
		s.pressed.connect(action)
	else:
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


## Text inside the plate, as a child so that it follows it.
func put(content: String, font_size: int, at: Vector2, color := Style.CREAM, bold := false, width := 0.0, align := HORIZONTAL_ALIGNMENT_LEFT, wrap := TextServer.AUTOWRAP_WORD) -> Label:
	var l := Style.text(content, font_size, color, bold)
	if width > 0.0:
		l.autowrap_mode = wrap
		l.clip_text = wrap == TextServer.AUTOWRAP_OFF
		l.custom_minimum_size.x = width
		l.size = Vector2(width, 0)
		l.horizontal_alignment = align
	l.position = at
	add_child(l)
	return l


func _outline(grow := 0.0) -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(lean, 0), Vector2(size.x, 0), Vector2(size.x - lean, size.y), Vector2(0, size.y)])
	if grow == 0.0:
		return p
	var bigger := Geometry2D.offset_polygon(p, grow, Geometry2D.JOIN_MITER)
	return bigger[0] if bigger.size() else p


func _draw() -> void:
	var mode := get_draw_mode()
	var face := fill
	if mode == DRAW_PRESSED or mode == DRAW_HOVER_PRESSED:
		face = fill.lightened(0.28)
	elif mode == DRAW_HOVER:
		face = fill.lightened(0.08)
	var edge := line
	if disabled:
		edge = Color(line, 0.30)
	if pen > 0.0:
		draw_colored_polygon(_outline(pen + 4.0), INK if not disabled else Color(INK, 0.5))
		draw_colored_polygon(_outline(pen), edge)
		draw_colored_polygon(_outline(), Color(INK, 1.0))
	draw_colored_polygon(_outline(), face)
	if picture:
		_draw_picture()
	if title != "":
		var tall := title_size
		var room := size.x - lean * 2.0 - 24.0
		var w := Lettering.width_of(title) * tall / Lettering.TALL
		if w > room:
			tall *= room / w
			w = room
		var at := Vector2(title_at.x if title_at.x >= 0.0 else (size.x - w) * 0.5, title_at.y if title_at.y >= 0.0 else (size.y - tall) * 0.5)
		Lettering.draw(self, title, at, tall, Color(title_color, 0.4) if disabled else title_color, clampf(tall * 0.11, 2.5, 6.0))
	if icon != &"":
		_draw_icon(Vector2(lean + 44.0, size.y * 0.5), Color(Style.GOLD, 0.4) if disabled else Style.GOLD)


## Fills the plate like a photograph in a frame: cropped, never stretched.
func _draw_picture() -> void:
	var pic := picture.get_size()
	var k := maxf(size.x / pic.x, size.y / pic.y)
	var shown := size / (pic * k)
	var from := Vector2((1.0 - shown.x) * 0.5, 0.0)
	var points := _outline()
	var uvs := PackedVector2Array()
	for p in points:
		uvs.append(from + p / size * shown)
	draw_polygon(points, PackedColorArray([Color.WHITE]), uvs, picture)
	# Darker toward the bottom, where the words are.
	var top := 0.52
	var y := size.y * top
	var dark := Color(0.03, 0.03, 0.04, 0.94)
	draw_polygon(PackedVector2Array([Vector2(lean * (1.0 - top), y), Vector2(size.x - lean * top, y), points[2], points[3]]),
		PackedColorArray([Color(dark, 0.0), Color(dark, 0.0), dark, dark]))


func _draw_icon(c: Vector2, color: Color) -> void:
	var w := 4.0
	match icon:
		&"sacco":
			draw_line(c + Vector2(0, -26), c + Vector2(0, -17), color, w, true)
			draw_rect(Rect2(c + Vector2(-10, -17), Vector2(20, 42)), color, false, w)
		&"corda":
			draw_arc(c + Vector2(0, 4), 15.0, 0.0, PI, 20, color, w, true)
			draw_line(c + Vector2(-15, 4), c + Vector2(-15, -20), color, w, true)
			draw_line(c + Vector2(15, 4), c + Vector2(15, -20), color, w, true)
		&"corsa":
			draw_polyline(PackedVector2Array([c + Vector2(-17, 13), c + Vector2(-17, -10), c + Vector2(-7, -13), c + Vector2(4, -1), c + Vector2(18, 5), c + Vector2(18, 13), c + Vector2(-19, 13)]), color, w, true)
		&"pesi":
			draw_line(c + Vector2(-9, 0), c + Vector2(9, 0), color, w, true)
			for s: float in [-1.0, 1.0]:
				draw_line(c + Vector2(10 * s, -16), c + Vector2(10 * s, 16), color, w, true)
				draw_line(c + Vector2(19 * s, -9), c + Vector2(19 * s, 9), color, w, true)
		&"arma":
			draw_line(c + Vector2(-13, 15), c + Vector2(16, -18), color, w, true)
			draw_line(c + Vector2(-13, 2), c + Vector2(1, 15), color, w, true)
		&"scudo":
			draw_arc(c, 18.0, 0, TAU, 28, color, w, true)
			draw_circle(c, 4.5, color)
		&"elmo":
			draw_arc(c + Vector2(0, 4), 15.0, PI, TAU, 20, color, w, true)
			draw_line(c + Vector2(-20, 5), c + Vector2(20, 5), color, w, true)
			draw_arc(c + Vector2(0, 2), 21.0, PI * 1.2, PI * 1.8, 14, color, w, true)
		&"corazza":
			draw_polyline(PackedVector2Array([c + Vector2(-14, -17), c + Vector2(-12, 17), c + Vector2(12, 17), c + Vector2(14, -17), c + Vector2(6, -11), c + Vector2(-6, -11), c + Vector2(-14, -17)]), color, w, true)
		&"braccio":
			for i in 3:
				draw_line(c + Vector2(-12, -13 + i * 13), c + Vector2(12, -13 + i * 13), color, 7.0, true)
		&"gambe":
			draw_polyline(PackedVector2Array([c + Vector2(-8, -18), c + Vector2(8, -18), c + Vector2(6, 17), c + Vector2(-6, 17), c + Vector2(-8, -18)]), color, w, true)


## A heading in the lettering of the game, without any plate.
static func heading(text: String, tall: float, color := Style.CREAM, room := 0.0) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var w := Lettering.width_of(text) * tall / Lettering.TALL
	if room > 0.0 and w > room:
		tall *= room / w
		w = room
	c.custom_minimum_size = Vector2(w, tall)
	c.draw.connect(func() -> void: Lettering.draw(c, text, Vector2.ZERO, tall, color, clampf(tall * 0.10, 3.0, 8.0)))
	return c
