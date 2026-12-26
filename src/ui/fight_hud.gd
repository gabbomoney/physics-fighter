class_name FightHud
extends Control
## Health, breath, rounds and clock, drawn directly: one control, no textures.

var rules: FightRules
var names: Array[String] = ["", ""]
var round_text := ""
var endless := false
var clock := 60.0
var _trail: Array[float] = [100.0, 100.0]
var _flash: Array[float] = [0.0, 0.0]
var _combo_pop: Array[float] = [0.0, 0.0]
var _font: Font


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = Style.display_font()


func flash(who: int) -> void:
	_flash[who] = 1.0


func pop_combo(who: int) -> void:
	_combo_pop[who] = 1.0


func _process(dt: float) -> void:
	if not visible or rules == null:
		return
	var real := dt / maxf(Engine.time_scale, 0.05)
	for who in 2:
		_trail[who] = maxf(move_toward(_trail[who], rules.health[who], real * 34.0), rules.health[who])
		_flash[who] = move_toward(_flash[who], 0.0, real * 4.0)
		_combo_pop[who] = move_toward(_combo_pop[who], 0.0, real * 5.0)
	queue_redraw()


func _draw() -> void:
	if rules == null:
		return
	var r := Platform.safe_rect()
	var mid := r.get_center().x
	var top := r.position.y + 20.0
	var width := minf(r.size.x * 0.5 - 86.0, 520.0)
	for who in 2:
		var dir := -1.0 if who == 0 else 1.0
		var inner := mid + dir * 66.0
		var color := Style.BLUE if who == 0 else Style.RED
		_bar(inner, top, dir, width, 26.0, 1.0, Color(0.05, 0.045, 0.04, 0.80))
		_bar(inner, top, dir, width, 26.0, _trail[who] / 100.0, Style.CREAM)
		_bar(inner, top, dir, width, 26.0, rules.health[who] / 100.0, color.lerp(Color.WHITE, _flash[who] * 0.7))
		_bar(inner, top + 32.0, dir, width * 0.62, 9.0, 1.0, Color(0.05, 0.045, 0.04, 0.70))
		var tired := rules.stamina[who] < 0.22
		_bar(inner, top + 32.0, dir, width * 0.62, 9.0, rules.stamina[who], Style.RED if tired and fmod(Time.get_ticks_msec() / 160.0, 2.0) > 1.0 else Style.GOLD)
		var label := names[who].to_upper()
		var text_width := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var x := inner + dir * width - (0.0 if who == 0 else text_width)
		_text(label, Vector2(x, top + 58.0), 24, Style.CREAM)
		if rules.combo[who] >= 2:
			var size := int(58.0 + 26.0 * _combo_pop[who])
			var text := "×%d" % rules.combo[who]
			var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			_text(text, Vector2(r.position.x + 34.0 if who == 0 else r.end.x - 34.0 - w, top + 150.0), size, Style.GOLD)
		if rules.counter_left[who] > 0.0 and who == 0:
			_text("CONTRATTACCO", Vector2(r.position.x + 34.0, top + 96.0), 26, Style.GOLD)
	var left := ceili(clock)
	var seconds := "%d:%02d" % [left / 60, left % 60] if not endless else "—"
	var sw := _font.get_string_size(seconds, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	_text(seconds, Vector2(mid - sw * 0.5, top + 26.0), 40, Style.RED if clock < 10.0 and not endless else Style.CREAM)
	var rw := _font.get_string_size(round_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	_text(round_text, Vector2(mid - rw * 0.5, top + 52.0), 19, Style.DIM)


func _bar(inner: float, y: float, dir: float, width: float, height: float, amount: float, color: Color) -> void:
	if amount <= 0.0:
		return
	var skew := 0.0
	var a := inner
	var b := inner + dir * width * clampf(amount, 0.0, 1.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(a + skew * 0.5, y), Vector2(b + skew * 0.5, y), Vector2(b - skew * 0.5, y + height), Vector2(a - skew * 0.5, y + height)]), color)


func _text(text: String, at: Vector2, size: int, color: Color) -> void:
	draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(size / 5, 6), Style.INK)
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
