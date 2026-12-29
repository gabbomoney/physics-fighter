class_name DepotArena
extends Arena
## The port, far north, four in the morning: containers for walls, fires in the drums, a roof
## with a hole in it and the snow coming through. Nobody here has a name.

var _flames: Array = []               ## [mesh, where, phase]
var _fires: Array[OmniLight3D] = []
const FLAKES := 100
var _snow: MultiMeshInstance3D
var _flakes: Array[Vector4] = []


func _init() -> void:
	half_length = 4.0
	plaster = Vector2(2.4, 2.4)
	rim_color = Color(0.60, 0.80, 1.0)
	rim_power = 0.72


func _decorate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	_slab(Vector3(32, 0.04, 22), Vector3(0, -0.021, -4.0), _worn(Color("474c52"), Color("23272c"), 0.34, 0.72, 0.15))
	for x: float in [-2.6, 0.0, 2.6]:   # Joints between the slabs, and what is left of a yellow line.
		_box(Vector3(0.022, 0.003, 8.0), Vector3(x, 0.0008, -0.6), Color("1d2125"))
	_box(Vector3(9.0, 0.003, 0.09), Vector3(0, 0.0010, -2.15), Color("6a5828"))
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color(0.62, 0.74, 0.86, 0.34)
	ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice.roughness = 0.08
	ice.metallic_specular = 0.8
	for i in 9:
		var at := Vector3(rng.randf_range(-3.8, 3.8), 0.0016, rng.randf_range(-2.0, 2.2))
		var pool := MeshKit.add(self, MeshKit.cylinder(1, 1, 0.003, 22), ice, at)
		pool.scale = Vector3(rng.randf_range(0.25, 0.70), 1, rng.randf_range(0.12, 0.30))
	# Snow blown against everything that stands.
	var white := _worn(Color("8593a6"), Color("5c6a80"), 0.8, 0.95)
	for i in 13:
		var x := -4.4 + i * 0.74
		var drift := MeshKit.add(self, MeshKit.blob(0.62, 0.15, 0.34, 14, 6), white, Vector3(x, 0.0, -3.02 + rng.randf_range(-0.12, 0.10)))
		drift.scale = Vector3(rng.randf_range(0.7, 1.3), rng.randf_range(0.5, 1.2), rng.randf_range(0.8, 1.2))
	for s: float in [-1.0, 1.0]:
		for k in 3:
			var heap := MeshKit.add(self, MeshKit.blob(0.24, 0.13, 0.55, 12, 6), white, Vector3(s * (half_length - 0.02), 0, -2.3 + k * 1.9))
			heap.scale = Vector3.ONE * rng.randf_range(0.6, 1.1)
	_containers()
	_hall(rng)
	_drums(rng)
	_crowd(5, 26, -5.0, 17.0, 0.08, Color(1.0, 1.15, 1.45))
	_hats(rng)
	_make_snow(rng)
	_sun(Vector3(-50, 28, 0), Color("cfe0ff"), 0.98)
	_rim(Vector3(-14, 16, 0), Color("dce8ff"), 0.32)
	_rim(Vector3(-22, 158, 0), Color("7fb0ff"), 0.95)
	_lamp(Vector3(-4.0, 2.0, 2.2), Color("ff8a3c"), 0.42, 6.0)
	_sky(Color("070a10"), Color("6f86ac"), 0.34)


