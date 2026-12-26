class_name Gear
extends Node3D
## What a gladiator wears and holds, from the lists in Armoury. Blade and shield are extra
## shapes on the bodies of the hands, so the physics engine itself stops them against flesh,
## bronze and each other. Armour is a set of pieces with a strength of their own; broken ones
## fall in the sand. Weight is real: it slows the arms and shortens the breath.

const Seg := BodyProfile.Seg
const TILT := 0.42                     ## Blade against forearm (rad): a grip, not a nail.
const HILT := 0.12                     ## Where the edge begins, from the fist (m).
const GRIP := 4.5

var fighter: Fighter
var kit := {}
var weapon: Dictionary                 ## Entry of Armoury.ITEMS.
var zones := {}                        ## zone -> { hp, nodes }
var _pieces: Array[Array] = []         ## [node, segment]
var _shield: Node3D
var _shield_item := {}
var _shield_shape: CollisionShape3D
var _sword_shape: CollisionShape3D
var _slip: Array[float] = [0.0, 0.0]   ## Seconds left while a jammed shield or blade slides free.
var _before: Array[float] = [1.0, 1.0] ## Quickness and wind of the naked man.
var _metals := {}


## kit: slot -> item id (see Armoury), plus crest: Color. Replaces whatever he had on.
static func arm(f: Fighter, wanted: Dictionary) -> Gear:
	if f.gear:
		f.gear.strip()
	var g := Gear.new()
	g.fighter = f
	g.kit = wanted
	g.weapon = Armoury.ITEMS[wanted.get("arma", "rudis")]
	f.gear = g
	f.add_child(g)
	g._embody()
	g._dress()
	return g


## Back to bare hands: every weight and shape is given back.
func strip() -> void:
	var rig := fighter.rig
	for pair: Array in [[_sword_shape, 1, weapon], [_shield_shape, 0, _shield_item]]:
		if pair[0]:
			(pair[0] as Node).get_parent().remove_child(pair[0])
			(pair[0] as Node).queue_free()
			rig.load_hand(pair[1], -pair[2].kg, -pair[2].spin)
	rig.stiffen_wrists(1.0 / GRIP)
	fighter.profile.quickness = _before[0]
	fighter.profile.wind = _before[1]
	fighter.arms.guard_hands = ArmController.GUARD
	fighter.arms.guard_elbows = ArmController.GUARD_ELBOW
	fighter.gear = null
	fighter.remove_child(self)
	queue_free()


## Which piece covers a segment, or an empty name.
static func zone_of(seg: int) -> StringName:
	match seg:
		Seg.HEAD: return &"head"
		Seg.CHEST: return &"chest"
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
	_before = [fighter.profile.quickness, fighter.profile.wind]
	var kg := Armoury.weight(kit)
	fighter.profile.quickness *= 1.0 - 0.012 * kg
	fighter.profile.wind *= 1.0 - 0.022 * kg
	_sword_shape = CollisionShape3D.new()
	var rod := CapsuleShape3D.new()
	rod.radius = 0.016
	rod.height = weapon.reach - HILT
	_sword_shape.shape = rod
	var way := Basis(Vector3.BACK, TILT)
	_sword_shape.transform = Transform3D(way, way * Vector3(0, -(HILT + weapon.reach) * 0.5, 0))
	rig.bodies[Seg.HAND_R].add_child(_sword_shape)
	# Steel and wood have weight: without it a jammed blade would wrench a hand of 400 grams.
	rig.stiffen_wrists(GRIP)
	rig.load_hand(1, weapon.kg, weapon.spin)
	var shield: String = kit.get("scudo", "")
	if shield != "":
		_shield_item = Armoury.ITEMS[shield]
		_shield_shape = CollisionShape3D.new()
		var plate := BoxShape3D.new()
		var r: float = _shield_item.radius
		plate.size = Vector3(0.035, r * (2.2 if shield == "scutum" else 1.8), r * (1.45 if shield == "scutum" else 1.8))
		_shield_shape.shape = plate
		rig.bodies[Seg.HAND_L].add_child(_shield_shape)
		rig.load_hand(0, _shield_item.kg, _shield_item.spin)
	fighter.arms.guard_hands = ArmController.SHIELD_GUARD if shield != "" else ArmController.SWORD_GUARD
	fighter.arms.guard_elbows = ArmController.SHIELD_ELBOW if shield != "" else ArmController.SWORD_ELBOW


