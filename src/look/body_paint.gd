class_name BodyPaint
extends RefCounted
## Fine details painted on the atlas once: nipples and tattoos.

const SIZE := 512
const INK := Color(0.045, 0.06, 0.075, 0.80)


static func texture(b: Build) -> ImageTexture:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var skin: Color = Build.SKINS[b.skin]
	if b.top == 0:
		for s: float in [-1.0, 1.0]:
			var at := BodyMesh._uv(BodyMesh.TORSO, BodyMesh.TORSO_Y, deg_to_rad(s * 33.0), 1.352) * SIZE
			_dot(img, at, 5.0, Color(skin.r * 0.62, skin.g * 0.42, skin.b * 0.40, 0.8))
	if b.tattoo > 0:
		_sleeve(img, BodyMesh.ARM[1], 1.22, 1.45)
	if b.tattoo > 1:
		_sleeve(img, BodyMesh.ARM[0], 0.97, 1.13)
		_chest(img)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _dot(img: Image, at: Vector2, radius: float, color: Color) -> void:
	for y in range(int(at.y - radius - 1), int(at.y + radius + 2)):
		for x in range(int(at.x - radius - 1), int(at.x + radius + 2)):
			var k := clampf(radius - Vector2(x + 0.5, y + 0.5).distance_to(at) + 0.5, 0.0, 1.0)
			if k > 0.0:
				img.set_pixel(x, y, Color(color.r, color.g, color.b, color.a * k))


static func _each(region: Rect2, range_y: Vector2, from: float, to: float, paint: Callable) -> void:
	var y0 := int((region.position.y + (from - range_y.x) / (range_y.y - range_y.x) * region.size.y) * SIZE)
	var y1 := int((region.position.y + (to - range_y.x) / (range_y.y - range_y.x) * region.size.y) * SIZE)
	for y in range(y0, y1):
		for x in range(int(region.position.x * SIZE), int(region.end.x * SIZE)):
			var u := ((x + 0.5) / SIZE - region.position.x) / region.size.x
			paint.call(x, y, (u - 0.5) * TAU, float(y - y0) / maxf(y1 - y0, 1.0))


## Interlocking blades around a limb.
static func _sleeve(img: Image, region: Rect2, from: float, to: float) -> void:
	_each(region, BodyMesh.ARM_Y, from, to, func(x: int, y: int, angle: float, t: float) -> void:
		var wave := absf(fposmod(angle / TAU * 3.0 + sin(t * 8.0) * 0.30, 1.0) - 0.5) * 2.0
		var blade := 0.16 + 0.34 * absf(sin(t * PI * 2.5))
		var k := clampf((blade - wave) * 14.0, 0.0, 1.0)
		if t < 0.05 or t > 0.95:
			k = 1.0
		if k > 0.0:
			img.set_pixel(x, y, Color(INK.r, INK.g, INK.b, INK.a * k)))


## A crescent of feathers under the collarbones.
static func _chest(img: Image) -> void:
	_each(BodyMesh.TORSO, BodyMesh.TORSO_Y, 1.375, 1.465, func(x: int, y: int, angle: float, t: float) -> void:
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
