class_name Gear
extends Node3D
## What a gladiator wears and holds. Blade and shield are extra shapes on the bodies of
## the hands, so the physics engine itself stops them against flesh, bronze and each other.
## Armour is a set of pieces with a strength of their own; broken ones fall in the sand.

const Seg := BodyProfile.Seg
const TILT := 0.42                     ## Blade against forearm (rad): a grip, not a nail.
const BLADE := Vector2(0.12, 0.70)     ## From the fist to the tip (m).
## Zone -> strength. What covers a zone must go before the zone can be opened.
const STRENGTH := {&"head": 95.0, &"sleeve": 70.0, &"greave_l": 60.0, &"greave_r": 60.0}

var fighter: Fighter
var zones := {}                        ## zone -> { hp, nodes }
var _pieces: Array[Array] = []         ## [node, segment]
var _shield: Node3D
var _shield_shape: CollisionShape3D
var _sword_shape: CollisionShape3D
var _slip: Array[float] = [0.0, 0.0]   ## Seconds left while a jammed shield or blade slides free.
var steel: StandardMaterial3D
var bronze: StandardMaterial3D
var leather: Material


## kit: { crest: Color, helmet, shield, sleeve, greaves: bool }
static func arm(f: Fighter, kit: Dictionary) -> Gear:
	var g := Gear.new()
	g.fighter = f
	f.gear = g
	f.add_child(g)
	g._build(kit.crest, kit.get("helmet", true), kit.get("shield", true), kit.get("sleeve", true), kit.get("greaves", true))
	g._embody()
	return g


## Which piece covers a segment, or an empty name.
static func zone_of(seg: int) -> StringName:
	match seg:
		Seg.HEAD: return &"head"
		Seg.UPPER_ARM_R, Seg.FOREARM_R, Seg.HAND_R: return &"sleeve"
		Seg.SHIN_L, Seg.FOOT_L: return &"greave_l"
		Seg.SHIN_R, Seg.FOOT_R: return &"greave_r"
	return &""


func covers(seg: int) -> bool:
	return zones.has(zone_of(seg))


## Returns true when this blow tears the piece off.
func batter(seg: int, force: float, push: Vector3) -> bool:
	var zone := zone_of(seg)
	if not zones.has(zone):
		return false
	zones[zone].hp -= force
	if zones[zone].hp > 0.0:
		return false
	for node: Node3D in zones[zone].nodes:
		_drop(node, push)
	zones.erase(zone)
	return true


## A piece of bronze on its own way to the ground.
func _drop(node: Node3D, push: Vector3) -> void:
	for k in range(_pieces.size() - 1, -1, -1):
		if _pieces[k][0] == node:
			_pieces.remove_at(k)
	var body := RigidBody3D.new()
	body.mass = 0.6
	body.collision_layer = 0
	body.collision_mask = 1
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.06
	shape.shape = ball
	body.add_child(shape)
	get_parent().get_parent().add_child(body)
	body.global_transform = node.global_transform
	node.reparent(body, false)
	node.transform = Transform3D.IDENTITY
	body.linear_velocity = push.limit_length(3.0) * 0.5 + Vector3(randf_range(-0.6, 0.6), randf_range(1.2, 2.6), randf_range(0.2, 1.2))
	body.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	fighter.tree_exiting.connect(body.queue_free)


func _embody() -> void:
	var rig := fighter.rig
	var sword := CollisionShape3D.new()
	var rod := CapsuleShape3D.new()
	rod.radius = 0.016
	rod.height = BLADE.y - BLADE.x
	sword.shape = rod
	var way := Basis(Vector3.BACK, TILT)
	sword.transform = Transform3D(way, way * Vector3(0, -(BLADE.x + BLADE.y) * 0.5, 0))
	rig.bodies[Seg.HAND_R].add_child(sword)
	_sword_shape = sword
	if _shield:
		_shield_shape = CollisionShape3D.new()
		var plate := BoxShape3D.new()
		plate.size = Vector3(0.035, 0.54, 0.54)
		_shield_shape.shape = plate
		rig.bodies[Seg.HAND_L].add_child(_shield_shape)
	rig.stiffen_wrists(4.5)
	# Steel and wood have weight: without it a jammed blade would wrench a hand of 400 grams.
	rig.load_hand(1, 0.9, 0.022)
	if _shield:
		rig.load_hand(0, 1.4, 0.030)


