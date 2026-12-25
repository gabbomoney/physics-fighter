class_name CharacterLook
extends RefCounted
## Dresses a physical fighter. Every mesh hangs from a simulated segment, so the look
## follows the ragdoll exactly. Segment space: +X forward, +Y up along the bone.

const Seg := BodyProfile.Seg

var f: Fighter
var s: float
var corner: Color             ## Glove colour: tells the two fighters apart.


static func dress(fighter: Fighter, corner_color: Color) -> void:
	var look := CharacterLook.new()
	look.f = fighter
	look.s = fighter.profile.scale
	look.corner = corner_color
	match fighter.profile.look:
		&"nico": look._nico()
		&"bruno": look._bruno()
		_: MannequinVisual.dress(fighter)


func _put(seg: int, mesh: Mesh, color: Color, at := Vector3.ZERO, degrees := Vector3.ZERO, outline := 0.0065) -> MeshInstance3D:
	var mi := MeshKit.add(f.rig.bodies[seg], mesh, MeshKit.toon(color, outline), at * s, degrees)
	mi.scale = Vector3.ONE * s
	return mi


## Tapered limb centred on its segment. overlap hides the joint inside the next part.
func _limb(seg: int, length: float, top: float, bottom: float, color: Color, overlap := 0.03) -> void:
	var h := length * 0.5
	var mid := (top + bottom) * 0.5
	_put(seg, MeshKit.loft([
		[-h - overlap, bottom * 0.45, bottom * 0.45], [-h - overlap * 0.4, bottom * 0.9, bottom * 0.9],
		[-h * 0.5, mid * 0.97, mid * 0.97], [h * 0.35, top * 1.04, top * 1.04],
		[h + overlap * 0.4, top * 0.9, top * 0.9], [h + overlap, top * 0.45, top * 0.45]]), color)


func _gloves() -> void:
	for side in 2:
		var hand := Seg.HAND_L + side * 3
		_put(hand, MeshKit.loft([
			[-0.078, 0.022, 0.02, 0.008], [-0.062, 0.056, 0.05, 0.010], [-0.012, 0.074, 0.064, 0.008],
			[0.035, 0.060, 0.054], [0.055, 0.044, 0.042]], 2.5), corner)
		_put(hand, MeshKit.loft([[0.045, 0.046, 0.044], [0.095, 0.050, 0.047], [0.10, 0.03, 0.03]], 2.0), Color("f3ead6"))
		_put(hand, MeshKit.blob(0.026, 0.040, 0.024, 10, 6), corner.darkened(0.15), Vector3(0.03, 0.0, -0.056 if side == 0 else 0.056) * -1.0)


func _shoe(side: int, color: Color, sole: Color, high: bool) -> void:
	var foot := Seg.FOOT_L + side * 3
	_put(foot, MeshKit.loft([[-0.040, 0.142, 0.056], [-0.018, 0.145, 0.058]], 3.0), sole)
	_put(foot, MeshKit.loft([[-0.020, 0.132, 0.050], [0.005, 0.126, 0.050, -0.004], [0.030, 0.090, 0.044, -0.036], [0.052, 0.058, 0.043, -0.056]], 2.4), color)
	if high:
		_put(foot, MeshKit.loft([[0.03, 0.058, 0.050, -0.055], [0.13, 0.060, 0.056, -0.055], [0.145, 0.064, 0.060, -0.055]], 2.0), color)


func _eye(at: Vector3, radius: float, pupil: Color, look_down := 0.0) -> void:
	_put(Seg.HEAD, MeshKit.blob(radius * 0.55, radius, radius, 12, 7), Color("fbf7ec"), at, Vector3.ZERO, 0.004)
	_put(Seg.HEAD, MeshKit.blob(radius * 0.2, radius * 0.42, radius * 0.42, 10, 6), pupil,
		at + Vector3(radius * 0.52, -look_down, 0), Vector3.ZERO, 0.0)


