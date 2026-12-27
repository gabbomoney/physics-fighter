class_name Gear
extends Node3D
## What a gladiator wears and holds, from the lists in Armoury. Blade and shield are extra
## shapes on the bodies of the hands, so the physics engine itself stops them against flesh,
## bronze and each other. Armour is a set of pieces with a strength of their own; broken ones
## fall in the sand. Weight is real: it slows the arms and shortens the breath.

const Seg := BodyProfile.Seg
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
var _blade: Node3D                     ## What is drawn in the hand.
var inside: Fighter                    ## Whoever has this blade in his body right now...
var inside_seg := 0                    ## ...and where.
var inside_time := 0.0

var _aim := Vector3.UP                 ## Where the blade points (world).
var _turning := Vector3.ZERO           ## How fast that direction is changing.
var _angle := 0.9                      ## The same in the plane of the fight: 0 = at him, PI/2 = up.
var _wound := Vector2.ZERO             ## Where the hand was drawn back to.
var thrusting := false
var _bounce := 0.0                     ## Seconds since a blow without a point has landed, counting down.
var _found := false                     ## This thrust has already gone in.
var _rest: Transform3D                 ## Blade against hand, for the moments nobody steers it.

signal pulled_out(victim: Fighter, seg: int)


## A thing left in somebody: goes wherever that part of him goes.
class Stuck extends Node3D:
	var body: RigidBody3D
	var at: Transform3D
	func _process(_dt: float) -> void:
		global_transform = body.get_global_transform_interpolated() * at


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
	if bladed():
		_thrust(false)
		rig.stiffen_wrists(1.0 / GRIP)
	elif not weapon.is_empty():
		rig.load_hand(1, -weapon.kg, -weapon.spin)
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
	if not bladed():
		rig.load_hand(1, weapon.kg, weapon.spin)      # A stone is a heavier fist, nothing else.
		return
	_slip[1] = 0.25                                   # In his hand, but not yet between them.
	_sword_shape = CollisionShape3D.new()
	var rod := CapsuleShape3D.new()
	rod.radius = 0.016
	rod.height = weapon.reach - HILT
	_sword_shape.shape = rod
	_steer(1.0)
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


## Something long enough to keep people away. A stone is not.
func bladed() -> bool:
	return not weapon.get("blunt", false)


func pointed() -> bool:
	return weapon.look in ["gladio", "ruggine", "sica", "spatha"]


## Point first and fast: it goes in. While it is inside the engine lets it pass.
func pierce(foe: Fighter, seg: int) -> void:
	if inside or not pointed():
		return
	inside = foe
	_found = true
	fighter.arms.hold = 0.42          # It stays in there a moment. So does he.
	inside_seg = seg
	inside_time = 0.0
	_sword_shape.disabled = true


## The part of him this blade is going through, -1 = none.
func crosses(foe: Fighter) -> int:
	var hand := fighter.rig.pos[Seg.HAND_R]
	for seg: int in [Seg.CHEST, Seg.ABDOMEN, Seg.HEAD, Seg.NECK, Seg.PELVIS, Seg.THIGH_L, Seg.THIGH_R]:
		var wide := 0.145 if seg <= Seg.CHEST else 0.085
		var q := Geometry3D.get_closest_point_to_segment(foe.rig.pos[seg], hand + _aim * HILT, hand + _aim * float(weapon.reach))
		if q.distance_to(foe.rig.pos[seg]) < wide * foe.profile.scale:
			return seg
	return -1


## The point is on its way and has not found anybody yet. While it is, nothing stops it: from
## close up the blade already leans on him, and leaning is not a way of getting in.
func seeking() -> bool:
	return thrusting and inside == null and not _found and fighter.arms.offset[1].x > 0.08


## It has just hit something hard: him.
func rebound() -> void:
	_bounce = 0.45


## The dead man keeps the blade.
func leave_in() -> void:
	var stuck := Stuck.new()
	stuck.top_level = true
	stuck.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	stuck.body = inside.rig.bodies[inside_seg]
	stuck.at = stuck.body.global_transform.affine_inverse() * _blade.global_transform
	inside.add_child(stuck)
	_blade.reparent(stuck, false)
	_blade.transform = Transform3D.IDENTITY
	strip()


## The same object, without anybody holding it.
static func picture(id: String) -> Node3D:
	var g := Gear.new()
	g.weapon = Armoury.ITEMS[id]
	var n := Node3D.new()
	g._paint_weapon(n)
	g.free()
	return n


## Unit vector from grip to tip.
func blade_axis() -> Vector3:
	return _aim