## Unit vector from grip to tip.
func blade_axis() -> Vector3:
	return -(fighter.rig.rot[Seg.HAND_R] * Basis(Vector3.BACK, TILT)).y


## 0 at the guard, 1 at the tip.
func along_blade(point: Vector3) -> float:
	return clampf(((point - fighter.rig.pos[Seg.HAND_R]).dot(blade_axis()) - BLADE.x) / (BLADE.y - BLADE.x), 0.0, 1.0)


func has_sword() -> bool:
	return not fighter.rig.severed[1]


func has_shield() -> bool:
	return _shield != null and not fighter.rig.severed[0]


## The shield stays upright whatever the forearm does: a strap and a grip hold it.
func _physics_process(dt: float) -> void:
	for side in 2:
		var shape := _shield_shape if side == 0 else _sword_shape
		if shape == null or fighter.rig.severed[side]:
			continue
		# Wedged between two bodies it would pull the wrist apart: let it slide out instead.
		var hand := Seg.HAND_L + side * 3
		if fighter.rig.joint_position(hand).distance_to(fighter.rig.joint_position_from_parent(hand)) > 0.035:
			_slip[side] = 0.10
		_slip[side] -= dt
		if shape.disabled != (_slip[side] > 0.0):
			shape.disabled = _slip[side] > 0.0
	if _shield_shape and has_shield():
		var hand := fighter.rig.bodies[Seg.HAND_L].global_transform
		_shield_shape.transform = hand.affine_inverse() * _shield_at(hand.origin)


func _shield_at(hand: Vector3) -> Transform3D:
	var f := fighter.facing_basis()
	return Transform3D(f * Basis(Vector3.UP, 0.22) * Basis(Vector3.BACK, 0.06), hand + f.x * 0.075 + Vector3.DOWN * 0.09)


func _build(crest: Color, helmet: bool, shield: bool, sleeve: bool, greaves: bool) -> void:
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
	blade.transform.basis = Basis(Vector3.BACK, TILT)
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
		MeshKit.add(_piece(on, &"sleeve"), MeshKit.cylinder(0.066 - i * 0.0020, 0.071 - i * 0.0020, 0.050, 14), steel if i % 2 else bronze, Vector3(0, y, 0))
	MeshKit.add(_piece(Seg.UPPER_ARM_R), MeshKit.blob(0.090, 0.070, 0.085, 14, 8), bronze, Vector3(0, 0.155, 0.012))
	for side in (2 if greaves else 0):
		var greave := MeshKit.add(_piece(Seg.SHIN_L + side * 3, &"greave_r" if side else &"greave_l"), MeshKit.loft([[-0.17, 0.052, 0.052], [-0.05, 0.062, 0.062], [0.08, 0.070, 0.068], [0.19, 0.066, 0.064], [0.24, 0.050, 0.056]], 2.4, 16), bronze, Vector3(0.012, -0.01, 0))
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
		var h := _piece(Seg.HEAD, &"head")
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


func _piece(seg: int, zone := &"") -> Node3D:
	var n := Node3D.new()
	add_child(n)
	_pieces.append([n, seg])
	if zone != &"":
		if not zones.has(zone):
			zones[zone] = {hp = STRENGTH[zone], nodes = []}
		zones[zone].nodes.append(n)
	return n


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material, degrees := Vector3.ZERO) -> void:
	MeshKit.add(parent, MeshKit.box(size), material, at, degrees)


func _process(_dt: float) -> void:
	var spin := fighter.visual.transform if fighter.visual and fighter.visual.turn != 0.0 else Transform3D.IDENTITY
	for p in _pieces:
		(p[0] as Node3D).global_transform = spin * fighter.rig.bodies[p[1]].get_global_transform_interpolated()
	if _shield:
		var hand := fighter.rig.bodies[Seg.HAND_L].get_global_transform_interpolated()
		if has_shield():
			_shield.global_transform = spin * _shield_at(hand.origin)
		elif _shield_shape:
			_shield.global_transform = hand * _shield_shape.transform
