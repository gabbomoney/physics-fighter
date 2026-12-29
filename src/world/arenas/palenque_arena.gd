class_name PalenqueArena
extends Arena
## Somewhere south of the border: a cockpit with a cage dropped on it. Beaten earth, straw,
## poles and rusty wire, bales all around, coloured bulbs, and people who have bet too much.

var _bulbs: Array[MeshInstance3D] = []


func _init() -> void:
	half_length = 4.2
	plaster = Vector2.ZERO
	rim_color = Color(1.0, 0.70, 0.36)
	rim_power = 0.70


func _decorate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	_slab(Vector3(34, 0.04, 24), Vector3(0, -0.021, -4.0), _worn(Color("5b412b"), Color("2f2015"), 0.30, 0.96))
	# Where they fight, the earth is darker and somebody has thrown straw on it.
	var trodden := MeshKit.add(self, MeshKit.cylinder(1, 1, 0.004, 40), _worn(Color("493220"), Color("281a10"), 0.55, 0.96), Vector3(0, 0.0, -0.1))
	trodden.scale = Vector3(3.9, 1, 2.0)
	var straws := [MeshKit.matte(Color("a98948")), MeshKit.matte(Color("876a34")), MeshKit.matte(Color("bfa669"))]
	for i in 230:
		var at := Vector3(rng.randf_range(-4.1, 4.1), rng.randf_range(0.004, 0.010), rng.randf_range(-2.5, 2.4))
		if absf(at.x) < 2.2 and at.z > -1.2 and rng.randf() < 0.55:
			continue
		MeshKit.add(self, MeshKit.box(Vector3(rng.randf_range(0.10, 0.26), 0.005, 0.007)), straws[i % 3], at, Vector3(0, rng.randf_range(0, 180), rng.randf_range(-4, 4)))
	for i in 5:                         # Heaps in the corners.
		var heap := MeshKit.add(self, MeshKit.blob(0.55, 0.16, 0.40, 14, 6), _straw(), Vector3([-3.7, 3.6, -2.6, 2.9, 0.4][i], 0.0, [-2.3, -2.4, -2.6, -2.55, -2.7][i]))
		heap.scale = Vector3.ONE * rng.randf_range(0.7, 1.15)
	_cage(rng)
	_bales(rng)
	_barn(rng)
	_people(rng)
	_sun(Vector3(-52, 26, 0), Color("ffdcae"), 0.88)
	_rim(Vector3(-14, 16, 0), Color("ffd7a4"), 0.36)
	_rim(Vector3(-24, 162, 0), Color("ff9a4d"), 0.70)
	_lamp(Vector3(0, 2.7, -2.4), Color("ffb45c"), 0.55, 6.5)
	_lamp(Vector3(-4.2, 2.2, 1.8), Color("ff7a3c"), 0.32, 6.0)
	_lamp(Vector3(4.2, 2.2, 1.8), Color("ffc15a"), 0.30, 6.0)
	_sky(Color("0a0705"), Color("8f7a6c"), 0.28)


static var _straw_texture: ImageTexture


## Thousands of stalks, painted once.
static func _straw() -> StandardMaterial3D:
	if _straw_texture == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
		img.fill(Color("5a4522"))
		for i in 900:
			var p := Vector2(rng.randf() * 128.0, rng.randf() * 128.0)
			var way := Vector2.RIGHT.rotated(rng.randf_range(-0.35, 0.35))
			var c := Color("47341a").lerp(Color("b89a5c"), rng.randf())
			for k in rng.randi_range(8, 26):
				img.set_pixel(posmod(int(p.x + way.x * k), 128), posmod(int(p.y + way.y * k), 128), c)
		img.generate_mipmaps()
		_straw_texture = ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _straw_texture
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 1.3
	return m


