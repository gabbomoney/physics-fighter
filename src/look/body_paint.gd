class_name BodyPaint
extends RefCounted
## Fine details painted on the atlas once: tattoos on the skin, prints on the clothes.

const SIZE := 512
const PIPING := Color("d9a520")
const SILVER := Color("c9ced6")
const INK := Color(0.045, 0.06, 0.075, 0.80)


static func texture(b: Build) -> ImageTexture:
	var size := SIZE * 2 if b.tattoo == 3 else SIZE
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var skin: Color = Build.SKINS[b.skin]
	if b.top == 0:
		for s: float in [-1.0, 1.0]:
			var at := BodyMesh._uv(BodyMesh.TORSO, BodyMesh.TORSO_Y, deg_to_rad(s * 33.0), 1.352) * size
			_dot(img, at, 5.0 * size / SIZE, Color(skin.r * 0.62, skin.g * 0.42, skin.b * 0.40, 0.8))
	if b.tattoo == 3:
		_number(img, b)
	elif b.tattoo > 0:
		_sleeve(img, BodyMesh.ARM[1], 1.22, 1.45)
	if b.tattoo == 2:
		_sleeve(img, BodyMesh.ARM[0], 0.97, 1.13)
		_chest(img)
	if b.chain:
		_chain(img)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _dot(img: Image, at: Vector2, radius: float, color: Color) -> void:
	for y in range(int(at.y - radius - 1), int(at.y + radius + 2)):
		for x in range(int(at.x - radius - 1), int(at.x + radius + 2)):
			var k := clampf(radius - Vector2(x + 0.5, y + 0.5).distance_to(at) + 0.5, 0.0, 1.0)
			if k > 0.0:
				img.set_pixel(x, y, Color(color.r, color.g, color.b, color.a * k))


static func _each(size: int, region: Rect2, range_y: Vector2, from: float, to: float, paint: Callable) -> void:
	var y0 := int((region.position.y + (from - range_y.x) / (range_y.y - range_y.x) * region.size.y) * size)
	var y1 := int((region.position.y + (to - range_y.x) / (range_y.y - range_y.x) * region.size.y) * size)
	for y in range(y0, y1):
		for x in range(int(region.position.x * size), int(region.end.x * size)):
			var u := ((x + 0.5) / size - region.position.x) / region.size.x
			paint.call(x, y, (u - 0.5) * TAU, float(y - y0) / maxf(y1 - y0, 1.0))


## Interlocking blades around a limb.
static func _sleeve(img: Image, region: Rect2, from: float, to: float) -> void:
	_each(img.get_width(), region, BodyMesh.ARM_Y, from, to, func(x: int, y: int, angle: float, t: float) -> void:
		var wave := absf(fposmod(angle / TAU * 3.0 + sin(t * 8.0) * 0.30, 1.0) - 0.5) * 2.0
		var blade := 0.16 + 0.34 * absf(sin(t * PI * 2.5))
		var k := clampf((blade - wave) * 14.0, 0.0, 1.0)
		if t < 0.05 or t > 0.95:
			k = 1.0
		if k > 0.0:
			img.set_pixel(x, y, Color(INK.r, INK.g, INK.b, INK.a * k)))


## A crescent of feathers under the collarbones.
static func _chest(img: Image) -> void:
	_each(img.get_width(), BodyMesh.TORSO, BodyMesh.TORSO_Y, 1.375, 1.465, func(x: int, y: int, angle: float, t: float) -> void:
		var span := absf(rad_to_deg(angle)) / 58.0
		if span > 1.0:
			return
		var spine := 0.72 + 0.16 * sin(span * PI)
		var feather := absf(fposmod(span * 6.0, 1.0) - 0.5) * 2.0
		var length := (0.62 * (1.0 - span * 0.55)) * (0.55 + 0.45 * feather)
		var k := clampf((spine - t) * 16.0, 0.0, 1.0) * clampf((t - (spine - length)) * 16.0, 0.0, 1.0)
		k *= clampf(feather * 5.0 - 0.4, 0.25, 1.0)
		if k > 0.02:
			img.set_pixel(x, y, Color(INK.r, INK.g, INK.b, INK.a * k)))


