class_name BodyPaint
extends RefCounted
## Fine details painted on the atlas once: tattoos on the skin, prints on the clothes.

const SIZE := 512
const PIPING := Color("d9a520")
const SILVER := Color("c9ced6")
const BLACK_INK := Color(0.045, 0.06, 0.075, 0.80)
const GOLD_INK := Color(0.93, 0.66, 0.16, 0.95)

static var INK := BLACK_INK


static func texture(b: Build) -> ImageTexture:
	var size := SIZE * 2 if b.tattoo == 3 else SIZE
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var skin: Color = Build.SKINS[b.skin]
	INK = GOLD_INK if b.ink == 1 else BLACK_INK
	if b.top <= 1:
		_carve(img, b)
		_scars(img, b)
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
	_marks(img, b)
	if b.mask > 0:
		_mask(img, b)
	if b.chain:
		_chain(img)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Cloth pulled tight over the whole head: holes for eyes and mouth, a drawing round them.
static func _mask(img: Image, b: Build) -> void:
	var ground: Color = Build.CLOTH_COLORS[b.mask_color]
	var trim: Color = Build.CLOTH_COLORS[b.mask_trim]
	_each(img.get_width(), BodyMesh.HEAD, BodyMesh.HEAD_RANGE, -0.129, 0.129, func(x: int, y: int, angle: float, t: float) -> void:
		var h := lerpf(-0.129, 0.129, t)
		var a := rad_to_deg(angle)
		var s := absf(a)
		var eye := Vector2((s - 22.5) / 13.5, (h - 0.0145) / 0.0125).length()
		var mouth := Vector2(a / 21.0, (h + 0.060) / 0.0135).length()
		if eye < 1.0 or mouth < 1.0:
			return
		var c := ground
		var near := minf(eye, mouth)
		match b.mask:
			1:                                 # Flames going back from the eyes.
				var tongue := absf(sin((h - 0.0145) * 95.0 + s * 0.05)) * 34.0 + 34.0
				if near < 1.38 or s > 22.0 and s < 22.0 + tongue and absf(h - 0.012) < 0.034 * (1.0 - (s - 22.0) / tongue):
					c = trim
			2:                                 # A skull: black pits, a nose that is not there, teeth.
				if eye < 1.75 or Vector2(a / 7.0, (h + 0.014) / 0.012).length() < 1.0 or s < 40.0 and absf(h + 0.060) < 0.022 and fposmod(a + 3.5, 9.0) < 2.2:
					c = trim
				elif h < -0.095 or s > 74.0:
					c = ground.darkened(0.35)
			_:                                 # Bands over the crown.
				if near < 1.32 or s < 8.0 and h > 0.030 or s > 78.0 and s < 92.0:
					c = trim
		if s > 172.0 and fposmod(h, 0.016) < 0.005:
			c = Color(0.85, 0.82, 0.74)        # Laces at the back.
		img.set_pixel(x, y, c))


## Ink that tells where a man has been.
static func _marks(img: Image, b: Build) -> void:
	if b.marks <= 0 or b.top > 1:
		return
	var ty := BodyMesh.TORSO_Y
	var blue := Color(0.07, 0.11, 0.17, 0.78)
	var star := func(at: Vector2, r: float, points: int) -> void:
		_each(img.get_width(), BodyMesh.TORSO, ty, at.y - r, at.y + r, func(x: int, y: int, angle: float, t: float) -> void:
			var q := Vector2(wrapf(angle - deg_to_rad(at.x), -PI, PI) * 0.145, lerpf(-r, r, t))
			var turn := absf(fposmod(q.angle() / TAU * points + 0.25 * points, 1.0) - 0.5) * 2.0
			var edge := r * lerpf(0.34, 1.0, pow(turn, 1.5))
			if q.length() < edge:
				img.set_pixel(x, y, Color(blue, blue.a * (1.0 if q.length() > edge * 0.62 or turn > 0.55 else 0.45))))
	if b.marks == 1:
		for s: float in [-1.0, 1.0]:
			star.call(Vector2(s * 46.0, 1.435), 0.042, 8)
		star.call(Vector2(180.0, 1.36), 0.085, 5)
	elif b.marks == 2:
		_each(img.get_width(), BodyMesh.TORSO, ty, 1.03, 1.46, func(x: int, y: int, angle: float, t: float) -> void:
			var s := absf(rad_to_deg(angle))
			# Domes on the back, scales on the flanks, letters nobody can read across the belly.
			var on := false
			if s > 118.0:
				var col := fposmod(s, 21.0) / 21.0 - 0.5
				var roof := 0.62 + 0.24 * cos((s - 180.0) * 0.045)
				on = t < roof - 1.9 * col * col and absf(absf(col) - 0.34) > 0.07 and fposmod(t * 11.0, 1.0) > 0.18
			elif s > 62.0:
				on = Vector2(fposmod(s / 13.0 + float(int(t * 16.0) % 2) * 0.5, 1.0) - 0.5, fposmod(t * 16.0, 1.0) - 0.9).length() > 0.62
			elif t > 0.16 and t < 0.24:
				on = fposmod(s * 0.31 + sin(s * 1.7) * 0.4, 1.0) < 0.52
			if on:
				img.set_pixel(x, y, blue))
	if b.marks == 3 or b.marks == 2:
		for side in 2:
			for band: Vector2 in [Vector2(1.10, 1.125), Vector2(1.29, 1.33), Vector2(1.345, 1.355)]:
				_each(img.get_width(), BodyMesh.ARM[side], BodyMesh.ARM_Y, band.x, band.y, func(x: int, y: int, _angle: float, _t: float) -> void:
					img.set_pixel(x, y, blue))