## Crooked poles tied together, wire that has seen better days.
func _cage(rng: RandomNumberGenerator) -> void:
	var wire := chain_link_texture(Color("7a5236"))
	var wood := _worn(Color("5f4630"), Color("2f2015"), 1.6, 0.95)
	var rope := MeshKit.matte(Color("7d6b4a"))
	var panels := [[Vector3(-half_length, 0, 5.2), Vector3(-half_length, 0, 2.4)], [Vector3(-half_length, 0, 2.4), Vector3(-half_length, 0, -0.4)], [Vector3(-half_length, 0, -0.4), Vector3(-2.75, 0, -2.95)],
		[Vector3(-2.75, 0, -2.95), Vector3(0, 0, -3.15)], [Vector3(0, 0, -3.15), Vector3(2.75, 0, -2.95)], [Vector3(2.75, 0, -2.95), Vector3(half_length, 0, -0.4)],
		[Vector3(half_length, 0, -0.4), Vector3(half_length, 0, 2.4)], [Vector3(half_length, 0, 2.4), Vector3(half_length, 0, 5.2)]]
	for pair: Array in panels:
		var p: Vector3 = pair[0]
		var q: Vector3 = pair[1]
		var mid := (p + q) * 0.5
		var wide := p.distance_to(q)
		var along := (q - p).normalized()
		var net := _textured(Vector2(wide, 2.0), mid + Vector3.UP * 1.05, Vector3(0, rad_to_deg(atan2(-along.z, along.x)), 0), wire, Vector2(wide * 6.0, 12.0), true)
		if absf(mid.x) > half_length - 0.2:
			_loose.append([net, net.position, 0 if mid.x < 0.0 else 1])
		for h: float in [0.10, 1.12, 2.08]:
			_rod(p + Vector3.UP * (h + rng.randf_range(-0.05, 0.05)), q + Vector3.UP * (h + rng.randf_range(-0.05, 0.05)), 0.035, wood, 7)
		var top := p + Vector3(rng.randf_range(-0.06, 0.06), 2.35, rng.randf_range(-0.06, 0.06))
		_rod(p, top, 0.065, wood, 8)
		for h: float in [1.12, 2.08]:
			MeshKit.add(self, MeshKit.cylinder(0.082, 0.082, 0.10, 8), rope, p.lerp(top, h / 2.35))
	# Nobody has washed this cloth since the last fight.
	_box(Vector3(0.44, 0.60, 0.012), Vector3(-1.45, 1.78, -3.02), Color("5e1c16"), Vector3(0, -4, 3))


func _bales(rng: RandomNumberGenerator) -> void:
	var straw := _straw()
	var twine := MeshKit.matte(Color("5c3a1e"))
	var put := func(at: Vector3, yaw: float) -> void:
		_slab(Vector3(1.06, 0.44, 0.52), at, straw, Vector3(0, yaw, 0))
		for x: float in [-0.27, 0.27]:
			_slab(Vector3(0.018, 0.456, 0.536), at + Vector3(x, 0, 0).rotated(Vector3.UP, deg_to_rad(yaw)), twine, Vector3(0, yaw, 0))
	for i in 9:
		var x := -4.9 + i * 1.22
		var back := -3.75 - 0.35 * cos(x * 0.5)
		put.call(Vector3(x, 0.22, back), rng.randf_range(-7, 7))
		if i % 3 != 1:
			put.call(Vector3(x + 0.30, 0.66, back - 0.05), rng.randf_range(-12, 12))
	for s: float in [-1.0, 1.0]:
		for k in 5:
			var z := -1.7 + k * 1.15
			put.call(Vector3(s * (half_length + 0.42), 0.22, z), 90 + rng.randf_range(-5, 5))
			if k != 2:
				put.call(Vector3(s * (half_length + 0.46), 0.66, z + 0.35), 90 + rng.randf_range(-9, 9))


