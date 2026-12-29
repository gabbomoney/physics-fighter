class_name Lettering
extends RefCounted
## The lettering of the game, traced from the author's own sketch of "KO": wide slabs,
## waists that pinch in, triangular holes. Letters are shapes, not a font: ten units tall,
## each edge longer than a hand's width bends inward, as in the drawing.

const TALL := 10.0
const GAP := 0.75

## char -> [width, [outlines...], [holes...]]
const GLYPHS := {
	"K": [7.7, [[0.78, 0.96, 4.08, 0.0, 3.15, 5.35, 5.55, 0.90, 7.31, 1.73, 4.0, 5.81, 7.67, 5.94, 5.84, 9.10, 3.0, 7.36, 3.75, 9.48, 0.0, 10.0, 1.34, 5.8]], []],
	"O": [7.0, [[0.25, 0.12, 7.0, 0.0, 6.55, 9.9, 0.0, 9.7]], [[3.45, 2.9, 4.45, 6.9, 2.55, 6.75]]],
	"0": [7.0, [[0.9, 0.1, 6.0, 0.0, 7.0, 1.3, 6.8, 8.8, 5.9, 10.0, 0.9, 9.9, 0.0, 8.7, 0.1, 1.3]], [[3.55, 2.4, 4.6, 7.4, 2.5, 7.2]]],
	"A": [7.6, [[2.1, 0.0, 5.3, 0.2, 7.6, 10.0, 4.8, 9.8, 4.5, 8.0, 3.0, 8.0, 2.7, 10.0, 0.0, 9.8]], [[3.75, 3.3, 4.3, 5.9, 3.2, 5.9]]],
	"B": [7.0, [[0.0, 0.0, 5.4, 0.1, 6.8, 1.6, 6.1, 4.5, 7.0, 6.1, 6.5, 9.0, 5.0, 10.0, 0.0, 10.0]], [[2.6, 2.0, 4.3, 2.5, 2.6, 3.8], [2.6, 6.2, 4.6, 6.8, 2.6, 8.1]]],
	"C": [6.9, [[0.9, 0.0, 6.8, 0.2, 6.3, 3.1, 3.2, 2.9, 2.9, 7.1, 6.5, 6.9, 6.9, 10.0, 0.7, 10.0, 0.0, 8.6, 0.1, 1.4]], []],
	"D": [7.1, [[0.0, 0.0, 4.9, 0.0, 7.1, 2.4, 6.9, 7.7, 4.7, 10.0, 0.0, 10.0]], [[2.8, 3.0, 4.6, 5.2, 2.8, 7.0]]],
	"E": [6.6, [[0.1, 0.0, 6.5, 0.0, 6.0, 2.8, 2.9, 2.6, 2.9, 3.8, 5.4, 3.7, 5.0, 6.3, 2.9, 6.1, 2.9, 7.3, 6.2, 7.1, 6.6, 10.0, 0.0, 10.0]], []],
	"F": [6.4, [[0.2, 0.0, 6.4, 0.0, 5.9, 2.9, 3.0, 2.7, 3.0, 4.1, 5.4, 4.0, 5.0, 6.7, 3.0, 6.5, 3.2, 10.0, 0.0, 9.8]], []],
	"G": [7.2, [[0.9, 0.0, 6.8, 0.1, 6.4, 2.9, 3.0, 2.8, 2.8, 7.3, 4.4, 7.3, 4.4, 6.3, 3.5, 6.2, 3.8, 4.3, 7.2, 4.4, 7.0, 10.0, 0.7, 10.0, 0.0, 8.6, 0.1, 1.4]], []],
	"H": [7.3, [[0.2, 0.0, 3.0, 0.1, 2.9, 3.8, 4.5, 3.8, 4.5, 0.0, 7.3, 0.1, 7.1, 10.0, 4.4, 9.9, 4.5, 6.4, 2.9, 6.4, 3.1, 10.0, 0.0, 9.9]], []],
	"I": [3.4, [[0.1, 0.1, 3.3, 0.0, 2.9, 5.0, 3.4, 10.0, 0.0, 9.9, 0.5, 5.0]], []],
	"L": [6.4, [[0.2, 0.0, 3.1, 0.1, 2.9, 7.1, 6.0, 6.9, 6.4, 10.0, 0.0, 10.0]], []],
	"M": [9.1, [[0.2, 0.0, 2.9, 0.0, 4.5, 4.2, 6.1, 0.0, 8.8, 0.0, 9.1, 10.0, 6.4, 9.9, 6.3, 5.0, 4.5, 8.6, 2.8, 5.0, 2.7, 10.0, 0.0, 9.9]], []],
	"N": [7.4, [[0.2, 0.0, 2.7, 0.0, 4.8, 4.8, 4.7, 0.1, 7.4, 0.0, 7.2, 10.0, 4.7, 10.0, 2.7, 5.4, 2.8, 10.0, 0.0, 9.9]], []],
	"P": [7.0, [[0.2, 0.0, 5.6, 0.0, 7.0, 1.8, 6.6, 5.3, 5.0, 6.8, 3.0, 6.8, 3.2, 10.0, 0.0, 9.9]], [[2.8, 2.0, 4.7, 3.1, 2.8, 4.7]]],
	"R": [7.5, [[0.2, 0.0, 5.6, 0.0, 7.0, 1.8, 6.4, 4.8, 5.2, 5.8, 7.5, 9.8, 4.4, 10.0, 3.0, 7.0, 3.1, 10.0, 0.0, 9.9]], [[2.8, 2.0, 4.6, 3.0, 2.8, 4.4]]],
	"S": [6.9, [[1.0, 0.0, 6.6, 0.1, 6.1, 2.9, 2.9, 2.7, 2.9, 3.7, 6.0, 3.8, 6.9, 5.0, 6.6, 9.0, 5.4, 10.0, 0.0, 10.0, 0.4, 7.1, 3.9, 7.2, 3.9, 6.3, 1.1, 6.2, 0.1, 5.0, 0.0, 1.2]], []],
	"T": [7.2, [[0.0, 0.0, 7.2, 0.1, 6.7, 3.0, 4.9, 2.8, 5.2, 10.0, 2.0, 9.9, 2.4, 2.8, 0.4, 3.0]], []],
	"U": [7.3, [[0.0, 0.0, 2.8, 0.1, 2.9, 7.0, 4.4, 7.0, 4.5, 0.0, 7.3, 0.1, 7.0, 8.8, 5.8, 10.0, 1.2, 10.0, 0.1, 8.8]], []],
	"V": [7.6, [[0.0, 0.0, 2.8, 0.1, 3.8, 5.6, 4.8, 0.0, 7.6, 0.1, 5.3, 10.0, 2.4, 10.0]], []],
	"X": [7.8, [[0.0, 0.0, 2.9, 0.1, 3.9, 2.8, 4.9, 0.0, 7.8, 0.1, 5.6, 5.0, 7.8, 10.0, 4.8, 9.9, 3.9, 7.2, 2.9, 10.0, 0.0, 9.9, 2.2, 5.0]], []],
	"Z": [6.9, [[0.2, 0.0, 6.8, 0.1, 6.6, 2.8, 3.6, 7.1, 6.9, 6.9, 6.6, 10.0, 0.0, 10.0, 0.1, 7.3, 3.0, 2.9, 0.0, 3.0]], []],
	"1": [5.7, [[0.6, 1.6, 3.0, 0.0, 4.4, 0.0, 4.2, 7.4, 5.6, 7.3, 5.7, 10.0, 0.0, 9.9, 0.1, 7.4, 1.6, 7.4, 1.6, 3.4, 0.3, 3.8]], []],
	"2": [7.0, [[1.0, 0.0, 5.8, 0.0, 6.9, 1.4, 6.4, 4.6, 3.6, 7.1, 6.7, 6.9, 7.0, 10.0, 0.0, 10.0, 0.1, 7.2, 3.9, 3.8, 3.9, 2.8, 0.3, 3.0, 0.1, 1.0]], []],
	"3": [6.8, [[0.2, 0.0, 5.8, 0.0, 6.8, 1.2, 6.3, 4.3, 5.4, 5.0, 6.6, 5.8, 6.8, 8.8, 5.6, 10.0, 0.0, 10.0, 0.3, 7.2, 3.8, 7.3, 3.8, 6.2, 1.5, 6.1, 1.5, 3.9, 3.7, 3.8, 3.7, 2.7, 0.0, 2.9]], []],
	"4": [6.8, [[2.5, 0.0, 5.4, 0.1, 5.3, 5.0, 6.8, 4.9, 6.6, 7.5, 5.3, 7.4, 5.5, 10.0, 2.7, 9.9, 2.8, 7.4, 0.0, 7.4, 0.1, 5.0]], []],
	"5": [6.9, [[0.3, 0.0, 6.5, 0.0, 6.1, 2.8, 3.0, 2.7, 3.0, 3.7, 5.8, 3.8, 6.9, 5.0, 6.6, 8.8, 5.4, 10.0, 0.0, 10.0, 0.3, 7.2, 3.9, 7.2, 3.9, 6.3, 0.2, 6.2]], []],
	"6": [6.9, [[1.2, 0.0, 6.3, 0.0, 5.9, 2.8, 2.9, 2.7, 2.8, 3.8, 5.8, 3.8, 6.9, 5.0, 6.7, 8.8, 5.6, 10.0, 1.2, 10.0, 0.0, 8.7, 0.1, 1.3]], [[2.9, 6.0, 4.4, 6.9, 2.9, 8.0]]],
	"7": [6.8, [[0.0, 0.0, 6.8, 0.1, 6.7, 2.6, 4.2, 10.0, 1.1, 9.9, 3.5, 2.9, 0.1, 3.1]], []],
	"8": [7.0, [[1.2, 0.0, 5.8, 0.0, 6.9, 1.3, 6.3, 4.6, 7.0, 5.8, 6.8, 8.8, 5.6, 10.0, 1.3, 10.0, 0.1, 8.8, 0.0, 5.8, 0.6, 4.6, 0.0, 1.3]], [[3.4, 1.8, 4.2, 3.8, 2.7, 3.7], [3.4, 5.9, 4.3, 8.2, 2.6, 8.1]]],
	"9": [6.9, [[5.7, 10.0, 0.6, 10.0, 1.0, 7.2, 4.0, 7.3, 4.1, 6.2, 1.1, 6.2, 0.0, 5.0, 0.2, 1.2, 1.3, 0.0, 5.7, 0.0, 6.9, 1.3, 6.8, 8.7]], [[4.0, 4.1, 2.5, 3.1, 4.0, 2.0]]],
	":": [2.6, [[0.2, 1.9, 2.5, 2.0, 2.4, 4.2, 0.1, 4.1], [0.2, 6.2, 2.5, 6.1, 2.6, 8.5, 0.0, 8.4]], []],
	"Y": [7.6, [[0.0, 0.0, 2.9, 0.1, 3.8, 3.0, 4.8, 0.0, 7.6, 0.1, 5.3, 6.0, 5.4, 10.0, 2.4, 9.9, 2.4, 6.0]], []],
	"J": [6.2, [[3.0, 0.0, 6.2, 0.1, 6.0, 8.6, 4.8, 10.0, 0.6, 9.9, 0.0, 6.4, 2.4, 6.2, 2.7, 7.6, 3.3, 7.5]], []],
	"W": [9.6, [[0.0, 0.0, 2.7, 0.1, 3.3, 5.4, 4.1, 1.6, 5.6, 1.6, 6.4, 5.4, 6.9, 0.0, 9.6, 0.1, 7.8, 10.0, 5.7, 9.9, 4.85, 6.6, 3.9, 9.9, 1.8, 10.0]], []],
	"Q": [7.6, [[0.25, 0.12, 7.0, 0.0, 6.7, 7.9, 7.6, 10.4, 4.8, 9.8, 0.0, 9.7]], [[3.45, 2.9, 4.45, 6.9, 2.55, 6.75]]],
	".": [2.4, [[0.1, 7.5, 2.3, 7.4, 2.4, 10.0, 0.0, 9.9]], []],
	"'": [2.0, [[0.1, 0.0, 2.0, 0.1, 1.5, 3.4, 0.4, 3.3]], []],
	"-": [4.0, [[0.1, 4.1, 4.0, 4.0, 3.9, 6.2, 0.0, 6.1]], []],
	"?": [6.4, [[0.0, 0.2, 5.2, 0.0, 6.4, 1.6, 6.1, 4.2, 4.2, 6.2, 1.9, 6.3, 2.1, 4.2, 3.6, 3.3, 3.4, 2.5, 0.3, 2.8], [1.8, 7.4, 4.2, 7.3, 4.2, 10.0, 1.6, 9.9]], []],
	"!": [3.2, [[0.0, 0.0, 3.2, 0.1, 2.5, 6.2, 0.7, 6.2], [0.4, 7.4, 2.8, 7.3, 2.9, 10.0, 0.2, 9.9]], []],
}