## One on each side, right where a back meets steel; more behind.
func _containers() -> void:
	for s: float in [-1.0, 1.0]:
		var paint := Color("7a2f22") if s < 0.0 else Color("23526a")
		var skin := _worn(paint, paint.darkened(0.55), 0.9, 0.6, 0.15)
		_slab(Vector3(0.10, 2.6, 8.6), Vector3(s * (half_length + 0.09), 1.32, 1.0), skin)
		for k in 32:
			_slab(Vector3(0.05, 2.36, 0.11), Vector3(s * (half_length + 0.035), 1.30, -3.15 + k * 0.265), skin)
		for h: float in [0.07, 2.58]:
			_slab(Vector3(0.16, 0.14, 8.6), Vector3(s * (half_length + 0.05), h, 1.0), skin)
		_slab(Vector3(2.4, 2.6, 0.10), Vector3(s * (half_length + 1.25), 1.32, -3.32), skin)
	_label("СКЛАД 13", Vector3(-half_length + 0.022, 1.62, -0.9), Vector3(0, 90, 0), 0.62, Color("d8cdb8"))
	_label("НЕ ВХОДИТЬ", Vector3(half_length - 0.022, 1.70, -0.7), Vector3(0, -90, 0), 0.42, Color("d8cdb8"))
	var back := [[-6.1, Color("8c6a25"), 0.0], [-1.2, Color("35524a"), 0.0], [5.2, Color("6a3b2a"), 0.0], [-3.4, Color("2c4764"), 2.62], [2.6, Color("7a2f22"), 2.62]]
	for one: Array in back:
		var skin := _worn((one[1] as Color).darkened(0.35), (one[1] as Color).darkened(0.75), 0.7, 0.7)
		_slab(Vector3(4.6, 2.5, 1.4), Vector3(one[0], 1.27 + one[2], -9.0), skin)
		for k in 17:
			_slab(Vector3(0.11, 2.3, 0.05), Vector3(one[0] - 2.16 + k * 0.27, 1.27 + one[2], -8.28), skin)


func _hall(rng: RandomNumberGenerator) -> void:
	var iron := _worn(Color("3b434c"), Color("5a3524"), 0.9, 0.7, 0.1)
	for x: float in [-7.0, -2.35, 2.35, 7.0]:
		_slab(Vector3(0.16, 6.4, 0.10), Vector3(x, 3.0, -5.0), iron)
		_slab(Vector3(0.24, 6.4, 0.03), Vector3(x, 3.0, -4.95), iron)
	for y: float in [3.7, 4.25]:
		_slab(Vector3(16, 0.08, 0.08), Vector3(0, y, -5.0), iron)
	for i in 20:
		_rod(Vector3(-8 + i * 0.8, 3.7, -5.0), Vector3(-7.6 + i * 0.8, 4.25, -5.0), 0.02, iron, 5)
	# Two work lights on a stand, and the moon through the roof.
	for x: float in [-2.35, 2.35]:
		_slab(Vector3(0.46, 0.32, 0.14), Vector3(x, 3.42, -4.80), MeshKit.matte(Color("c79a2b")), Vector3(28, 0, 0))
		MeshKit.add(self, MeshKit.box(Vector3(0.38, 0.24, 0.02)), MeshKit.glow(Color("e6f1ff"), 1.7), Vector3(x, 3.38, -4.71), Vector3(28, 0, 0))
		_beam(Vector3(x, 3.36, -4.7), Vector3(x * 0.4, 0.0, -0.6), 0.18, 1.6, Color(0.78, 0.90, 1.0), 0.07)
	_beam(Vector3(0.9, 6.6, -3.2), Vector3(0.2, 0.0, -1.0), 0.75, 1.45, Color(0.62, 0.78, 1.0), 0.060)
	var chain := MeshKit.matte(Color("20252b"))
	for x: float in [-1.25, 3.3]:
		for k in 12:
			MeshKit.add(self, MeshKit.box(Vector3(0.05, 0.11, 0.018) if k % 2 else Vector3(0.018, 0.11, 0.05)), chain, Vector3(x, 5.2 - k * 0.12, -3.7))
		MeshKit.add(self, MeshKit.blob(0.10, 0.13, 0.05, 10, 6), chain, Vector3(x, 3.72, -3.7))
	for i in 3:                         # Pallets, for those who want to see.
		for k in 4:
			_slab(Vector3(1.25, 0.05, 0.13), Vector3([-3.1, 0.2, 3.2][i], 0.20, -3.55 - k * 0.24), _worn(Color("7b6244"), Color("3f3122"), 1.4, 0.95), Vector3(0, rng.randf_range(-3, 3), 0))


