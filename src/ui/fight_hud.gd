class_name FightHud
extends Control
## Health, breath, rounds and clock. Two slanted bars with the clock wedged between them,
## as drawn by the author, in the lettering of the game.

const HEIGHT := 40.0
const SLANT := 30.0
const CLOCK_ROOM := 104.0       ## Half of the gap between the bars.

var rules: FightRules
var names: Array[String] = ["", ""]
var round_text := ""
var endless := false
var badge := "KO"
var clock := 60.0
var tip := ""                    ## A line of advice, while it is useful.
var _trail: Array[float] = [100.0, 100.0]
var _flash: Array[float] = [0.0, 0.0]
var _jolt: Array[float] = [0.0, 0.0]
var _combo_pop: Array[float] = [0.0, 0.0]
var _font: Font
var _t := 0.0
var _words := ""                 ## What the other man is saying.
var _words_age := 99.0
## What fills the bars is on a sheet of its own: it changes all the time and is a handful of
## shapes. Frames, names and lettering are many, and are drawn again only when they change.
var _bars: Control
var _shown := []
var _shown_bars := []
var _rest := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = Style.display_font()
	_bars = Control.new()
	_bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bars)
	_bars.draw.connect(_draw_bars)


func flash(who: int) -> void:
	_flash[who] = 1.0
	_jolt[who] = 1.0


func speak(words: String) -> void:
	_words = words
	_words_age = 0.0


func pop_combo(who: int) -> void:
	_combo_pop[who] = 1.0


func _process(dt: float) -> void:
	if not visible or rules == null:
		return
	var real := dt / maxf(Engine.time_scale, 0.05)
	_t += real
	_words_age += real
	for who in 2:
		_trail[who] = maxf(move_toward(_trail[who], rules.health[who], real * 34.0), rules.health[who])
		_flash[who] = move_toward(_flash[who], 0.0, real * 4.0)
		_jolt[who] = move_toward(_jolt[who], 0.0, real * 5.0)
		_combo_pop[who] = move_toward(_combo_pop[who], 0.0, real * 5.0)
	_rest -= real
	if _rest > 0.0:
		return
	var urgent := clock < 10.0 and not endless
	var now := [size, Platform.safe_rect(), names, badge, round_text, tip, ceili(clock), endless, snappedf(fposmod(clock, 1.0), 0.05) if urgent else 0.0, snappedf(_jolt[0], 0.05), snappedf(_jolt[1], 0.05),
		rules.combo[0], rules.combo[1], snappedf(_combo_pop[0], 0.05), snappedf(_combo_pop[1], 0.05), rules.counter_left[0] > 0.0, _words if _words_age < 3.3 else "", snappedf(minf(_words_age, 0.2), 0.03) if _words_age < 2.7 else snappedf(minf(_words_age, 3.3), 0.03)]
	if now != _shown:
		_shown = now.duplicate(true)
		queue_redraw()
	var low := rules.health[0] < 26.0 or rules.health[1] < 26.0 or rules.stamina[0] < 0.22 or rules.stamina[1] < 0.22
	var bars := [size, Platform.safe_rect(), snappedf(_jolt[0], 0.05), snappedf(_jolt[1], 0.05), snappedf(_t, 0.05) if low else 0.0]
	for who in 2:
		bars.append_array([snappedf(rules.health[who], 0.2), snappedf(_trail[who], 0.2), snappedf(rules.stamina[who], 0.008), snappedf(_flash[who], 0.05)])
	if bars != _shown_bars:
		_shown_bars = bars
		_bars.queue_redraw()
		_rest = 0.030 if Platform.is_mobile else 0.0


