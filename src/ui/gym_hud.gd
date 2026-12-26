class_name GymHud
extends Control
## What must be seen while training: time or repetitions, points, and the one gauge of
## the exercise. Everything else is the body itself.

var gym: Gym
var leave: Callable
var _word := ""
var _color := Style.CREAM
var _age := 9.0
var _font: Font
var _exit: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = Style.display_font()
	_exit = Style.button("Esci", func() -> void: leave.call(), false, 20)
	add_child(_exit)


func exit_rect() -> Rect2:
	return _exit.get_global_rect().grow(8)


func pop(word: String, color: Color) -> void:
	_word = word
	_color = color
	_age = 0.0


func _process(dt: float) -> void:
	if not visible or gym == null:
		return
	_age += dt
	var r := Platform.safe_rect()
	_exit.position = Vector2(r.end.x - _exit.size.x - 26.0, r.position.y + 20.0)
	queue_redraw()


func _big(text: String, at: Vector2, tall: float, color: Color, middle := false) -> void:
	var w := Lettering.width_of(text) * tall / Lettering.TALL
	Lettering.draw(self, text, at - Vector2(w * 0.5 if middle else 0.0, 0.0), tall, color, 4.5)


func _say(text: String, at: Vector2, font_size: int, color := Style.CREAM, middle := false) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if middle:
		at.x -= w * 0.5
	draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 7, Style.INK)
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _draw() -> void:
	if gym == null:
		return
	var r := Platform.safe_rect()
	var mid := r.get_center().x
	var info: Dictionary = Career.TRAININGS[Career.TRAININGS.find_custom(func(t: Dictionary) -> bool: return t.id == gym.id)]
	_say(info.name, Vector2(r.position.x + 56, r.position.y + 48), 24, Style.GOLD)
	_big(str(gym.score), Vector2(r.position.x + 56, r.position.y + 62), 52.0, Style.CREAM)
	var amount := "0:%02d" % ceili(maxf(gym.left, 0.0)) if gym.id == &"bag" else str(int(gym.left))
	_big(amount, Vector2(mid, r.position.y + 24), 50.0, Style.CREAM, true)
	_say("secondi" if gym.id == &"bag" else {&"mitts": "colpi", &"rope": "salti", &"squat": "alzate"}[gym.id], Vector2(mid, r.position.y + 102), 19, Style.DIM, true)
	if gym._t < 0.0:
		_say(info.how, Vector2(mid, r.end.y - 120.0), 27, Style.CREAM, true)
	elif gym._t < 0.5:
		_big("VIA!", Vector2(mid, r.position.y + 140), 80.0, Style.GOLD, true)
	if _age < 0.75:
		var tall := 54.0 * (1.0 + 0.35 * exp(-_age * 16.0))
		_big(_word, Vector2(mid, r.position.y + 128), tall, Color(_color, clampf((0.75 - _age) * 5.0, 0.0, 1.0)), true)
	match gym.id:
		&"rope": _rope_gauge(mid, r)
		&"squat": _depth_gauge(r)


## Two marks closing in on the feet: tap when they meet.
func _rope_gauge(mid: float, r: Rect2) -> void:
	var y := r.end.y - 62.0
	draw_line(Vector2(mid - 260, y), Vector2(mid + 260, y), Color(1, 1, 1, 0.22), 6.0)
	draw_circle(Vector2(mid, y), 24.0, Color(Style.GOLD, 0.9 if gym._t - gym._hop < 0.12 else 0.35))
	draw_arc(Vector2(mid, y), 24.0, 0, TAU, 36, Style.CREAM, 3.0, true)
	if gym._stuck > 0.0 or gym._t < 0.0:
		return
	var away := gym._until_feet()
	if away > -0.05:
		for s: float in [-1.0, 1.0]:
			draw_circle(Vector2(mid + s * minf(away * 520.0, 260.0), y), 13.0, Style.CREAM)


func _depth_gauge(r: Rect2) -> void:
	var tall := 380.0
	var top := Vector2(r.end.x - 230.0, r.position.y + 150.0)
	draw_rect(Rect2(top - Vector2(5, 5), Vector2(74, tall + 10)), Style.INK)
	draw_rect(Rect2(top, Vector2(64, tall)), Color(0.12, 0.115, 0.11))
	var half := gym.zone_half()
	draw_rect(Rect2(top + Vector2(0, (gym._zone - half) * tall), Vector2(64, half * 2.0 * tall)), Color("4f9d4a"))
	draw_rect(Rect2(top + Vector2(0, (gym._zone - 0.02) * tall), Vector2(64, 0.04 * tall)), Color("8fe07f"))
	var y := top.y + gym._depth * tall
	draw_rect(Rect2(top.x - 16, y - 5, 96, 10), Style.CREAM)