func _drums(rng: RandomNumberGenerator) -> void:
	for p: Vector3 in [Vector3(-3.35, 0, -2.72), Vector3(3.30, 0, -2.76)]:
		var rust := _worn(Color("7a3f24"), Color("2a1a14"), 1.3, 0.85)
		MeshKit.add(self, MeshKit.cylinder(0.27, 0.27, 0.80, 18), rust, p + Vector3(0, 0.40, 0))
		for y: float in [0.05, 0.40, 0.78]:
			MeshKit.add(self, MeshKit.cylinder(0.285, 0.285, 0.035, 18), rust, p + Vector3(0, y, 0))
		MeshKit.add(self, MeshKit.cylinder(0.235, 0.235, 0.02, 16), MeshKit.glow(Color("ff7a22"), 1.7), p + Vector3(0, 0.80, 0))
		for i in 7:
			var hot := MeshKit.glow([Color("ffd15c"), Color("ff9a2e"), Color("ff5f1c")][i % 3], 1.5)
			var tongue := MeshKit.add(self, MeshKit.loft([[-0.16, 0.05, 0.05], [-0.06, 0.085, 0.07], [0.06, 0.055, 0.045], [0.16, 0.022, 0.02], [0.23, 0.004, 0.004]], 2.0, 8), hot, p)
			var where := p + Vector3(rng.randf_range(-0.14, 0.14), 0.90, rng.randf_range(-0.12, 0.12))
			tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_flames.append([tongue, where, rng.randf() * TAU])
		_fires.append(_lamp(p + Vector3(0, 1.35, 0.5), Color("ff8a34"), 1.5, 5.0))


## Fur hats with the flaps down.
func _hats(rng: RandomNumberGenerator) -> void:
	var fur := _multi(MeshKit.loft([[-0.09, 0.094, 0.104], [-0.02, 0.104, 0.116], [0.05, 0.106, 0.116], [0.09, 0.085, 0.094], [0.105, 0.04, 0.045]], 2.4, 12), 44)
	var heads: MultiMeshInstance3D = get_children().filter(func(n: Node) -> bool: return n.is_in_group(&"crowd"))[1]
	var tones := [Color("3a2c22"), Color("6a6660"), Color("1c1c20"), Color("7c5a3a")]
	for i in 44:
		var at := heads.multimesh.get_instance_transform(rng.randi() % heads.multimesh.instance_count).origin
		fur.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)), at + Vector3(0, 0.045, -0.02)))
		fur.multimesh.set_instance_color(i, (tones[rng.randi() % 4] as Color) * lerpf(0.62, 0.24, clampf((-5.0 - at.z) / 3.0, 0.0, 1.0)))


func _make_snow(rng: RandomNumberGenerator) -> void:
	_snow = _multi(MeshKit.blob(0.013, 0.013, 0.013, 5, 4), FLAKES)
	_snow.remove_from_group(&"crowd")
	for i in FLAKES:
		_flakes.append(Vector4(rng.randf_range(-4.2, 4.2), rng.randf_range(0.0, 4.4), rng.randf_range(-3.9, 1.6), rng.randf()))
		_snow.multimesh.set_instance_color(i, Color(0.86, 0.92, 1.0) * rng.randf_range(0.55, 0.95))


func _alive() -> Array:
	return _flames.map(func(f: Array) -> MeshInstance3D: return f[0])


func _process(dt: float) -> void:
	super(dt)
	for f: Array in _flames:
		var k: float = 0.65 + 0.35 * sin(_t * 11.0 + f[2]) + 0.25 * sin(_t * 17.3 + f[2] * 2.0)
		f[0].position = f[1] + Vector3(0.03 * sin(_t * 6.0 + f[2]), 0.09 * k, 0)
		f[0].scale = Vector3(0.8 + 0.2 * k, maxf(0.55 + 0.6 * k, 0.2), 1.0)
	for i in _fires.size():
		_fires[i].light_energy = 1.35 + 0.25 * sin(_t * 9.0 + i * 2.0) + 0.15 * sin(_t * 23.0 + i)
	if _snow:
		for i in _flakes.size():
			var p := _flakes[i]
			p.y -= dt * (0.34 + 0.30 * p.w)
			if p.y < 0.0:
				p.y += 4.4
			_flakes[i] = p
			_snow.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(p.x + 0.12 * sin(_t * 0.9 + p.w * 20.0), p.y, p.z)))


func thump(_side: float) -> Array:
	return [&"clank", 1.0, 0.36]