static var _cache := {}


## Capitals have no accents here: names from everywhere still have to be written.
const PLAIN := {"À": "A", "Á": "A", "Â": "A", "Ä": "A", "È": "E", "É": "E", "Ê": "E", "Ì": "I", "Í": "I", "Ò": "O", "Ó": "O", "Ö": "O", "Ù": "U", "Ú": "U", "Ü": "U", "Ñ": "N", "Š": "S", "Ž": "Z", "Ć": "C", "Č": "C"}


static func width_of(text: String) -> float:
	var w := 0.0
	for c in text:
		w += _advance(c)
	return maxf(w - GAP, 0.0)


static func _advance(c: String) -> float:
	c = PLAIN.get(c, c)
	return (GLYPHS[c][0] if GLYPHS.has(c) else 3.2) + GAP


## Draws text whose top left corner is `at`. border in pixels.
static func draw(on: CanvasItem, text: String, at: Vector2, height: float, color: Color, border := 6.0, ink := Style.INK) -> void:
	var k := height / TALL
	var x := at.x
	for c in text:
		glyph(on, c, Transform2D(0.0, Vector2(k, k), 0.0, Vector2(x, at.y)), color, border / k, ink)
		x += _advance(c) * k


## One letter through any transform. border in letter units.
static func glyph(on: CanvasItem, c: String, t: Transform2D, color: Color, border: float, ink := Style.INK) -> void:
	c = PLAIN.get(c, c)
	if not GLYPHS.has(c):
		return
	var key := "%s%.1f" % [c, border]
	if not _cache.has(key):
		_cache[key] = _build(c, border)
	var g: Dictionary = _cache[key]
	on.draw_set_transform_matrix(t)
	for p: PackedVector2Array in g.edge:
		on.draw_colored_polygon(p, ink)
	for p: PackedVector2Array in g.face:
		on.draw_colored_polygon(p, color)
	# Lower half in shade: a slab with some weight.
	var shade := color.darkened(0.16)
	shade.a = color.a
	for p: PackedVector2Array in g.low:
		on.draw_colored_polygon(p, shade)
	for p: PackedVector2Array in g.hole:
		on.draw_colored_polygon(p, ink)
	on.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _build(c: String, border: float) -> Dictionary:
	var out := {edge = [], face = [], low = [], hole = []}
	for raw: Array in GLYPHS[c][1]:
		var shape := _bend(raw)
		out.face.append(shape)
		out.edge.append_array(_solid(Geometry2D.offset_polygon(shape, border, Geometry2D.JOIN_MITER)))
		var band := PackedVector2Array([Vector2(-2, 5.9), Vector2(12, 5.1), Vector2(12, 12), Vector2(-2, 12)])
		out.low.append_array(_solid(Geometry2D.intersect_polygons(shape, band)))
	for raw: Array in GLYPHS[c][2]:
		var points := PackedVector2Array()
		for i in range(0, raw.size(), 2):
			points.append(Vector2(raw[i], raw[i + 1]))
		out.hole.append(points)
	return out


static func _solid(list: Array) -> Array:
	return list.filter(func(p: PackedVector2Array) -> bool: return p.size() >= 3 and not Geometry2D.triangulate_polygon(p).is_empty())


## Long edges sag toward the inside of the letter.
static func _bend(raw: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0, raw.size(), 2):
		p.append(Vector2(raw[i], raw[i + 1]))
	var inward := -1.0 if Geometry2D.is_polygon_clockwise(p) else 1.0
	var out := PackedVector2Array()
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		out.append(a)
		var d := b - a
		if d.length() > 2.9:
			var side := Vector2(-d.y, d.x).normalized() * inward
			var sag := minf(d.length() * 0.060, 0.55)
			for k in range(1, 5):
				var u := k / 5.0
				out.append(a.lerp(b, u) + side * sag * 4.0 * u * (1.0 - u))
	return out
