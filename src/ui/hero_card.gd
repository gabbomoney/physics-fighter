class_name HeroCard
extends Control
## The picture he sends to his friends: who he is, what they call him, how many he has beaten.

const SIZE := Vector2i(1080, 1350)
const LINK := "https://gabbomoney.github.io/physics-fighter/"

var photo: Texture2D
var story: Story


func _init(picture: Texture2D, s: Story) -> void:
	photo = picture
	story = s
	size = SIZE
	var rank := s.rank()
	_say("IL COLOSSEO", 34, 64, Style.CREAM, 0.85)
	_say((rank.name as String).to_upper(), 58, 1010, Style.GOLD)
	_say("in una vita sola", 32, 1212, Style.CREAM, 0.9)
	_say("%d vittorie     %d ricordi su %d     %d bracci%s" % [s.wins, Mementos.found(s), Mementos.all().size(), s.limbs, "o" if s.limbs == 1 else "a"], 27, 1264, Style.CREAM, 0.7)


func _say(words: String, tall: int, y: float, color: Color, alpha := 1.0) -> void:
	var l := Style.text(words, tall, Color(color, alpha), true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, y)
	l.size = Vector2(SIZE.x, tall * 1.4)
	add_child(l)


func _draw() -> void:
	draw_texture_rect(photo, Rect2(Vector2.ZERO, SIZE), false)
	var ink := Color(0.03, 0.02, 0.02)
	draw_polygon(PackedVector2Array([Vector2(0, 700), Vector2(1080, 700), Vector2(1080, 1010), Vector2(0, 1010)]), PackedColorArray([Color(ink, 0), Color(ink, 0), Color(ink, 0.88), Color(ink, 0.88)]))
	draw_rect(Rect2(0, 1010, 1080, 340), Color(ink, 0.88))
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1080, 0), Vector2(1080, 210), Vector2(0, 210)]), PackedColorArray([Color(ink, 0.7), Color(ink, 0.7), Color(ink, 0), Color(ink, 0)]))
	draw_rect(Rect2(26, 26, 1028, 1298), Style.GOLD, false, 5.0)
	draw_rect(Rect2(38, 38, 1004, 1274), Color(Style.GOLD, 0.5), false, 2.0)
	_letters((Gladiators.HERO.name as String).to_upper(), 128.0, 868.0, Style.CREAM)
	_letters("%d UOMINI" % story.best if story.best != 1 else "1 UOMO", 104.0, 1104.0, Style.RED.lightened(0.22))


func _letters(words: String, tall: float, y: float, color: Color) -> void:
	var wide := Lettering.width_of(words) * tall / Lettering.TALL
	Lettering.draw(self, words, Vector2((SIZE.x - wide) * 0.5, y), tall, color, 7.0)


## Hands the picture to the phone: the share sheet where there is one, a page to keep it otherwise.
static func send(picture: Image, words: String) -> void:
	var name := "druso.jpg"
	var data := picture.save_jpg_to_buffer(0.9)
	if not OS.has_feature("web"):
		var where := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS).path_join(name)
		picture.save_jpg(where, 0.9)
		OS.shell_show_in_file_manager(where)
		return
	JavaScriptBridge.eval("window.PF_SHARE&&PF_SHARE(%s,%s,%s,%s)" % [JSON.stringify(Marshalls.raw_to_base64(data)), JSON.stringify(name), JSON.stringify(words), JSON.stringify(LINK)])
