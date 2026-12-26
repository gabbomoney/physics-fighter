class_name Banner
extends Control
## Big words over the fight. Letters are thrown in one after the other and stay crooked.

var _text := ""
var _color := Style.CREAM
var _age := 0.0
var _life := 0.0
var _tilt: Array[float] = []
var _size := 150.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## heavy: a knockout. Bigger, slower, and it shakes.
func put(text: String, seconds: float, color: Color, size_px := 150.0) -> void:
	_text = text.to_upper()
	_color = color
	_age = 0.0
	_life = seconds
	_size = size_px
	_tilt.clear()
	for i in _text.length():
		_tilt.append(randf_range(-0.07, 0.07))
	queue_redraw()


func wipe() -> void:
	_text = ""
	queue_redraw()


func _process(dt: float) -> void:
	if _text == "":
		return
	_age += dt / maxf(Engine.time_scale, 0.05)
	if _age > _life + 0.30:
		_text = ""
	queue_redraw()


func _draw() -> void:
	if _text == "":
		return
	var view := get_viewport_rect().size
	var room := view.x * 0.74
	var tall := minf(_size, room / maxf(Lettering.width_of(_text), 1.0) * Lettering.TALL)
	var k := tall / Lettering.TALL
	var x := view.x * 0.5 - Lettering.width_of(_text) * k * 0.5
	var y := view.y * (0.40 if tall > 220.0 else 0.255) - tall * 0.5
	var step := minf(0.13, 0.30 / maxf(_text.length(), 1.0)) if _text.length() > 2 else 0.17
	var gone := clampf((_age - _life) / 0.22, 0.0, 1.0)
	for i in _text.length():
		var c := _text[i]
		var wide := Lettering._advance(c) * k
		var u := clampf((_age - i * step) / 0.13, 0.0, 1.0)
		if u > 0.0:
			var since := _age - i * step - 0.13
			var bump := 0.10 * exp(-since * 16.0) * cos(since * 52.0) if since > 0.0 else 0.0
			var zoom := lerpf(2.7, 1.0, 1.0 - pow(1.0 - u, 2.2)) * (1.0 - bump) * lerpf(1.0, 0.90, gone)
			var middle := Vector2(x + wide * 0.5 - Lettering.GAP * k * 0.5, y + tall * 0.5 + (tall * 0.035 if i % 2 else -tall * 0.02))
			var t := Transform2D(_tilt[i] + (1.0 - u) * 0.25 * (1.0 if i % 2 else -1.0), middle) * Transform2D(0.0, Vector2(k, k) * zoom, 0.0, Vector2.ZERO) * Transform2D(0.0, -Vector2(wide / k - Lettering.GAP, Lettering.TALL) * 0.5)
			var a := minf(u * 1.6, 1.0) * (1.0 - gone)
			var drop := Transform2D(0.0, Vector2(tall * 0.035, tall * 0.055)) * t
			Lettering.glyph(self, c, drop, Color(Style.INK, 0.55 * a), 0.62, Color(Style.INK, 0.55 * a))
			Lettering.glyph(self, c, t, Color(_color, a), 0.62, Color(Style.INK, a))
		x += wide