## Old cuts: a pale raised line with a dark edge, and the marks of the needle.
static func _scars(img: Image, b: Build) -> void:
	if b.scars <= 0:
		return
	var skin: Color = Build.SKINS[b.skin]
	var pale := skin.lerp(Color(1.0, 0.80, 0.74), 0.55)
	var dark := Color(skin.r * 0.62, skin.g * 0.34, skin.b * 0.32)
	var cut := func(region: Rect2, tall: Vector2, points: Array, wide: float, stitches: bool) -> void:
		_stroke(img, region, tall, points, wide * 1.9, Color(dark, 0.62))
		_stroke(img, region, tall, points, wide, Color(pale, 0.95))
		if stitches:
			for i in points.size() - 1:
				for k in 3:
					var p: Vector2 = points[i].lerp(points[i + 1], (k + 0.5) / 3.0)
					var way: Vector2 = (points[i + 1] - points[i]) * Vector2(0.0022, 1.0)
					var across := Vector2(-way.y, way.x).normalized() * 0.011
					across.x /= 0.0022
					_stroke(img, region, tall, [p - across, p + across], wide * 0.7, Color(dark, 0.75))
	var t := BodyMesh.TORSO
	var ty := BodyMesh.TORSO_Y
	cut.call(t, ty, [Vector2(14, 1.400), Vector2(30, 1.365), Vector2(50, 1.325)], 1.5, false)
	if b.scars >= 2:
		cut.call(t, ty, [Vector2(62, 1.205), Vector2(40, 1.165), Vector2(20, 1.130)], 1.6, true)
		cut.call(t, ty, [Vector2(-28, 1.250), Vector2(-46, 1.200), Vector2(-58, 1.140)], 1.5, false)
		cut.call(BodyMesh.ARM[1], BodyMesh.ARM_Y, [Vector2(62, 1.402), Vector2(88, 1.374), Vector2(112, 1.340)], 1.5, false)
	if b.scars >= 3:
		cut.call(t, ty, [Vector2(-10, 1.420), Vector2(-26, 1.350), Vector2(-36, 1.290)], 1.7, true)
		cut.call(t, ty, [Vector2(150, 1.400), Vector2(172, 1.330), Vector2(196, 1.250)], 2.0, true)
		cut.call(BodyMesh.ARM[0], BodyMesh.ARM_Y, [Vector2(-60, 1.390), Vector2(-90, 1.355), Vector2(-118, 1.330)], 1.5, false)
		cut.call(BodyMesh.HEAD, BodyMesh.HEAD_RANGE, [Vector2(38, 0.052), Vector2(45, 0.012), Vector2(48, -0.040)], 1.2, false)