## Adobe, tin, a hand-painted sign and all the bulbs they own.
func _barn(rng: RandomNumberGenerator) -> void:
	_slab(Vector3(26, 5.2, 0.2), Vector3(0, 2.2, -8.2), _worn(Color("4a2f21"), Color("251610"), 0.35, 0.96))
	_slab(Vector3(26, 0.8, 0.22), Vector3(0, 0.1, -8.18), _worn(Color("1c3c3b"), Color("0f2221"), 0.6, 0.96))
	var tin := [MeshKit.matte(Color("6d6257")), MeshKit.matte(Color("8b4f2e")), MeshKit.matte(Color("57504a"))]
	for i in 40:
		_slab(Vector3(0.34, 0.03, 3.6), Vector3(-7.8 + i * 0.4, 4.55 + 0.03 * (i % 2), -6.9), tin[(i / 5) % 3], Vector3(9, 0, 0))
	for x: float in [-6.4, -2.2, 2.2, 6.4]:
		_rod(Vector3(x, 0, -5.4), Vector3(x, 4.4, -5.4), 0.09, _worn(Color("6b4a2e"), Color("35231a"), 1.2, 0.95), 8)
	_box(Vector3(3.7, 0.86, 0.06), Vector3(0.0, 2.98, -5.32), Color("12302f"))
	_box(Vector3(3.86, 1.00, 0.04), Vector3(0.0, 2.98, -5.36), Color("7d5c22"))
	_label("EL PALENQUE", Vector3(0.0, 2.98, -5.28), Vector3.ZERO, 0.52, Color("d9b45e"))
	_label("SIN LEY", Vector3(-4.35, 2.35, -5.30), Vector3(0, 0, 5), 0.42, Color("a89f8b"))
	_label("APUESTAS", Vector3(4.35, 2.35, -5.30), Vector3(0, 0, -4), 0.42, Color("a8432c"))
	# Paper flags, cut by hand, on two strings; bulbs on two more.
	var paper := [Color("8f2f24"), Color("9a7c2c"), Color("236359"), Color("8a3c60"), Color("40598a"), Color("a39c8a")]
	for row in 2:
		var z := -3.45 - row * 1.35
		var high := 2.20 + row * 0.48
		var last := Vector3(-6.6, high + 0.35, z)
		for i in range(1, 25):
			var x := -6.6 + i * 0.55
			var sag := high + 0.35 * pow(absf(fposmod(x + 6.6, 4.4) - 2.2) / 2.2, 2.0)
			var next := Vector3(x, sag, z)
			_rod(last, next, 0.006, MeshKit.matte(Color("2a1c12")), 4)
			_box(Vector3(0.36, 0.30, 0.006), (last + next) * 0.5 + Vector3(0, -0.17, 0), paper[(i + row * 2) % paper.size()], Vector3(rng.randf_range(-14, 14), 0, 0))
			last = next
	for i in 15:
		var x := -5.6 + i * 0.8
		var y := 2.34 + 0.22 * pow(absf(fposmod(x + 5.6, 3.2) - 1.6) / 1.6, 2.0)
		var color: Color = [Color("ffcf73"), Color("ffcf73"), Color("ff8250"), Color("ffcf73"), Color("8fe0c0")][i % 5]
		_bulbs.append(MeshKit.add(self, MeshKit.blob(0.045, 0.060, 0.045, 8, 6), MeshKit.glow(color, 1.7), Vector3(x, y, -3.0)))
	for x: float in [-1.6, 1.6]:
		MeshKit.add(self, MeshKit.cylinder(0.05, 0.34, 0.20, 18), MeshKit.matte(Color("37433d")), Vector3(x, 3.72, -1.7))
		MeshKit.add(self, MeshKit.cylinder(0.27, 0.27, 0.02, 18), MeshKit.glow(Color("ffd58a"), 1.6), Vector3(x, 3.61, -1.7))
		_rod(Vector3(x, 3.8, -1.7), Vector3(x, 6.0, -1.7), 0.010, MeshKit.matte(Color("1d1511")), 4)
		_beam(Vector3(x, 3.6, -1.7), Vector3(x * 1.1, 0.0, -0.7), 0.27, 1.6, Color(1.0, 0.76, 0.42), 0.13)
	# Cages for the birds, crates, a barrel. They fight here on other nights.
	for p: Vector3 in [Vector3(-3.4, 1.10, -3.95), Vector3(3.75, 1.10, -3.9)]:
		_box(Vector3(0.50, 0.03, 0.40), p + Vector3(0, -0.21, 0), Color("5a3f28"))
		_box(Vector3(0.50, 0.03, 0.40), p + Vector3(0, 0.21, 0), Color("5a3f28"))
		for i in 6:
			for z: float in [-0.19, 0.19]:
				_box(Vector3(0.014, 0.42, 0.014), p + Vector3(-0.235 + i * 0.094, 0, z), Color("7a5a3a"))
		MeshKit.add(self, MeshKit.blob(0.13, 0.10, 0.08, 10, 6), MeshKit.matte(Color("7d2a16")), p + Vector3(0, -0.07, 0))
		MeshKit.add(self, MeshKit.blob(0.035, 0.09, 0.035, 8, 5), MeshKit.matte(Color("c9742a")), p + Vector3(0.09, 0.03, 0), Vector3(0, 0, -18))
		MeshKit.add(self, MeshKit.blob(0.030, 0.026, 0.012, 6, 4), MeshKit.matte(Color("d5261c")), p + Vector3(0.115, 0.125, 0))


## They stand right behind the bales, hats and all.
func _people(rng: RandomNumberGenerator) -> void:
	_crowd(4, 22, -4.9, 15.0, 0.05, Color(1.5, 1.05, 0.66))
	var brims := _multi(MeshKit.loft([[0.0, 0.215, 0.215], [0.018, 0.225, 0.225], [0.026, 0.115, 0.115], [0.12, 0.085, 0.085], [0.15, 0.05, 0.05]], 2.0, 14), 30)
	var felt := [Color("d8b878"), Color("8a6238"), Color("e2d3ac"), Color("4b3626"), Color("a83a28")]
	var heads: MultiMeshInstance3D = get_children().filter(func(n: Node) -> bool: return n.is_in_group(&"crowd"))[1]
	var i := 0
	while i < 30:
		var who := rng.randi() % heads.multimesh.instance_count
		var at := heads.multimesh.get_instance_transform(who).origin
		brims.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.2)), at + Vector3(0, 0.065, 0)))
		brims.multimesh.set_instance_color(i, (felt[rng.randi() % felt.size()] as Color) * lerpf(0.42, 0.14, clampf((-4.9 - at.z) / 2.3, 0.0, 1.0)))
		i += 1


func _alive() -> Array:
	return _bulbs


func _process(dt: float) -> void:
	super(dt)
	if _bulbs.size():                   # The generator coughs now and then.
		var dead := int(_t * 0.7) % _bulbs.size()
		for i in _bulbs.size():
			_bulbs[i].visible = i != dead or fposmod(_t * 9.0, 1.0) > 0.4


func struck(side: float, power: float, _at: Vector3) -> void:
	_shudder(side, 1.7 * power)


func thump(_side: float) -> Array:
	return [&"rattle", 0.9, 0.78]