## The wrist. A hand that goes straight sends the point; one that comes from above or from
## below swings the edge through. All in the plane of the fight, where the finger draws.
func _steer(dt: float) -> void:
	var f := fighter.facing_basis()
	var hand := fighter.rig.pos[Seg.HAND_R]
	var before := _aim
	var foe := fighter.opponent
	var off := fighter.arms.offset[1]
	var active := fighter.arms.effort[1] > 0.3
	var goal := 1.0                                      # At rest: point up, a little forward.
	var speed := 9.0
	if active:
		if off.x < 0.12:
			_wound = off if off.x < _wound.x or absf(off.y) > absf(_wound.y) else _wound
		# With a point in his hand almost every gesture is a thrust: thumbs are never straight.
		# Only an arm really raised, or really dropped, swings. What has no point always swings.
		var straight := pointed() and absf(_wound.y) < 0.27
		var u := smoothstep(-0.16, 0.44, off.x)
		speed = 30.0
		if not straight:
			goal = lerpf(2.3, -0.40, u) if _wound.y > -0.20 else lerpf(-1.5, 1.2, u)
		elif foe:
			var at := foe.rig.pos[Seg.HEAD if off.y > 0.13 else (Seg.ABDOMEN if off.y < -0.08 else Seg.CHEST)] - hand
			goal = clampf(atan2(at.y, maxf(at.dot(f.x), 0.35)), -0.7, 0.6)
			speed = 18.0
		_thrust(straight and off.x > -0.12)
	else:
		_wound = Vector2(9.0, 0.0)
		_thrust(false)
		if fighter.intent.guard:
			goal = 1.45
	_angle = move_toward(_angle, goal, speed * dt)
	var aside := 0.0
	if foe:
		aside = clampf((foe.rig.pos[Seg.CHEST] - hand).dot(f.z) / float(weapon.reach), -0.45, 0.45) * clampf(cos(_angle), 0.0, 1.0)
	_aim = (f * Vector3(cos(_angle), sin(_angle), aside)).normalized()
	_bounce = maxf(_bounce - dt, 0.0)
	if not pointed() and foe and (_bounce > 0.0 or _sword_shape.disabled):
		# It stops on him, it does not go through him.
		for i in 10:
			if crosses(foe) < 0:
				break
			_angle += 0.13
			_aim = (f * Vector3(cos(_angle), sin(_angle), aside)).normalized()
	_turning = (_aim - before) / dt if dt < 0.5 else Vector3.ZERO
	var turned := Transform3D(_blade_basis(f), hand)
	_rest = Transform3D(fighter.rig.rot[Seg.HAND_R], hand).affine_inverse() * turned
	_sword_shape.transform = _rest * Transform3D(Basis.IDENTITY, Vector3(0, -(HILT + float(weapon.reach)) * 0.5, 0))


## The handle is up, the edge looks where the swing goes.
func _blade_basis(f: Basis) -> Basis:
	var y := -_aim
	var z := (-f.z - y * y.dot(-f.z)).normalized()
	return Basis(y.cross(z), y, z)


## Speed the wrist adds to a point of the blade.
func sweep(point: Vector3) -> Vector3:
	return _turning * clampf((point - fighter.rig.pos[Seg.HAND_R]).dot(_aim), 0.0, float(weapon.reach))


## A bare arm does not stop a point: it slides past and finds what is behind.
func _thrust(on: bool) -> void:
	if on == thrusting or fighter.opponent == null:
		return
	thrusting = on
	if on:
		_found = false
	var foe := fighter.opponent
	for seg in range(Seg.UPPER_ARM_L, Seg.HAND_R + 1):
		if seg == Seg.HAND_R and foe.bladed():
			continue
		if on:
			fighter.rig.bodies[Seg.HAND_R].add_collision_exception_with(foe.rig.bodies[seg])
		else:
			fighter.rig.bodies[Seg.HAND_R].remove_collision_exception_with(foe.rig.bodies[seg])


## 0 at the hilt, 1 at the tip.
func along_blade(point: Vector3) -> float:
	return clampf(((point - fighter.rig.pos[Seg.HAND_R]).dot(blade_axis()) - HILT) / (weapon.reach - HILT), 0.0, 1.0)


func has_sword() -> bool:
	return bladed() and not fighter.rig.severed[1]


func has_shield() -> bool:
	return _shield != null and not fighter.rig.severed[0]


