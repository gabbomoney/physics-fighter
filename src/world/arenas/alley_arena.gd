class_name AlleyArena
extends Arena
## Back street at night: bricks, neon, puddles, steam.

var _car: ParkedCar
var _neon: Label3D
var _neon_light: OmniLight3D


func _init() -> void:
	half_length = 4.4
	plaster = Vector2(3.0, 0.92)
	rim_color = Color(0.86, 0.56, 1.0)


func _decorate() -> void:
	_slab(Vector3(30, 0.04, 12), Vector3(0, -0.021, 1.0), _worn(Color("3a3b3e"), Color("1c1d20"), 0.42, 0.62, 0.25))
	_slab(Vector3(30, 0.13, 1.0), Vector3(0, 0.045, -2.95), _worn(Color("5b5b5a"), Color("343434"), 0.7, 0.8))
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	# Standing water: almost black, mirror-smooth, lit by the lamps.
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.085, 0.095, 0.125, 0.62)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = 0.04
	water.metallic_specular = 0.9
	for i in 8:
		var at := Vector3(rng.randf_range(-5.5, 5.5), 0.0012, rng.randf_range(-1.9, 2.3))
		for k in 3:
			var puddle := MeshKit.add(self, MeshKit.cylinder(1, 1, 0.003, 24), water, at + Vector3(rng.randf_range(-0.4, 0.4), k * 0.0003, rng.randf_range(-0.12, 0.12)))
			puddle.scale = Vector3(rng.randf_range(0.25, 0.7), 1, rng.randf_range(0.12, 0.26))
	for i in 9:
		_box(Vector3(rng.randf_range(0.3, 1.1), 0.003, 0.018), Vector3(rng.randf_range(-6, 6), 0.001, rng.randf_range(-2, 2.4)), Color("1c1e26"), Vector3(0, rng.randf_range(0, 180), 0))
	var brick := brick_texture(Color("5b352c"), Color("29211f"))
	_textured(Vector2(24, 7), Vector3(0, 3.4, -3.45), Vector3.ZERO, brick, Vector2(9, 5.2))
	# Shutter, door, windows, pipes.
	for i in 11:
		_box(Vector3(2.5, 0.17, 0.05), Vector3(-3.05, 0.22 + i * 0.19, -3.38), Color("3b4348") if i % 2 else Color("31383c"))
	_label("CHIUSO", Vector3(-3.05, 1.35, -3.34), Vector3(0, 0, 7), 0.62, Color("8e2f22"))
	_box(Vector3(1.15, 2.25, 0.08), Vector3(3.1, 1.2, -3.40), Color("26343a"))
	_box(Vector3(0.95, 2.05, 0.06), Vector3(3.1, 1.15, -3.36), Color("2c4238"))
	_box(Vector3(0.05, 0.16, 0.08), Vector3(3.45, 1.12, -3.32), Color("d8b25a"))
	for x: float in [-1.0, 1.1, 5.4]:
		_box(Vector3(1.05, 1.25, 0.08), Vector3(x, 3.65, -3.41), Color("23212b"))
		var lit := x > 0.0
		for k in 2:
			_box(Vector3(0.42, 1.05, 0.04), Vector3(x - 0.235 + k * 0.47, 3.65, -3.36), Color("d9a95a") if lit and k == 0 else Color("161b25"))
	for x: float in [-1.70, 6.6]:
		_rod(Vector3(x, 0.1, -3.32), Vector3(x, 6.5, -3.32), 0.06, MeshKit.matte(Color("555a60")))
	# Fire escape.
	var iron := MeshKit.matte(Color("1d1f27"))
	_box(Vector3(3.4, 0.05, 0.9), Vector3(0.1, 2.75, -2.98), Color("1d1f27"))
	for i in 12:
		_rod(Vector3(-1.55 + i * 0.3, 2.75, -2.56), Vector3(-1.55 + i * 0.3, 3.3, -2.56), 0.012, iron, 5)
	_rod(Vector3(-1.6, 3.3, -2.56), Vector3(1.8, 3.3, -2.56), 0.02, iron, 5)
	# Skip, bags, crates.
	_slab(Vector3(1.75, 0.95, 0.85), Vector3(1.0, 0.62, -2.85), _worn(Color("27463a"), Color("3a2418"), 0.9, 0.6, 0.1))
	_box(Vector3(1.85, 0.08, 0.95), Vector3(1.0, 1.13, -2.85), Color("16291f"), Vector3(-6, 0, 0))
	for p: Vector3 in [Vector3(2.15, 0.27, -2.7), Vector3(-0.35, 0.26, -2.72), Vector3(-0.72, 0.21, -2.55)]:
		MeshKit.add(self, MeshKit.blob(0.27, 0.26, 0.24, 10, 6), MeshKit.matte(Color("191a20")), p)
	for p: Vector3 in [Vector3(4.75, 0.36, -2.8), Vector3(5.35, 0.36, -2.75), Vector3(5.0, 0.86, -2.8)]:
		_slab(Vector3(0.52, 0.5, 0.52), p, _worn(Color("6e4e2c"), Color("3d2a18"), 1.4), Vector3(0, rng.randf_range(-20, 20), 0))
	# On one side the alley ends against a wall...
	_textured(Vector2(9.0, 7), Vector3(-half_length, 3.4, 1.05), Vector3(0, 90, 0), brick, Vector2(3.4, 5.2), false, Color(0.95, 0.92, 0.98))
	_slab(Vector3(0.10, 0.24, 9.0), Vector3(-half_length - 0.04, 0.12, 1.05), _worn(Color("5b5b5a"), Color("343434"), 0.7, 0.8))
	_label("PF", Vector3(-half_length + 0.012, 1.35, -1.15), Vector3(0, 90, -8), 1.15, Color("3f8f86"))
	for k in 3:                         # Torn posters.
		var paper: Color = [Color("a9a08c"), Color("8c4a3a"), Color("b7ab8e")][k]
		_box(Vector3(0.008, 0.62, 0.44), Vector3(-half_length + 0.006, 1.62 - 0.05 * k, -2.75 + k * 0.40), paper, Vector3(2.0 - 3.0 * k, 0, 0))
	# ...on the other somebody has left a car across it.
	_car = ParkedCar.new()
	add_child(_car)
	_car.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(half_length + ParkedCar.HALF, 0, 1.80))
	_textured(Vector2(9.0, 7), Vector3(7.9, 3.4, 1.05), Vector3(0, -90, 0), brick, Vector2(3.4, 5.2), false, Color(0.6, 0.6, 0.75))
	_box(Vector3(2.5, 0.78, 0.10), Vector3(3.1, 2.72, -3.38), Color("17151d"))
	_neon = _label("BAR LUPO", Vector3(3.1, 2.72, -3.31), Vector3.ZERO, 0.58, Color("ff5a9d"))
	_neon.shaded = false
	_neon_light = _lamp(Vector3(3.1, 2.5, -2.0), Color("ff4f8f"), 0.55, 4.5)
	_slab(Vector3(0.5, 0.10, 0.22), Vector3(-3.05, 2.70, -3.2), MeshKit.matte(Color("1d1f27")))
	MeshKit.add(self, MeshKit.box(Vector3(0.4, 0.03, 0.16)), MeshKit.glow(Color("ffd9a0"), 1.7), Vector3(-3.05, 2.63, -3.2))
	_beam(Vector3(-3.05, 2.6, -3.15), Vector3(-3.05, 0.0, -2.5), 0.12, 0.95, Color(1.0, 0.78, 0.48), 0.10)
	_lamp(Vector3(-3.05, 2.3, -2.2), Color("ffb868"), 1.5, 7.0)
	_sun(Vector3(-46, 30, 0), Color("c6d0ea"), 0.85)
	_rim(Vector3(-14, 14, 0), Color("dfe3f2"), 0.30)
	_rim(Vector3(-20, 150, 0), Color("b48cc8"), 0.28)
	_sky(Color("07080d"), Color("66709c"), 0.34)


func _process(dt: float) -> void:
	super(dt)
	# A tired neon tube.
	var on := fposmod(_t, 5.3) > 0.16 or fposmod(_t * 13.0, 1.0) > 0.5
	_neon.modulate = Color("ff5a9d") if on else Color("6b2947")
	_neon_light.light_energy = 0.55 if on else 0.15


## The car is lower than a man: his back meets the roof, and there he stops.
func _side(s: float) -> void:
	if s < 0.0:
		super(s)
		return
	_solid(Vector3(0.5, 1.42, 14.0), Vector3(half_length + 0.25, 0.71, 0), true)
	_solid(Vector3(0.5, 4.0, 14.0), Vector3(half_length + 0.52, 3.40, 0), true)


signal alarmed


func struck(side: float, power: float, _at: Vector3) -> void:
	if side > 0.0 and _car.struck(power):
		alarmed.emit()


func thump(side: float) -> Array:
	return [&"clank", 1.0, 0.45] if side > 0.0 else [&"fall", 1.0, 0.8]