## Nico Zolfo: lanky, sleepless inventor. Ginger curls, green goggles, mustard overalls.
func _nico() -> void:
	var skin := Color("e9a57e")
	var overall := Color("e0a321")
	var tee := Color("6c3f9e")
	var hair := Color("e4532d")
	var rubber := Color("2f7f5f")
	_put(Seg.PELVIS, MeshKit.loft([[-0.10, 0.075, 0.105], [-0.05, 0.098, 0.138], [0.05, 0.094, 0.130], [0.11, 0.085, 0.120]], 2.5), overall)
	_put(Seg.ABDOMEN, MeshKit.loft([[-0.11, 0.086, 0.122], [0.0, 0.082, 0.114], [0.12, 0.090, 0.124]], 2.4), overall)
	_put(Seg.CHEST, MeshKit.loft([[-0.17, 0.088, 0.120], [-0.03, 0.105, 0.148], [0.09, 0.100, 0.165], [0.145, 0.068, 0.120], [0.165, 0.040, 0.055]], 2.4), tee)
	_put(Seg.CHEST, MeshKit.loft([[-0.17, 0.097, 0.112], [-0.02, 0.113, 0.106], [0.03, 0.110, 0.098]], 3.2), overall)
	for z: float in [-1.0, 1.0]:
		_put(Seg.CHEST, MeshKit.box(Vector3(0.020, 0.15, 0.034)), overall, Vector3(0.098, 0.085, z * 0.078), Vector3(0, 0, 14))
		_put(Seg.CHEST, MeshKit.box(Vector3(0.020, 0.30, 0.034)), overall, Vector3(-0.090, 0.01, z * 0.078))
		_put(Seg.CHEST, MeshKit.box(Vector3(0.17, 0.020, 0.034)), overall, Vector3(0.0, 0.155, z * 0.078))
		_put(Seg.CHEST, MeshKit.blob(0.010, 0.017, 0.017, 10, 6), Color("f3ead6"), Vector3(0.118, 0.025, z * 0.075), Vector3.ZERO, 0.004)
	_put(Seg.CHEST, MeshKit.box(Vector3(0.016, 0.075, 0.105)), overall.darkened(0.16), Vector3(0.112, -0.065, 0))
	_put(Seg.CHEST, MeshKit.cylinder(0.007, 0.007, 0.10, 8), Color("cfd6dc"), Vector3(0.122, -0.02, 0.028), Vector3(0, 0, -6), 0.004)
	_limb(Seg.NECK, 0.12, 0.043, 0.046, skin)
	for side in 2:
		var a := Seg.UPPER_ARM_L + side * 3
		_limb(a, 0.29, 0.054, 0.042, tee)
		_put(a, MeshKit.loft([[-0.075, 0.047, 0.047], [-0.045, 0.049, 0.049]]), Color("f3ead6"))
		_limb(a + 1, 0.26, 0.041, 0.034, skin)
		var l := Seg.THIGH_L + side * 3
		_limb(l, 0.44, 0.080, 0.058, overall, 0.045)
		_limb(l + 1, 0.42, 0.057, 0.050, overall)
		_shoe(side, rubber, Color("1f3b33"), true)
	_gloves()
	# Head: long jaw, big nose, uneven grin.
	_put(Seg.HEAD, MeshKit.loft([
		[-0.150, 0.030, 0.028, 0.040], [-0.128, 0.060, 0.052, 0.030], [-0.070, 0.082, 0.070, 0.014], [0.0, 0.096, 0.082],
		[0.070, 0.098, 0.086, -0.006], [0.120, 0.074, 0.068, -0.014], [0.145, 0.03, 0.03, -0.018]], 2.2), skin)
	_put(Seg.HEAD, MeshKit.loft([[-0.020, 0.024, 0.021, 0.012], [0.008, 0.026, 0.018, 0.006], [0.050, 0.012, 0.012]], 2.0), skin.darkened(0.06), Vector3(0.100, -0.012, 0))
	for z: float in [-1.0, 1.0]:
		_put(Seg.HEAD, MeshKit.blob(0.020, 0.032, 0.012, 10, 6), skin.darkened(0.06), Vector3(-0.008, 0.0, z * 0.090))
		var ring := TorusMesh.new()
		ring.inner_radius = 0.026
		ring.outer_radius = 0.041
		ring.rings = 16
		ring.ring_segments = 8
		_put(Seg.HEAD, ring, Color("3b3b46"), Vector3(0.086, 0.045, z * 0.040), Vector3(0, 0, 90))
		_put(Seg.HEAD, MeshKit.blob(0.012, 0.030, 0.030, 12, 6), Color("7ff0a4"), Vector3(0.089, 0.045, z * 0.040), Vector3.ZERO, 0.0)
		_put(Seg.HEAD, MeshKit.blob(0.004, 0.0085 if z < 0 else 0.0115, 0.0085 if z < 0 else 0.0115, 8, 5), Color("16161c"), Vector3(0.1005, 0.043, z * 0.036), Vector3.ZERO, 0.0)
		_put(Seg.HEAD, MeshKit.box(Vector3(0.10, 0.016, 0.008)), Color("3b3b46"), Vector3(0.028, 0.045, z * 0.088), Vector3(0, z * 9, 0), 0.0)
		_put(Seg.HEAD, MeshKit.loft([[-0.006, 0.010, 0.030], [0.008, 0.007, 0.024]], 2.4), hair, Vector3(0.094, 0.098, z * 0.040), Vector3(z * 16, 0, 0), 0.003)
	_put(Seg.HEAD, MeshKit.blob(0.014, 0.020, 0.046, 12, 6), Color("5a1622"), Vector3(0.080, -0.074, 0), Vector3(6, 0, 0), 0.004)
	_put(Seg.HEAD, MeshKit.box(Vector3(0.010, 0.012, 0.066)), Color("fbf3d6"), Vector3(0.091, -0.066, 0), Vector3(6, 0, 0), 0.0)
	# A mass of curls swept backwards.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 17:
		var a := TAU * i * 0.381966
		var up := 1.0 - i / 17.0 * 1.15
		var ring_r := sqrt(maxf(1.0 - up * up, 0.0))
		var p := Vector3(-0.045 - absf(cos(a)) * ring_r * 0.075, 0.070 + up * 0.098, sin(a) * ring_r * 0.098)
		var r := rng.randf_range(0.038, 0.058)
		_put(Seg.HEAD, MeshKit.blob(r, r * 0.92, r, 10, 6), hair if i % 3 else hair.lightened(0.14), p)
	_put(Seg.HEAD, MeshKit.blob(0.030, 0.042, 0.027, 10, 6), hair.lightened(0.14), Vector3(0.050, 0.150, 0.018), Vector3(0, 0, -28))