# --- The number -----------------------------------------------------------------------

## "67" on the outside of both arms, so that the one turned to the camera shows it from
## either corner. Bare: upper arm. Under a short sleeve: the forearm, written toward the
## elbow, because in guard the forearm points up.
static func _number(img: Image, b: Build) -> void:
	var low := b.short_sleeves()
	var tall := 0.066 if low else 0.088
	var middle := 1.045 if low else 1.312
	var round := 0.042 if low else 0.050
	for side in 2:
		var region := BodyMesh.ARM[side]
		var read := (1.0 if side == 0 else -1.0) * (-1.0 if low else 1.0)
		_each(img.get_width(), region, BodyMesh.ARM_Y, middle - tall * 0.62, middle + tall * 0.62, func(x: int, y: int, angle: float, t: float) -> void:
			var h := (t - 0.5) * 1.24 * (-1.0 if low else 1.0)                       # In digit heights, up.
			var w := (angle - PI * 0.5) * round / tall * read - (0.20 * (1.0 if side == 1 else -1.0) if low else 0.0)
			var d := minf(_six(Vector2(w + 0.36, h)), _seven(Vector2(w - 0.36, h)))
			var k := smoothstep(0.105, 0.070, d)
			if k > 0.0:
				img.set_pixel(x, y, Color(INK.r, INK.g, INK.b, 0.92 * k)))


static func _six(q: Vector2) -> float:
	var ring := absf(q.distance_to(Vector2(0.0, -0.20)) - 0.215)
	# The tail: an arc from the left of the ring up to the top right.
	var c := Vector2(0.36, -0.14)
	var tail := absf((q - c).length() - 0.575)
	var a := (q - c).angle()
	if a < 1.75 or q.x > 0.26:
		tail = minf(q.distance_to(c + Vector2.from_angle(1.75) * 0.575), 9.0)
	if q.y < -0.20:
		tail = 9.0
	return minf(ring, tail)


static func _seven(q: Vector2) -> float:
	return minf(_segment(q, Vector2(-0.24, 0.43), Vector2(0.25, 0.43)), _segment(q, Vector2(0.25, 0.43), Vector2(-0.07, -0.43)))


