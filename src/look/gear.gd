class_name Gear
extends Node3D
## What a gladiator wears and holds. For now only the look; the physics comes next.

const Seg := BodyProfile.Seg

var fighter: Fighter
var _pieces: Array[Array] = []         ## [node, segment, offset in the bind pose]
var _shield: Node3D
var steel: StandardMaterial3D
var bronze: StandardMaterial3D
var leather: Material


static func arm(f: Fighter, crest: Color, helmet := true, shield := true, sleeve := true) -> Gear:
	var g := Gear.new()
	g.fighter = f
	f.add_child(g)
	g._build(crest, helmet, shield, sleeve)
	return g


func _build(crest: Color, helmet: bool, shield: bool, sleeve: bool) -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	steel = StandardMaterial3D.new()
	steel.albedo_color = Color("b9bcc2")
	steel.metallic = 0.7
	steel.roughness = 0.28
	bronze = ColosseumArena._bronze()
	leather = MeshKit.matte(Color("5a3520"))
	var red := MeshKit.matte(crest)
	# Gladius in the right hand: in line with the forearm, tip a little raised.
	var sword := _piece(Seg.HAND_R)
	var blade := Node3D.new()
	blade.transform.basis = Basis(Vector3.BACK, 0.42)
	sword.add_child(blade)
	_box(blade, Vector3(0.012, 0.50, 0.050), Vector3(0, -0.36, 0), steel)
	_box(blade, Vector3(0.018, 0.48, 0.012), Vector3(0, -0.35, 0), steel)
	var tip := MeshKit.add(blade, MeshKit.cylinder(0.026, 0.001, 0.09, 4), steel, Vector3(0, -0.65, 0))
	tip.scale = Vector3(0.28, 1, 1)
	_box(blade, Vector3(0.045, 0.030, 0.105), Vector3(0, -0.095, 0), bronze)
	MeshKit.add(blade, MeshKit.cylinder(0.016, 0.016, 0.13, 8), leather, Vector3(0, -0.02, 0))
	MeshKit.add(blade, MeshKit.blob(0.028, 0.028, 0.028, 10, 6), bronze, Vector3(0, 0.065, 0))
	# Segmented sleeve on the sword arm, greaves, belt.
	for i in (7 if sleeve else 0):
		var on := Seg.UPPER_ARM_R if i < 4 else Seg.FOREARM_R
		var y := (0.12 - i * 0.055) if i < 4 else (0.10 - (i - 4) * 0.060)
		MeshKit.add(_piece(on), MeshKit.cylinder(0.066 - i * 0.0020, 0.071 - i * 0.0020, 0.050, 14), steel if i % 2 else bronze, Vector3(0, y, 0))
	MeshKit.add(_piece(Seg.UPPER_ARM_R), MeshKit.blob(0.090, 0.070, 0.085, 14, 8), bronze, Vector3(0, 0.155, 0.012))
	for side in 2:
		var greave := MeshKit.add(_piece(Seg.SHIN_L + side * 3), MeshKit.loft([[-0.17, 0.052, 0.052], [-0.05, 0.062, 0.062], [0.08, 0.070, 0.068], [0.19, 0.066, 0.064], [0.24, 0.050, 0.056]], 2.4, 16), bronze, Vector3(0.012, -0.01, 0))
		greave.scale = Vector3(1.05, 1.0, 1.05)
	MeshKit.add(_piece(Seg.PELVIS), MeshKit.loft([[0.02, 0.135, 0.185], [0.11, 0.128, 0.172]], 2.6, 20), bronze, Vector3.ZERO)
	for i in 5:
		_box(_piece(Seg.PELVIS), Vector3(0.012, 0.17, 0.045), Vector3(0.135 - absf(i - 2) * 0.012, -0.075, (i - 2) * 0.055), leather)
	# A strap across the chest.
	var strap := _piece(Seg.CHEST)
	for i in 9:
		var u := i / 8.0
		_box(strap, Vector3(0.020, 0.062, 0.048), Vector3(0.128 + 0.012 * sin(u * PI), 0.14 - u * 0.27, lerpf(-0.13, 0.13, u)), leather, Vector3(48, 0, 0))
	if helmet:
		var h := _piece(Seg.HEAD)
		MeshKit.add(h, MeshKit.loft([[-0.015, 0.118, 0.094], [0.045, 0.122, 0.098], [0.095, 0.108, 0.088], [0.130, 0.072, 0.060], [0.146, 0.020, 0.018]], 2.1, 22), bronze, Vector3(-0.004, 0.012, 0))
		MeshKit.add(h, MeshKit.loft([[-0.006, 0.165, 0.138], [0.006, 0.160, 0.133]], 2.0, 26), bronze, Vector3(0.008, 0.020, 0))
		for s: float in [-1.0, 1.0]:
			_box(h, Vector3(0.088, 0.135, 0.010), Vector3(0.030, -0.062, s * 0.086), bronze, Vector3(0, s * 9, 0))
		for i in 13:
			var a := lerpf(-0.55, 2.55, i / 12.0)
			_box(h, Vector3(0.030, 0.085, 0.026), Vector3(cos(a) * 0.145 - 0.012, sin(a) * 0.150 + 0.045, 0), red, Vector3(0, 0, rad_to_deg(a) - 90))
	if shield:
		_shield = Node3D.new()
		add_child(_shield)
		var plate := MeshKit.add(_shield, MeshKit.cylinder(0.285, 0.300, 0.030, 32), red, Vector3.ZERO, Vector3(0, 0, -90))
		plate.name = "Plate"
		MeshKit.add(_shield, MeshKit.cylinder(0.312, 0.312, 0.020, 32), bronze, Vector3(-0.012, 0, 0), Vector3(0, 0, -90))
		MeshKit.add(_shield, MeshKit.blob(0.055, 0.085, 0.085, 16, 8), bronze, Vector3(0.022, 0, 0))
		for i in 8:
			var a := TAU * i / 8.0
			_box(_shield, Vector3(0.010, 0.17, 0.022), Vector3(0.020, cos(a) * 0.165, sin(a) * 0.165), bronze, Vector3(rad_to_deg(a), 0, 0))
	_process(0.0)


func _piece(seg: int) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	_pieces.append([n, seg])
	return n


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material, degrees := Vector3.ZERO) -> void:
	MeshKit.add(parent, MeshKit.box(size), material, at, degrees)


func _process(_dt: float) -> void:
	for p in _pieces:
		(p[0] as Node3D).global_transform = fighter.rig.bodies[p[1]].get_global_transform_interpolated()
	if _shield:
		# Held upright in front of the left fist.
		var hand := fighter.rig.bodies[Seg.HAND_L].get_global_transform_interpolated().origin
		var f := fighter.facing_basis()
		_shield.global_transform = Transform3D(f * Basis(Vector3.UP, 0.22) * Basis(Vector3.BACK, 0.06), hand + f.x * 0.075 + Vector3.DOWN * 0.09)