## Bruno Cenere: heavy, methodical, never raises his voice. Silver hair, burgundy waistcoat.
func _bruno() -> void:
	var skin := Color("c98a66")
	var vest := Color("7a1f33")
	var shirt := Color("3d4654")
	var trousers := Color("23252e")
	var silver := Color("c9ced6")
	_put(Seg.PELVIS, MeshKit.loft([[-0.10, 0.090, 0.120], [-0.05, 0.118, 0.158], [0.05, 0.120, 0.158], [0.10, 0.115, 0.150]], 2.6), trousers)
	_put(Seg.PELVIS, MeshKit.loft([[0.062, 0.124, 0.160], [0.098, 0.126, 0.160]], 2.6), Color("15161b"))
	_put(Seg.PELVIS, MeshKit.box(Vector3(0.012, 0.034, 0.048)), Color("d8b25a"), Vector3(0.124, 0.080, 0), Vector3.ZERO, 0.004)
	_put(Seg.ABDOMEN, MeshKit.loft([[-0.095, 0.120, 0.156, 0.004], [0.0, 0.126, 0.158, 0.010], [0.12, 0.122, 0.162]], 2.5), vest)
	_put(Seg.CHEST, MeshKit.loft([[-0.17, 0.120, 0.160], [-0.02, 0.130, 0.184], [0.09, 0.120, 0.196], [0.145, 0.082, 0.140], [0.170, 0.050, 0.065]], 2.5), vest)
	# Shirt front, tie, lapels and buttons.
	_put(Seg.CHEST, MeshKit.loft([[-0.02, 0.012, 0.010], [0.13, 0.014, 0.058]], 3.0), shirt.lightened(0.15), Vector3(0.112, 0.005, 0), Vector3(0, 0, 14))
	_put(Seg.CHEST, MeshKit.loft([[-0.105, 0.008, 0.004], [-0.070, 0.010, 0.024], [0.075, 0.010, 0.012], [0.100, 0.014, 0.020]], 3.0), Color("dd8a1c"), Vector3(0.130, 0.030, 0), Vector3(0, 0, 12), 0.004)
	for z: float in [-1.0, 1.0]:
		_put(Seg.CHEST, MeshKit.box(Vector3(0.010, 0.155, 0.030)), vest.darkened(0.28), Vector3(0.121, 0.055, z * 0.050), Vector3(z * -17, 0, 12), 0.004)
		_put(Seg.CHEST, MeshKit.box(Vector3(0.040, 0.030, 0.052)), shirt.lightened(0.15), Vector3(0.052, 0.150, z * 0.034), Vector3(z * 22, z * -20, 0))
	for y: float in [-0.10, -0.045]:
		_put(Seg.CHEST, MeshKit.blob(0.007, 0.011, 0.011, 8, 5), Color("d8b25a"), Vector3(0.130, y, 0.0), Vector3.ZERO, 0.003)
	_limb(Seg.NECK, 0.11, 0.060, 0.066, skin)
	for side in 2:
		var a := Seg.UPPER_ARM_L + side * 3
		_limb(a, 0.29, 0.070, 0.055, shirt)
		_limb(a + 1, 0.26, 0.054, 0.042, skin)
		_put(a + 1, MeshKit.loft([[0.065, 0.058, 0.058], [0.135, 0.062, 0.062]], 2.0), shirt.lightened(0.10))
		var l := Seg.THIGH_L + side * 3
		_limb(l, 0.44, 0.096, 0.070, trousers, 0.045)
		_limb(l + 1, 0.42, 0.069, 0.058, trousers)
		_shoe(side, Color("4a2c1e"), Color("14110f"), false)
	_gloves()
	# Head: square jaw, heavy brow, big moustache.
	_put(Seg.HEAD, MeshKit.loft([
		[-0.130, 0.050, 0.050, 0.020], [-0.108, 0.080, 0.076, 0.014], [-0.055, 0.098, 0.092, 0.004], [0.010, 0.102, 0.094],
		[0.075, 0.098, 0.090, -0.004], [0.120, 0.070, 0.066, -0.008], [0.138, 0.03, 0.03, -0.010]], 2.7), skin)
	_put(Seg.HEAD, MeshKit.loft([[-0.022, 0.026, 0.026, 0.006], [0.004, 0.022, 0.021, 0.002], [0.045, 0.012, 0.014]], 2.4), skin.darkened(0.06), Vector3(0.104, -0.006, 0))
	for z: float in [-1.0, 1.0]:
		_put(Seg.HEAD, MeshKit.blob(0.022, 0.032, 0.014, 10, 6), skin.darkened(0.06), Vector3(-0.004, 0.0, z * 0.100))
		_eye(Vector3(0.090, 0.034, z * 0.040), 0.0185, Color("2b3a4a"))
		_put(Seg.HEAD, MeshKit.loft([[-0.013, 0.016, 0.026], [0.006, 0.013, 0.031], [0.014, 0.008, 0.026]], 2.4), silver.darkened(0.25), Vector3(0.097, 0.064, z * 0.042), Vector3(z * -16, 0, -8), 0.004)
		_put(Seg.HEAD, MeshKit.loft([[-0.036, 0.007, 0.010], [-0.018, 0.018, 0.022], [0.012, 0.016, 0.018]], 2.0), silver, Vector3(0.104, -0.050, z * 0.028), Vector3(z * -40, 0, 0), 0.005)
		_put(Seg.HEAD, MeshKit.box(Vector3(0.040, 0.070, 0.012)), silver.darkened(0.1), Vector3(-0.004, 0.030, z * 0.095))
	_put(Seg.HEAD, MeshKit.box(Vector3(0.006, 0.007, 0.045)), Color("6b2f2a"), Vector3(0.098, -0.090, 0), Vector3.ZERO, 0.0)
	# Slicked-back hair with a parting, and an old scar through one brow.
	_put(Seg.HEAD, MeshKit.loft([[-0.055, 0.050, 0.085, -0.062], [0.010, 0.072, 0.101, -0.044], [0.075, 0.100, 0.102, -0.016],
		[0.118, 0.092, 0.084, -0.014], [0.148, 0.050, 0.045, -0.022]], 2.4), silver)
	_put(Seg.HEAD, MeshKit.loft([[-0.020, 0.030, 0.090], [0.012, 0.044, 0.084], [0.030, 0.016, 0.050]], 2.2), silver.lightened(0.12), Vector3(0.050, 0.112, 0), Vector3(0, 0, -16))
	_put(Seg.HEAD, MeshKit.box(Vector3(0.006, 0.052, 0.006)), Color("e8b79a"), Vector3(0.101, 0.058, 0.052), Vector3(12, 0, 0), 0.0)
