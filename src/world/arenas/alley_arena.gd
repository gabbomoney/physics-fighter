class_name AlleyArena
extends Arena
## Back street at night: bricks, neon, puddles, steam.

var _neon: Label3D
var _neon_light: OmniLight3D


func _init() -> void:
	half_length = 4.6


func _decorate() -> void:
	_box(Vector3(30, 0.04, 12), Vector3(0, -0.021, 1.0), Color("2b2e38"))
	_box(Vector3(30, 0.13, 1.0), Vector3(0, 0.045, -2.95), Color("565a66"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	# Puddles catch the sign's colour; cracks and patches break up the asphalt.
	for i in 7:
		var tint := Color("31485e").lerp(Color("7a2f55"), rng.randf())
		var puddle := MeshKit.add(self, MeshKit.cylinder(1, 1, 0.004, 20), MeshKit.matte(tint), Vector3(rng.randf_range(-5.5, 5.5), 0.001, rng.randf_range(-1.9, 2.3)))
		puddle.scale = Vector3(rng.randf_range(0.35, 0.9), 1, rng.randf_range(0.15, 0.34))
	for i in 9:
		_box(Vector3(rng.randf_range(0.3, 1.1), 0.003, 0.018), Vector3(rng.randf_range(-6, 6), 0.001, rng.randf_range(-2, 2.4)), Color("1c1e26"), Vector3(0, rng.randf_range(0, 180), 0))
	var brick := brick_texture(Color("8a4636"), Color("3a2a2a"))
	_textured(Vector2(24, 7), Vector3(0, 3.4, -3.45), Vector3.ZERO, brick, Vector2(9, 5.2))
	# Shutter, door, windows, pipes.
	for i in 11:
		_box(Vector3(2.5, 0.17, 0.05), Vector3(-3.9, 0.22 + i * 0.19, -3.38), Color("49606b") if i % 2 else Color("3f545f"))
	_label("CHIUSO", Vector3(-3.9, 1.35, -3.34), Vector3(0, 0, 7), 0.62, Color("e5532f"))
	_box(Vector3(1.15, 2.25, 0.08), Vector3(3.1, 1.2, -3.40), Color("26343a"))
	_box(Vector3(0.95, 2.05, 0.06), Vector3(3.1, 1.15, -3.36), Color("3c6a55"))
	_box(Vector3(0.05, 0.16, 0.08), Vector3(3.45, 1.12, -3.32), Color("d8b25a"))
	for x: float in [-1.0, 1.1, 5.4]:
		_box(Vector3(1.05, 1.25, 0.08), Vector3(x, 3.65, -3.41), Color("23212b"))
		var lit := x > 0.0
		for k in 2:
			_box(Vector3(0.42, 1.05, 0.04), Vector3(x - 0.235 + k * 0.47, 3.65, -3.36), Color("f1c766") if lit and k == 0 else Color("39455c"))
	for x: float in [-1.95, 6.6]:
		_rod(Vector3(x, 0.1, -3.32), Vector3(x, 6.5, -3.32), 0.06, MeshKit.matte(Color("555a60")))
	# Fire escape.
	var iron := MeshKit.matte(Color("1d1f27"))
	_box(Vector3(3.4, 0.05, 0.9), Vector3(0.1, 2.75, -2.98), Color("1d1f27"))
	for i in 12:
		_rod(Vector3(-1.55 + i * 0.3, 2.75, -2.56), Vector3(-1.55 + i * 0.3, 3.3, -2.56), 0.012, iron, 5)
	_rod(Vector3(-1.6, 3.3, -2.56), Vector3(1.8, 3.3, -2.56), 0.02, iron, 5)
	# Skip, bags, crates.
	_box(Vector3(1.75, 0.95, 0.85), Vector3(1.0, 0.62, -2.85), Color("2f6b4a"))
	_box(Vector3(1.85, 0.08, 0.95), Vector3(1.0, 1.13, -2.85), Color("1f4a34"), Vector3(-6, 0, 0))
	for p: Vector3 in [Vector3(2.15, 0.27, -2.7), Vector3(-0.35, 0.26, -2.72), Vector3(-0.72, 0.21, -2.55)]:
		MeshKit.add(self, MeshKit.blob(0.27, 0.26, 0.24, 10, 6), MeshKit.matte(Color("191a20")), p)
	for p: Vector3 in [Vector3(4.75, 0.36, -2.8), Vector3(5.35, 0.36, -2.75), Vector3(5.0, 0.86, -2.8)]:
		_box(Vector3(0.52, 0.5, 0.52), p, Color("a5743f"), Vector3(0, rng.randf_range(-20, 20), 0))
	# Side walls close the view.
	for x: float in [-1.0, 1.0]:
		_textured(Vector2(8, 7), Vector3(x * 7.6, 3.4, 0), Vector3(0, -90 * x, 0), brick, Vector2(3, 5.2), false, Color(0.6, 0.6, 0.75))
	_box(Vector3(2.5, 0.78, 0.10), Vector3(3.1, 2.72, -3.38), Color("17151d"))
	_neon = _label("BAR LUPO", Vector3(3.1, 2.72, -3.31), Vector3.ZERO, 0.58, Color("ff5a9d"))
	_neon.shaded = false
	_neon_light = _lamp(Vector3(3.1, 2.6, -2.2), Color("ff4f97"), 2.0, 6.0)
	MeshKit.add(self, MeshKit.box(Vector3(0.5, 0.10, 0.22)), MeshKit.glow(Color("ffe0a0"), 1.2), Vector3(-3.9, 2.62, -3.2))
	_lamp(Vector3(-3.9, 2.4, -2.0), Color("ffc877"), 1.8, 6.5)
	_sun(Vector3(-52, 24, 0), Color("aebcf5"), 0.95)
	_sky(Color("10121d"), Color("8791c9"), 0.62)


func _process(dt: float) -> void:
	super(dt)
	# A tired neon tube.
	var on := fposmod(_t, 5.3) > 0.16 or fposmod(_t * 13.0, 1.0) > 0.5
	_neon.modulate = Color("ff5a9d") if on else Color("6b2947")
	_neon_light.light_energy = 2.0 if on else 0.5