## The shield stays upright whatever the forearm does: a strap and a grip hold it.
func _physics_process(dt: float) -> void:
	if inside:
		inside_time += dt
		if not is_instance_valid(inside):
			inside = null
		elif inside_time > 0.14 and crosses(inside) < 0:
			var foe := inside
			inside = null
			_slip[1] = 0.12
			pulled_out.emit(foe, inside_seg)
	for side in 2:
		var shape := _shield_shape if side == 0 else _sword_shape
		if shape == null or fighter.rig.severed[side]:
			continue
		# Wedged between two bodies it would pull the wrist apart: let it slide out instead.
		var hand := Seg.HAND_L + side * 3
		if fighter.rig.joint_position(hand).distance_to(fighter.rig.joint_position_from_parent(hand)) > 0.035:
			_slip[side] = 0.10
		if side == 1 and (inside or thrusting and pointed() or _slip[1] > 0.0 and fighter.opponent and bladed() and crosses(fighter.opponent) >= 0):
			_slip[1] = maxf(_slip[1], 0.06)
		_slip[side] -= dt
		if shape.disabled != (_slip[side] > 0.0):
			shape.disabled = _slip[side] > 0.0
	if has_sword() and fighter.state < Fighter.State.FALLING:
		_steer(dt)
	elif bladed():
		_turning = Vector3.ZERO
		_aim = -(fighter.rig.rot[Seg.HAND_R] * _rest.basis).y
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
		"acciaio": m = _shiny(Color("dfe5ec"), 0.45, 0.10)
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
	if kit.size() > 1:
		MeshKit.add(_piece(Seg.PELVIS), MeshKit.loft([[0.02, 0.135, 0.185], [0.11 if rich else 0.055, 0.130, 0.176]], 2.6, 20), bronze if rich else leather, Vector3.ZERO)
	if rich and kit.size() > 1:
		for i in 5:
			_box(_piece(Seg.PELVIS), Vector3(0.012, 0.17, 0.045), Vector3(0.135 - absf(i - 2) * 0.012, -0.075, (i - 2) * 0.055), leather)
	_draw_shield(kit.get("scudo", ""), paint)
	_process(0.0)


func _draw_weapon() -> void:
	_blade = Node3D.new()
	_piece(Seg.HAND_R).add_child(_blade)
	_paint_weapon(_blade)


func _paint_weapon(blade: Node3D) -> void:
	var leather := _metal("cuoio")
	var bronze := _metal("bronzo")
	var reach: float = weapon.reach
	var look: String = weapon.look
	var steel := _metal({"legno": "legno", "ruggine": "ruggine"}.get(look, "acciaio"))
	if look == "sasso":
		var stone := MeshKit.matte(Color("8b8378"))
		for lump: Array in [[Vector3(0.018, -0.030, 0.0), Vector3(0.058, 0.050, 0.052), 12.0], [Vector3(0.030, -0.052, 0.014), Vector3(0.040, 0.036, 0.036), -30.0], [Vector3(0.006, -0.046, -0.020), Vector3(0.044, 0.034, 0.030), 48.0]]:
			MeshKit.add(blade, MeshKit.blob(lump[1].x, lump[1].y, lump[1].z, 7, 5), stone, lump[0], Vector3(lump[2], lump[2] * 1.7, lump[2] * 0.6))
		return
	if look == "mazza":
		MeshKit.add(blade, MeshKit.cylinder(0.018, 0.022, 0.30, 9), _metal("legno"), Vector3(0, -0.10, 0))
		MeshKit.add(blade, MeshKit.cylinder(0.024, 0.052, reach - 0.24, 10), _metal("legno"), Vector3(0, -0.24 - (reach - 0.24) * 0.5, 0))
		MeshKit.add(blade, MeshKit.blob(0.052, 0.026, 0.052, 10, 6), _metal("legno"), Vector3(0, -reach, 0))
		for i in 15:
			var a := i * 2.4
			var out := Vector3(cos(a), 0, sin(a))
			var nail := MeshKit.add(blade, MeshKit.cylinder(0.0055, 0.001, 0.036, 5), _metal("ferro"), out * 0.056 + Vector3(0, -reach + 0.03 + i * 0.0135, 0))
			nail.basis = Basis(Quaternion(Vector3.DOWN, -out))
		return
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
		_box(blade, Vector3(wide * 0.30, long, 0.014), Vector3(0, -from - long * 0.5, 0), _metal("ferro"))
		var tip := MeshKit.add(blade, MeshKit.cylinder(wide * 0.5, 0.001, 0.09, 4), steel, Vector3(0, -reach + 0.045, 0))
		tip.scale = Vector3(1.0, 1, 0.28)
	_box(blade, Vector3(0.115, 0.030, 0.050), Vector3(0, -0.078, 0), _metal("legno") if look == "legno" else bronze)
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
	if bladed() and _blade and is_instance_valid(_blade) and is_ancestor_of(_blade):
		var hand := fighter.rig.bodies[Seg.HAND_R].get_global_transform_interpolated()
		_blade.global_transform = spin * hand * _rest
	if _shield:
		var hand := fighter.rig.bodies[Seg.HAND_L].get_global_transform_interpolated()
		if has_shield():
			_shield.global_transform = spin * _shield_at(hand.origin)
		elif _shield_shape:
			_shield.global_transform = hand * _shield_shape.transform