func _draw() -> void:
	if rules == null:
		return
	var r := Platform.safe_rect()
	var mid := r.get_center().x
	var top := r.position.y + 20.0
	var width := minf(r.size.x * 0.5 - CLOCK_ROOM - 34.0, 560.0)
	for who in 2:
		var y := top + 4.0 * _jolt[who] * sin(_t * 90.0)
		_frame(who, mid, y, width, HEIGHT, 7.0)
		_fill(self, who, mid, y, width, HEIGHT, 1.0, Color(0.09, 0.085, 0.08, 0.92))
		_frame(who, mid, y + HEIGHT + 11.0, width * 0.60, 9.0, 4.0)
		_fill(self, who, mid, y + HEIGHT + 11.0, width * 0.60, 9.0, 1.0, Color(0.09, 0.085, 0.08, 0.92))
		var label := names[who].to_upper()
		var text_width := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
		var outer := mid + (-1.0 if who == 0 else 1.0) * (CLOCK_ROOM + width)
		_text(label, Vector2(outer if who == 0 else outer - text_width, top + HEIGHT + 30.0), 23, Style.CREAM)
		if rules.combo[who] >= 2:
			var tall := 56.0 + 26.0 * _combo_pop[who]
			var text := "X%d" % rules.combo[who]
			var w := Lettering.width_of(text) * tall / Lettering.TALL
			Lettering.draw(self, text, Vector2(r.position.x + 34.0 if who == 0 else r.end.x - 34.0 - w, top + 104.0), tall, Style.GOLD, 5.0)
		if rules.counter_left[who] > 0.0 and who == 0:
			Lettering.draw(self, "ORA!", Vector2(r.position.x + 34.0, top + 104.0 + (92.0 if rules.combo[0] >= 2 else 0.0)), 46.0, Style.CREAM, 5.0)
	if _words_age < 3.2:
		# A slanted strip under his name, as if he said it through the gumshield.
		var a := smoothstep(0.0, 0.14, _words_age) * smoothstep(3.2, 2.8, _words_age)
		var said := "«%s»" % _words
		var letters := 24
		var wide := _font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x + 52.0
		if wide > width:      # Never over the button that stops the fight.
			letters = maxi(int(24.0 * (width - 52.0) / (wide - 52.0)), 17)
			wide = _font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x + 52.0
		var x := mid + CLOCK_ROOM + width - wide + 30.0 * (1.0 - a)
		var y := top + HEIGHT + 50.0
		draw_colored_polygon(PackedVector2Array([Vector2(x + 14, y), Vector2(x + wide + 14, y), Vector2(x + wide, y + 42), Vector2(x, y + 42)]), Color(Style.CREAM, a))
		draw_string(_font, Vector2(x + 28, y + 30), said, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color(Style.INK, a))
	if tip != "":
		var wide := _font.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 56.0
		var x := mid - wide * 0.5
		var y := r.end.y - 58.0
		draw_colored_polygon(PackedVector2Array([Vector2(x + 14, y), Vector2(x + wide + 14, y), Vector2(x + wide, y + 42), Vector2(x, y + 42)]), Color(Style.GOLD, 0.94))
		draw_string(_font, Vector2(x + 34, y + 30), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Style.INK)
	var left := ceili(clock)
	if endless:
		Lettering.draw(self, badge, Vector2(mid - Lettering.width_of(badge) * 2.2, top - 2.0), 44.0, Style.CREAM, 4.5)
	else:
		var seconds := "%d:%02d" % [left / 60, left % 60]
		var urgent := clock < 10.0
		var tall := 44.0 + (5.0 * (1.0 - fposmod(clock, 1.0)) if urgent else 0.0)
		var w := Lettering.width_of(seconds) * tall / Lettering.TALL
		Lettering.draw(self, seconds, Vector2(mid - w * 0.5, top + HEIGHT * 0.5 - tall * 0.5), tall, Style.RED.lightened(0.12) if urgent else Style.CREAM, 4.5)
	var rw := _font.get_string_size(round_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	_text(round_text, Vector2(mid - rw * 0.5, top + HEIGHT + 24.0), 18, Style.DIM)


func _draw_bars() -> void:
	if rules == null:
		return
	var r := Platform.safe_rect()
	var mid := r.get_center().x
	var top := r.position.y + 20.0
	var width := minf(r.size.x * 0.5 - CLOCK_ROOM - 34.0, 560.0)
	for who in 2:
		var y := top + 4.0 * _jolt[who] * sin(_t * 90.0)
		var color := Style.BLUE if who == 0 else Style.RED
		if rules.health[who] < 26.0:
			color = color.lerp(Style.CREAM, 0.35 + 0.35 * sin(_t * 9.0))
		_fill(_bars, who, mid, y, width, HEIGHT, _trail[who] / 100.0, Style.CREAM)
		var full := color.lerp(Color.WHITE, _flash[who] * 0.7)
		_fill(_bars, who, mid, y, width, HEIGHT, rules.health[who] / 100.0, full.darkened(0.18))
		_fill(_bars, who, mid, y, width, HEIGHT, rules.health[who] / 100.0, full, 0.56)
		# Breath: the thin one underneath.
		var tired := rules.stamina[who] < 0.22
		_fill(_bars, who, mid, y + HEIGHT + 11.0, width * 0.60, 9.0, rules.stamina[who], Style.RED if tired and fmod(_t * 6.0, 2.0) > 1.0 else Style.GOLD)


## Corners of a bar. Both inner ends lean the same way, like the strokes of a "/".
func _shape(who: int, mid: float, y: float, width: float, height: float, amount: float) -> PackedVector2Array:
	var lean := SLANT * height / HEIGHT
	var shift := (SLANT * (y - (Platform.safe_rect().position.y + 20.0)) / HEIGHT) if height < 20.0 else 0.0
	if who == 0:
		var inner := mid - CLOCK_ROOM - shift
		var outer := inner - width * amount
		var cut := lean if amount < 0.999 else 0.0
		return PackedVector2Array([Vector2(outer + cut, y), Vector2(inner + lean, y), Vector2(inner, y + height), Vector2(outer, y + height)])
	var inner := mid + CLOCK_ROOM - shift
	var outer := inner + width * amount
	var cut := 0.0 if amount < 0.999 else lean
	return PackedVector2Array([Vector2(inner, y), Vector2(outer, y), Vector2(outer - (lean if amount < 0.999 else 0.0), y + height), Vector2(inner - lean, y + height)])


func _fill(on: CanvasItem, who: int, mid: float, y: float, width: float, height: float, amount: float, color: Color, part := 1.0) -> void:
	if amount * width < SLANT * 0.6:
		return
	var p := _shape(who, mid, y, width, height, clampf(amount, 0.0, 1.0))
	if part < 1.0:                       # Only the upper, brighter band.
		p[2] = p[1].lerp(p[2], part)
		p[3] = p[0].lerp(p[3], part)
	on.draw_colored_polygon(p, color)


## Thick pen outline: dark outside, a cream line inside.
func _frame(who: int, mid: float, y: float, width: float, height: float, pen: float) -> void:
	var p := _shape(who, mid, y, width, height, 1.0)
	for ring: Array in [[pen, Style.INK], [pen * 0.55, Style.CREAM]]:
		for q in Geometry2D.offset_polygon(p, ring[0], Geometry2D.JOIN_MITER):
			draw_colored_polygon(q, ring[1])


func _text(text: String, at: Vector2, font_size: int, color: Color) -> void:
	draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(font_size / 5, 6), Style.INK)
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