## Shadows between the muscles, as deep as the training behind them.
static func _carve(img: Image, b: Build) -> void:
	var deep := b.carved()
	if deep < 0.12:
		return
	var skin: Color = Build.SKINS[b.skin]
	var dark := Color(skin.r * 0.50, skin.g * 0.34, skin.b * 0.30)
	var body := func(points: Array, wide: float, power: float) -> void:
		for s: float in [-1.0, 1.0]:
			_stroke(img, BodyMesh.TORSO, BodyMesh.TORSO_Y, points.map(func(q: Vector2) -> Vector2: return Vector2(q.x * s, q.y)), wide, Color(dark, power * deep))
	body.call([Vector2(0, 1.30), Vector2(0, 1.18), Vector2(0, 1.05)], 2.0, 0.50)
	body.call([Vector2(0, 1.335), Vector2(0, 1.45)], 2.0, 0.34)
	for row in 3:                                      # The bricks of the belly.
		var y := 1.096 + row * 0.052
		body.call([Vector2(2, y), Vector2(12, y + 0.003), Vector2(22, y - 0.002)], 1.8, 0.62)
	body.call([Vector2(5, 1.262), Vector2(20, 1.272), Vector2(34, 1.256), Vector2(50, 1.215)], 2.0, 0.36)
	body.call([Vector2(27, 1.250), Vector2(25, 1.16), Vector2(24, 1.09), Vector2(17, 1.02)], 2.3, 0.46)
	body.call([Vector2(66, 1.075), Vector2(44, 1.040), Vector2(26, 0.995)], 2.6, 0.58)
	body.call([Vector2(5, 1.340), Vector2(18, 1.326), Vector2(36, 1.324), Vector2(52, 1.340), Vector2(62, 1.375)], 2.6, 0.62)
	for row in 4:                                      # Serratus, like fingers on the ribs.
		var y := 1.196 + row * 0.034
		body.call([Vector2(52 + row * 4, y - 0.006), Vector2(64 + row * 4.5, y + 0.010)], 1.7, 0.40)
	body.call([Vector2(8, 1.455), Vector2(26, 1.452), Vector2(46, 1.462)], 1.8, 0.26)
	body.call([Vector2(180, 1.46), Vector2(180, 1.25), Vector2(180, 1.03)], 3.4, 0.42)
	body.call([Vector2(166, 1.43), Vector2(157, 1.40), Vector2(152, 1.365), Vector2(154, 1.33), Vector2(162, 1.30)], 4.6, 0.24)
	body.call([Vector2(116, 1.23), Vector2(132, 1.175), Vector2(150, 1.13), Vector2(168, 1.10)], 4.6, 0.24)
	body.call([Vector2(128, 1.41), Vector2(130, 1.37), Vector2(122, 1.33)], 4.2, 0.20)
	for side in 2:
		for line: Array in [
				[Vector2(20, 1.405), Vector2(55, 1.372), Vector2(88, 1.352), Vector2(125, 1.375), Vector2(150, 1.41)],   # Under the shoulder.
				[Vector2(78, 1.345), Vector2(82, 1.28), Vector2(70, 1.22)], [Vector2(-80, 1.37), Vector2(-82, 1.24)],
				[Vector2(30, 1.165), Vector2(22, 1.10), Vector2(24, 1.03)]]:
			_stroke(img, BodyMesh.ARM[side], BodyMesh.ARM_Y, line, 1.9, Color(dark, 0.42 * deep))


## A soft brush along points given in degrees and metres.
static func _stroke(img: Image, region: Rect2, range_y: Vector2, points: Array, wide: float, color: Color) -> void:
	var size := img.get_width()
	var r := wide * size / SIZE
	for i in points.size() - 1:
		var p := BodyMesh._uv(region, range_y, deg_to_rad(points[i].x), points[i].y) * size
		var q := BodyMesh._uv(region, range_y, deg_to_rad(points[i + 1].x), points[i + 1].y) * size
		var steps := maxi(ceili(p.distance_to(q) / r), 1)
		for k in steps + 1:
			_soft(img, p.lerp(q, float(k) / steps), r, color, region)


static func _soft(img: Image, at: Vector2, r: float, color: Color, region: Rect2) -> void:
	var size := img.get_width()
	var left := int(region.position.x * size)
	var wide := int(region.size.x * size)
	for y in range(int(at.y - r * 2.0), int(at.y + r * 2.0) + 1):
		for x in range(int(at.x - r * 2.0), int(at.x + r * 2.0) + 1):
			var d := Vector2(x + 0.5, y + 0.5).distance_squared_to(at) / (r * r)
			var a := color.a * exp(-1.1 * d)
			var xx := left + posmod(x - left, wide)      # Around the back.
			if a > img.get_pixel(xx, y).a:
				img.set_pixel(xx, y, Color(color, a))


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
		&"canotta":
			if b.top_accent >= 0:              # A sailor's vest.
				_torso(img, 0.950, 1.527, func(_a: float, y: float) -> Color: return accent if fposmod(y, 0.052) < 0.024 else Color.TRANSPARENT)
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