static func _segment(q: Vector2, a: Vector2, b: Vector2) -> float:
	var t := clampf((q - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	return q.distance_to(a + (b - a) * t)


# --- Clothes ----------------------------------------------------------------------------

static func cloth(b: Build) -> ImageTexture:
	var size := SIZE * 2 if Build.TOPS[b.top] == &"tuta" or b.chain else SIZE
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var accent: Color = Build.CLOTH_COLORS[b.top_accent if b.top_accent >= 0 else 1]
	match Build.TOPS[b.top]:
		&"maglietta":
			if b.top_accent >= 0:
				_torso(img, 1.500, 1.530, func(_a: float, _y: float) -> Color: return accent)
				_arms(img, 1.258, 1.272, func(_a: float, _y: float) -> Color: return accent)
		&"polo":
			_torso(img, 1.40, 1.530, func(a: float, y: float) -> Color:
				if y > 1.496:
					return accent if absf(y - 1.504) < 0.0022 or absf(y - 1.514) < 0.0022 else Color.TRANSPARENT
				var x := a * 0.10
				if absf(absf(x) - 0.011) < 0.0016 or absf(x) < 0.0026 and absf(fposmod(y, 0.034) - 0.017) < 0.0026:
					return Color(accent, 0.55)
				return Color.TRANSPARENT)
			_arms(img, 1.258, 1.296, func(_a: float, y: float) -> Color:
				return accent if absf(y - 1.270) < 0.0026 or absf(y - 1.283) < 0.0026 else Color.TRANSPARENT)
		&"tuta":
			_torso(img, 1.430, 1.530, func(a: float, y: float) -> Color:
				if absf(a) < 0.5:
					return accent if y > 1.508 and absf(a) > 0.03 else Color.TRANSPARENT
				if absf(y - 1.444) < 0.0030 or absf(absf(a) - 0.5) < 0.022 and y > 1.444:
					return PIPING
				return accent if y > 1.444 else Color.TRANSPARENT)
			_strip(img, BodyMesh.TORSO, BodyMesh.TORSO_Y, 0.965, 1.530, 0.032, func(y: float) -> Color:
				return Color(0.10, 0.05, 0.06) if fposmod(y, 0.008) < 0.004 else Color(0.66, 0.50, 0.34))
			_arms(img, 0.920, 1.510, func(a: float, y: float) -> Color:
				var off := absf(a - PI * 0.5)
				var half := lerpf(0.16, 0.62, smoothstep(1.00, 1.46, y))
				if y < 0.955:
					return Color(0, 0, 0, 0.22)
				var line := clampf((0.055 - absf(off - half)) * 30.0 + 0.5, 0.0, 1.0)
				return accent.lerp(PIPING, line) if off < half else Color(PIPING, line))
		&"fasce":
			_torso(img, 0.960, 1.530, func(a: float, y: float) -> Color:
				var d := rad_to_deg(absf(a))
				var bow := 9.0 * sin((y - 0.97) * 5.5)
				var inside := d > 40.0 - bow and d < 74.0 + bow * 0.4 or d > 118.0 and d < 146.0 + bow
				return accent if inside and y < 1.500 else Color.TRANSPARENT)
			_arms(img, 1.255, 1.470, func(a: float, _y: float) -> Color:
				return accent if a > 0.75 and a < 1.65 or a > 2.35 and a < 2.95 else Color.TRANSPARENT)
	if b.bottom_accent >= 0:
		var stripe: Color = Build.CLOTH_COLORS[b.bottom_accent]
		var from := 0.075 if b.bottom > 0 else 0.585
		for side in 2:
			_each(img.get_width(), BodyMesh.LEG[side], BodyMesh.LEG_Y, from, 0.985, func(x: int, y: int, a: float, _t: float) -> void:
				var off := absf(a - PI * 0.5)
				if off < 0.30:
					img.set_pixel(x, y, stripe if off < 0.24 else PIPING))
	if b.chain:
		_chain(img)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _torso(img: Image, from: float, to: float, color: Callable) -> void:
	_fill(img, BodyMesh.TORSO, BodyMesh.TORSO_Y, from, to, color)


static func _arms(img: Image, from: float, to: float, color: Callable) -> void:
	for side in 2:
		_fill(img, BodyMesh.ARM[side], BodyMesh.ARM_Y, from, to, color)


static func _fill(img: Image, region: Rect2, range_y: Vector2, from: float, to: float, color: Callable) -> void:
	_each(img.get_width(), region, range_y, from, to, func(x: int, y: int, angle: float, t: float) -> void:
		var c: Color = color.call(angle, lerpf(from, to, t))
		if c.a > 0.0:
			img.set_pixel(x, y, c))


## A narrow vertical band in the middle of the front.
static func _strip(img: Image, region: Rect2, range_y: Vector2, from: float, to: float, half: float, color: Callable) -> void:
	var size := img.get_width()
	var middle := int((region.position.x + region.size.x * 0.5) * size)
	var wide := maxi(int(half / TAU * region.size.x * size), 1)
	for y in range(int((region.position.y + (from - range_y.x) / (range_y.y - range_y.x) * region.size.y) * size),
			int((region.position.y + (to - range_y.x) / (range_y.y - range_y.x) * region.size.y) * size)):
		var c: Color = color.call(range_y.x + ((y + 0.5) / size - region.position.y) / region.size.y * (range_y.y - range_y.x))
		for x in range(middle - wide, middle + wide + 1):
			img.set_pixel(x, y, c)


## A thin chain with a small cross, resting on whatever is worn.
static func _chain(img: Image) -> void:
	_torso(img, 1.290, 1.500, func(a: float, y: float) -> Color:
		var x := a * 0.105
		var line := 1.372 + absf(x) * 1.75 + x * x * 9.0
		var cross := absf(x) < 0.0034 and y > 1.318 and y < 1.366 or absf(x) < 0.0135 and absf(y - 1.350) < 0.0034
		return SILVER if cross or absf(x) < 0.062 and absf(y - line) < 0.0042 else Color.TRANSPARENT)