## Unit vector from grip to tip.
func blade_axis() -> Vector3:
	return -(fighter.rig.rot[Seg.HAND_R] * Basis(Vector3.BACK, TILT)).y


## 0 at the hilt, 1 at the tip.
func along_blade(point: Vector3) -> float:
	return clampf(((point - fighter.rig.pos[Seg.HAND_R]).dot(blade_axis()) - HILT) / (weapon.reach - HILT), 0.0, 1.0)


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


# --- Looks ---------------------------------------------------------------------------------

func _metal(kind: String) -> StandardMaterial3D:
	if _metals.has(kind):
		return _metals[kind]
	var m: StandardMaterial3D
	match kind:
		"bronzo": m = ColosseumArena._bronze()
		"oro": m = _shiny(Color("d9a93c"), 0.24, 0.85)
		"ferro": m = _shiny(Color("5d636b"), 0.42, 0.75)
		"acciaio": m = _shiny(Color("c9ced4"), 0.22, 0.85)
		"ruggine": m = _shiny(Color("8a6a52"), 0.70, 0.35)
		"legno": m = MeshKit.matte(Color("9a6c3c"))
		_: m = MeshKit.matte(Color("5a3521"))
	_metals[kind] = m
	return m


static func _shiny(color: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m


func _dress() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var leather := _metal("cuoio")
	var bronze := _metal("bronzo")
	var crest: Color = kit.get("crest", Color("9c211c"))
	var paint := MeshKit.matte(crest)
	_draw_weapon()
	_draw_sleeve(kit.get("braccio", ""))
	_draw_greaves(kit.get("gambe", ""))
	_draw_helmet(kit.get("elmo", ""), paint)
	_draw_cuirass(kit.get("corazza", ""))
	# Belt: rope for a man with nothing, bronze for the others.
	var rich := kit.has("elmo") or kit.has("corazza") or kit.has("gambe")
	MeshKit.add(_piece(Seg.PELVIS), MeshKit.loft([[0.02, 0.135, 0.185], [0.11 if rich else 0.055, 0.130, 0.176]], 2.6, 20), bronze if rich else leather, Vector3.ZERO)
	if rich:
		for i in 5:
			_box(_piece(Seg.PELVIS), Vector3(0.012, 0.17, 0.045), Vector3(0.135 - absf(i - 2) * 0.012, -0.075, (i - 2) * 0.055), leather)
	_draw_shield(kit.get("scudo", ""), paint)
	_process(0.0)


func _draw_weapon() -> void:
	var hand := _piece(Seg.HAND_R)
	var blade := Node3D.new()
	hand.add_child(blade)
	blade.basis = Basis(Vector3.BACK, TILT)
	var leather := _metal("cuoio")
	var bronze := _metal("bronzo")
	var reach: float = weapon.reach
	var look: String = weapon.look
	var steel := _metal({"legno": "legno", "ruggine": "ruggine"}.get(look, "acciaio"))
	if look == "ascia":
		MeshKit.add(blade, MeshKit.cylinder(0.015, 0.018, reach + 0.12, 8), _metal("legno"), Vector3(0, -(reach - 0.12) * 0.5, 0))
		var head := MeshKit.add(blade, MeshKit.cylinder(0.105, 0.105, 0.016, 20), _metal("ferro"), Vector3(0.055, -reach + 0.085, 0), Vector3(90, 0, 0))
		head.scale = Vector3(0.75, 1, 1.0)
		_box(blade, Vector3(0.075, 0.055, 0.042), Vector3(-0.005, -reach + 0.085, 0), _metal("ferro"))
		return
	var from := HILT - 0.01
	if look == "sica":
		# Three straight pieces that bend forward.
		var at := Vector3(0, -from, 0)
		var step := (reach - from) / 3.0
		for i in 3:
			var turn := [0.18, -0.10, -0.55][i] as float
			var dir := Vector3(sin(-turn), -cos(turn), 0)
			_box(blade, Vector3([0.036, 0.034, 0.022][i], step * 1.08, 0.010), at + dir * step * 0.5, steel, Vector3(0, 0, rad_to_deg(-turn)))
			at += dir * step
	else:
		var wide := 0.052 if look != "spatha" else 0.046
		var long := reach - from - 0.09
		_box(blade, Vector3(wide, long, 0.010), Vector3(0, -from - long * 0.5, 0), steel)
		_box(blade, Vector3(wide * 0.34, long, 0.014), Vector3(0, -from - long * 0.5, 0), steel)
		var tip := MeshKit.add(blade, MeshKit.cylinder(wide * 0.5, 0.001, 0.09, 4), steel, Vector3(0, -reach + 0.045, 0))
		tip.scale = Vector3(1.0, 1, 0.28)
	_box(blade, Vector3(0.105, 0.030, 0.045), Vector3(0, -0.095, 0), _metal("legno") if look == "legno" else bronze)
	MeshKit.add(blade, MeshKit.cylinder(0.016, 0.016, 0.13, 8), leather, Vector3(0, -0.02, 0))
	MeshKit.add(blade, MeshKit.blob(0.028, 0.028, 0.028, 10, 6), _metal("legno") if look == "legno" else bronze, Vector3(0, 0.065, 0))


func _draw_sleeve(id: String) -> void:
	if id == "":
		return
	var it: Dictionary = Armoury.ITEMS[id]
	var a := _metal(it.metal)
	var b: Material = _metal("acciaio") if it.metal == "bronzo" else (_metal("bronzo") if it.metal == "ferro" else a)
	for i in 7:
		var on := Seg.UPPER_ARM_R if i < 4 else Seg.FOREARM_R
		var y := (0.12 - i * 0.055) if i < 4 else (0.10 - (i - 4) * 0.060)
		MeshKit.add(_piece(on, &"sleeve", it.hp), MeshKit.cylinder(0.066 - i * 0.0020, 0.071 - i * 0.0020, 0.050, 14), b if i % 2 else a, Vector3(0, y, 0))
	MeshKit.add(_piece(Seg.UPPER_ARM_R, &"sleeve", it.hp), MeshKit.blob(0.090, 0.070, 0.085, 14, 8), a, Vector3(0, 0.155, 0.012))


func _draw_greaves(id: String) -> void:
	if id == "":
		return
	var it: Dictionary = Armoury.ITEMS[id]
	for side in 2:
		var on := Seg.SHIN_L + side * 3
		var zone := &"greave_r" if side else &"greave_l"
		if it.metal == "cuoio":
			for i in 5:
				MeshKit.add(_piece(on, zone, it.hp), MeshKit.cylinder(0.060 + i * 0.0024, 0.063 + i * 0.0024, 0.036, 14), _metal("cuoio"), Vector3(0.006, -0.13 + i * 0.062, 0), Vector3(0, 0, 6 if i % 2 else -6))
			continue
		var greave := MeshKit.add(_piece(on, zone, it.hp), MeshKit.loft([[-0.17, 0.052, 0.052], [-0.05, 0.062, 0.062], [0.08, 0.070, 0.068], [0.19, 0.066, 0.064], [0.24, 0.050, 0.056]], 2.4, 16), _metal(it.metal), Vector3(0.012, -0.01, 0))
		greave.scale = Vector3(1.05, 1.0, 1.05)


func _draw_helmet(id: String, paint: Material) -> void:
	if id == "":
		return
	var it: Dictionary = Armoury.ITEMS[id]
	var metal := _metal(it.metal)
	var h := _piece(Seg.HEAD, &"head", it.hp)
	MeshKit.add(h, MeshKit.loft([[-0.015, 0.118, 0.094], [0.045, 0.122, 0.098], [0.095, 0.108, 0.088], [0.130, 0.072, 0.060], [0.146, 0.020, 0.018]], 2.1, 22), metal, Vector3(-0.004, 0.012, 0))
	if it.metal == "cuoio":
		MeshKit.add(h, MeshKit.loft([[-0.014, 0.124, 0.100], [0.014, 0.126, 0.101]], 2.0, 22), _metal("bronzo"), Vector3(-0.004, 0.012, 0))
		for s: float in [-1.0, 1.0]:
			_box(h, Vector3(0.030, 0.125, 0.008), Vector3(0.012, -0.060, s * 0.086), metal, Vector3(0, s * 9, 0))
		return
	MeshKit.add(h, MeshKit.loft([[-0.006, 0.165, 0.138], [0.006, 0.160, 0.133]], 2.0, 26), metal, Vector3(0.008, 0.020, 0))
	for s: float in [-1.0, 1.0]:
		_box(h, Vector3(0.088, 0.135, 0.010), Vector3(0.030, -0.062, s * 0.086), metal, Vector3(0, s * 9, 0))
	for i in 13:
		var a := lerpf(-0.55, 2.55, i / 12.0)
		_box(h, Vector3(0.030, 0.085, 0.026), Vector3(cos(a) * 0.145 - 0.012, sin(a) * 0.150 + 0.045, 0), paint, Vector3(0, 0, rad_to_deg(a) - 90))


func _draw_cuirass(id: String) -> void:
	if id == "":
		var strap := _piece(Seg.CHEST)
		if kit.has("braccio"):
			for i in 9:
				var u := i / 8.0
				_box(strap, Vector3(0.020, 0.062, 0.048), Vector3(0.128 + 0.012 * sin(u * PI), 0.14 - u * 0.27, lerpf(-0.13, 0.13, u)), _metal("cuoio"), Vector3(48, 0, 0))
		return
	var it: Dictionary = Armoury.ITEMS[id]
	var metal := _metal(it.metal)
	var c := _piece(Seg.CHEST, &"chest", it.hp)
	MeshKit.add(c, MeshKit.loft([[-0.150, 0.126, 0.168], [-0.060, 0.142, 0.182], [0.050, 0.152, 0.186], [0.125, 0.140, 0.168], [0.165, 0.112, 0.130]], 2.5, 28), metal, Vector3(0.004, 0, 0))
	for s: float in [-1.0, 1.0]:
		if it.metal != "cuoio":
			var pec := MeshKit.add(c, MeshKit.blob(0.030, 0.052, 0.066, 14, 8), metal, Vector3(0.130, 0.045, s * 0.070))
			pec.rotation_degrees.y = -s * 14.0
		_box(c, Vector3(0.17, 0.020, 0.050), Vector3(0.0, 0.172, s * 0.105), _metal("cuoio"))
	for i in 3:
		_box(c, Vector3(0.012, 0.018, 0.10), Vector3(0.140, -0.035 - i * 0.045, 0), _metal("bronzo") if it.metal == "cuoio" else metal)


func _draw_shield(id: String, paint: Material) -> void:
	if id == "":
		return
	var bronze := _metal("bronzo")
	_shield = Node3D.new()
	add_child(_shield)
	if id == "scutum":
		# Five boards round a curve.
		for i in 5:
			var a := (i - 2) * 0.24
			_box(_shield, Vector3(0.022, 0.80, 0.112), Vector3(cos(a) * 0.42 - 0.42, 0, sin(a) * 0.45), paint, Vector3(0, -rad_to_deg(a), 0))
			for s: float in [-1.0, 1.0]:
				_box(_shield, Vector3(0.030, 0.026, 0.114), Vector3(cos(a) * 0.42 - 0.42, s * 0.40, sin(a) * 0.45), bronze, Vector3(0, -rad_to_deg(a), 0))
		_box(_shield, Vector3(0.016, 0.62, 0.028), Vector3(0.014, 0, 0), bronze)
		MeshKit.add(_shield, MeshKit.blob(0.055, 0.085, 0.085, 16, 8), bronze, Vector3(0.020, 0, 0))
		return
	var k: float = Armoury.ITEMS[id].radius / 0.30
	MeshKit.add(_shield, MeshKit.cylinder(0.285 * k, 0.300 * k, 0.030, 32), paint, Vector3.ZERO, Vector3(0, 0, -90))
	MeshKit.add(_shield, MeshKit.cylinder(0.312 * k, 0.312 * k, 0.020, 32), bronze, Vector3(-0.012, 0, 0), Vector3(0, 0, -90))
	MeshKit.add(_shield, MeshKit.blob(0.055, 0.085 * k, 0.085 * k, 16, 8), bronze, Vector3(0.022, 0, 0))
	for i in 8:
		var a := TAU * i / 8.0
		_box(_shield, Vector3(0.010, 0.17 * k, 0.022), Vector3(0.020, cos(a) * 0.165 * k, sin(a) * 0.165 * k), bronze, Vector3(rad_to_deg(a), 0, 0))


func _piece(seg: int, zone := &"", hp := 0.0) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	_pieces.append([n, seg])
	if zone != &"":
		if not zones.has(zone):
			zones[zone] = {hp = hp, nodes = []}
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
