class_name BloodSystem
extends Node3D
## Blood that behaves: drops fly with the momentum of the punch, fall, burst on the
## floor and stay there; wounds open with damage, drip, run down skin and soak clothes.

const Seg := BodyProfile.Seg
const MAX_DROPS := 760
const MAX_STAINS := 420
const FLOOR_Y := 0.006

## 0 off, 1 reduced, 2 full.
var level := 2
## The arena: skin splits at the first good blow and nobody wipes the sand.
var savage := false

var _drops_pos := PackedVector3Array()
var _drops_vel := PackedVector3Array()
var _drops_size := PackedFloat32Array()
var _drops_owner := PackedInt32Array()
var _drops_mesh: MultiMesh
var _floor: MultiMesh
var _ground: ShaderMaterial
var _stain_next := 0
var _stain_count := 0
var _stain_age := PackedFloat32Array()
var _stain_shape := PackedFloat32Array()
var _stain_grow: Array[Dictionary] = []
var _fighters: Array[Fighter] = []
var _wounds: Array = [[], []]          ## { seg, at (bind space), flow, next }
var _stumps: Array[Dictionary] = []    ## { who, side, t }: arteries still pumping.
var _runs: Array[Dictionary] = []      ## Trickles moving down the atlas.
var _splats: Array[Image] = []
var _dry_clock := 0.0
var _dry_turn := 0
var _most_drops := MAX_DROPS
var _rng := RandomNumberGenerator.new()
static var _shapes: ImageTexture


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rng.randomize()
	if Platform.is_mobile:
		_most_drops = 340
	var drop := SphereMesh.new()
	drop.radius = 1.0
	drop.height = 2.0
	drop.radial_segments = 6
	drop.rings = 4
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.46, 0.016, 0.014)
	wet.roughness = 0.12
	drop.material = wet
	_drops_mesh = _multi(drop, MAX_DROPS, false)
	if _shapes == null:
		_shapes = _make_shapes()
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	var m := ShaderMaterial.new()
	m.shader = load("res://src/gore/blood.gdshader")
	m.set_shader_parameter(&"shapes", _shapes)
	m.render_priority = -1
	quad.material = m
	_ground = m
	_floor = _multi(quad, MAX_STAINS, true)
	_stain_age.resize(MAX_STAINS)
	_stain_shape.resize(MAX_STAINS)
	# Browsers build a material the first time it is drawn, which would freeze the
	# fight at the first drop: keep one invisible speck of each on screen from the start.
	for source: MultiMesh in [_drops_mesh, _floor]:
		var speck := _multi(source.mesh, 1, source.use_custom_data)
		speck.visible_instance_count = 1
		speck.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * 0.0004), Vector3(0, 0.004, 0)))
	for size: int in [9, 17, 29, 45, 67]:
		_splats.append(_make_splat(size))


func _multi(mesh: Mesh, count: int, custom: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = count
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.custom_aabb = AABB(Vector3(-12, -1, -8), Vector3(24, 6, 16))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return mm


func bind(fighters: Array[Fighter]) -> void:
	_fighters = fighters
	_wounds = [[], []]
	_runs.clear()


## Wipes everything: a new fight starts on a clean floor.
func clear() -> void:
	_drops_pos.clear()
	_drops_vel.clear()
	_drops_size.clear()
	_drops_owner.clear()
	_drops_mesh.visible_instance_count = 0
	_floor.visible_instance_count = 0
	_stain_next = 0
	_stain_count = 0
	_stain_grow.clear()
	_wounds = [[], []]
	_runs.clear()
	_stumps.clear()
	for f in _fighters:
		if is_instance_valid(f) and f.visual:
			f.visual.clean()


## The next man comes in. The sand stays as it is, and so does the blood on the winner.
func next_man() -> void:
	_wounds[1] = []
	_stumps.clear()
	_runs.clear()


# --- Events ---------------------------------------------------------------------------

## power 0..1. cut 0..2 = how easily the striking hand opens the skin.
func on_hit(hit: HitEvent, power: float, victim: int, damage_taken: float, cut: float) -> void:
	if level == 0:
		return
	var head := hit.target in [Seg.HEAD, Seg.NECK]
	var v := hit.defender.visual
	if v == null:
		return
	var uv := BodyMesh.atlas_uv(hit.defender.rig, hit.target, hit.point)
	if not hit.blocked:
		_bruise(v, uv, 9.0 + 16.0 * power, 0.16 + 0.34 * power)
	var open := damage_taken / 100.0
	if not head:
		if savage and not hit.blocked and (power > 0.45 or open > 0.4):
			# Split knuckles leave their mark, and hard ribs shots bring it up to the mouth.
			for i in 2 + int(power * 5.0):
				_blood(v, uv + _scatter(0.016), 0 if i % 3 else 1, _rng.randf_range(0.6, 1.0))
			if hit.target in [Seg.CHEST, Seg.ABDOMEN] and power > 0.6 and open > 0.3:
				_cough(hit.defender, victim, 10 + int(power * 16.0))
		return
	var amount := (power * 0.55 + open * 1.25) * cut * (1.55 if savage else 1.0)
	if amount < (0.16 if savage else 0.30):
		return
	# Thrown the way the fist travelled, fanning out.
	var push: Vector3 = hit.normal * lerpf(1.2, 4.2, power) + hit.defender.rig.vel[Seg.HEAD] * 0.5
	spray(hit.point, push, int(lerpf(4.0, 30.0, clampf(amount - 0.3, 0.0, 1.0)) * (1.0 if level == 2 else 0.4) * (2.4 if savage else 1.0)), victim)
	if savage and power > 0.55:
		_cough(hit.defender, victim, int(14.0 + 34.0 * power))
	_splash(v, uv, amount)
	# What was on the face ends up on the glove, and a little on the attacker.
	var glove := BodyMesh.atlas_uv(hit.attacker.rig, hit.striker, hit.attacker.rig.pos[hit.striker])
	for i in 2 + int(amount * 2.0):
		_blood(hit.attacker.visual, glove + Vector2(_rng.randfn(0, 0.016), _rng.randfn(-0.022, 0.020)), _rng.randi() % 3, _rng.randf_range(0.5, 1.0))
	var stage := (1 if open > 0.24 else 0) + (1 if open > 0.48 else 0) + (1 if open > 0.70 else 0)
	if savage:
		stage = clampi(int(open * 7.0) + int(power > 0.5), 0, 6)
	while (_wounds[victim] as Array).size() < stage:
		_open_wound(victim)


## Out of the mouth, forward, in a burst.
func _cough(f: Fighter, who: int, count: int) -> void:
	var way := f.rig.rot[Seg.HEAD].x
	var mouth := f.rig.pos[Seg.HEAD] + f.rig.rot[Seg.HEAD] * (Vector3(0.092, 1.650, 0.0) * f.profile.scale - f.rig.segments[Seg.HEAD].center)
	spray(mouth, way * _rng.randf_range(0.8, 1.6) + f.rig.vel[Seg.HEAD] * 0.7 + Vector3.UP * 0.3, count if level == 2 else count / 3, who)
	for i in 3:
		_stream(f.visual, BodyMesh.bind_to_uv(Seg.HEAD, Vector3(0.09, 1.648, _rng.randf_range(-0.012, 0.012))), _rng.randf_range(0.03, 0.06), 0)
		_stream(f.visual, _torso_uv(0.5 + _rng.randfn(0, 0.05), 0.93), _rng.randf_range(0.05, 0.18), 0)


## The point goes in here and comes out on the other side.
func impale(hit: HitEvent, victim: int, quality: float) -> void:
	var f := hit.defender
	if level == 0 or f.visual == null:
		return
	var axis := hit.cut.normalized()
	var share := 1.0 if level == 2 else 0.35
	var back := f.rig.pos[hit.target] + axis * (0.16 if hit.target < Seg.NECK else 0.09) * f.profile.scale
	spray(back, axis * 3.2 + Vector3.UP * 0.5, int(60.0 * share), victim)
	spray(hit.point, -axis * 1.6 + Vector3.UP * 0.8, int(45.0 * share), victim)
	for at: Vector3 in [hit.point, back]:
		var uv := BodyMesh.atlas_uv(f.rig, hit.target, at)
		for i in 5:
			_blood(f.visual, uv + _scatter(0.008), 2, 1.0)
		for i in int(12.0 * share):
			_stream(f.visual, uv + _scatter(0.012), _rng.randf_range(0.06, 0.12 + 0.18 * quality), 0 if i % 4 else 1)
	_cough(f, victim, int(40.0 * share))


## Around a blade that is still in there.
func well(who: int, seg: int, hand: Vector3, dt: float) -> void:
	if level == 0 or _rng.randf() > dt * (26.0 if level == 2 else 9.0):
		return
	var f := _fighters[who]
	var at := f.rig.pos[seg].move_toward(hand, 0.13 * f.profile.scale)
	spray(at, (hand - at).normalized() * 0.7 + Vector3.DOWN * 0.2, 5, -1)
	_stream(f.visual, BodyMesh.atlas_uv(f.rig, seg, at) + _scatter(0.006), _rng.randf_range(0.05, 0.22), 0)


## The edge opened the skin: a gash that runs, and what the blade carries away.
func gash(hit: HitEvent, victim: int, quality: float) -> void:
	var v := hit.defender.visual
	if level == 0 or v == null:
		return
	var uv := BodyMesh.atlas_uv(hit.defender.rig, hit.target, hit.point)
	var lean := Vector2.from_angle(_rng.randf_range(-0.7, 0.7))
	var size := clampi(int(quality * 2.4), 0, 2)
	var half := 2 + int(quality * 6.0)
	for i in range(-half, half + 1):
		_blood(v, uv + lean * i * 0.0036, size if absi(i) < half - 1 else 0, 1.0)
	for i in 1 + int(quality * (6.0 if level == 2 else 2.0)):
		_stream(v, uv + lean * _rng.randf_range(-half, half) * 0.0036, _rng.randf_range(0.02, 0.05 + 0.13 * quality), 0)
	var share := 1.0 if level == 2 else 0.35
	if hit.target in [Seg.PELVIS, Seg.ABDOMEN, Seg.CHEST, Seg.NECK]:
		# It runs round the ribs and down to the belt, where everybody can see it.
		for i in int(quality * 9.0 * share):
			_stream(v, uv + Vector2(_rng.randfn(0, 0.055), _rng.randfn(0, 0.03)), _rng.randf_range(0.03, 0.05 + 0.15 * quality), 0)
	for i in int(quality * 14.0 * share):
		_blood(v, uv + Vector2(_rng.randfn(0, 0.07), _rng.randfn(0, 0.07)), 0 if i % 4 else 1, _rng.randf_range(0.7, 1.0))
	spray(hit.point, hit.cut.limit_length(6.0) * 0.45 + Vector3.UP * 0.6, int(lerpf(6.0, 70.0, clampf(quality, 0.0, 1.0)) * share), victim)
	if hit.attacker.visual and quality > 0.4:
		for i in int(quality * 9.0 * share):
			_blood(hit.attacker.visual, _torso_uv(0.5 + _rng.randfn(0, 0.12), _rng.randf_range(0.3, 0.95)), 0, 0.8)


## Sand drinks blood, concrete and canvas do not.
func set_sand(on: bool) -> void:
	_ground.set_shader_parameter(&"soak", 1.0 if on else 0.0)


## An open wound keeps dripping where he stands.
func drip(who: int, seg: int, amount: float) -> void:
	if level > 0:
		spray(_fighters[who].rig.pos[seg], Vector3(0, 0.25, 0.35), 1 + int(amount), who)


## Nose, then a brow, then the mouth.
func _open_wound(victim: int) -> void:
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	var spots: Array[Vector3] = [Vector3(0.092, 1.684, 0.006 * side), Vector3(0.080, 1.750, 0.034 * side), Vector3(0.090, 1.650, 0.012 * side),
		Vector3(0.070, 1.700, -0.045 * side), Vector3(0.082, 1.772, -0.022 * side), Vector3(0.010, 1.700, 0.074 * side)]
	var i := (_wounds[victim] as Array).size()
	_wounds[victim].append({at = spots[i], flow = [1.0, 0.8, 0.9, 0.8, 1.1, 0.6][i] * (1.8 if savage else 1.0), next = 0.0, run = 0.0})
	_blood(_fighters[victim].visual, BodyMesh.bind_to_uv(Seg.HEAD, spots[i]), 1, 1.0)


## An arm is gone. cut: direction the blade was travelling.
func sever(who: int, side: int, cut: Vector3) -> void:
	var f := _fighters[who]
	_stumps.append({who = who, side = side, t = 0.0, pool = 0.0, drip = 0.0})
	var at := _stump_at(f, side)
	spray(at, cut.normalized() * 3.4 + Vector3.UP * 1.4, 95, who)
	spray(at, cut.normalized() * 1.6 + Vector3.UP * 2.6, 60, who)
	spray(at, Vector3(-cut.x, 1.0, 0.6) * 1.5, 40, who)
	# Around the cut the skin disappears under it; chest, belly and thigh get the first wave.
	var region := BodyMesh.ARM[side]
	for i in 46:
		var angle := _rng.randf_range(-PI, PI)
		_blood(f.visual, BodyMesh._uv(region, BodyMesh.ARM_Y, angle, 1.195 + _rng.randfn(0.0, 0.022)), _rng.randi_range(1, 2), 1.0)
		if i % 3 == 0:
			_stream(f.visual, BodyMesh._uv(region, BodyMesh.ARM_Y, angle, 1.17), _rng.randf_range(0.03, 0.15), 0)
			_stream(f.visual, BodyMesh._uv(region, BodyMesh.ARM_Y, angle, 1.22 + _rng.randf_range(0.02, 0.10)), 0.06, 0)
	var flank := 0.68 if side == 1 else 0.32
	for i in 5:
		_blood(f.visual, _torso_uv(flank + _rng.randfn(0, 0.05), _rng.randf_range(0.35, 0.85)), _rng.randi_range(2, 3), 1.0)
	for i in 13:
		_stream(f.visual, _torso_uv(flank + _rng.randfn(0, 0.07), _rng.randf_range(0.45, 0.88)), _rng.randf_range(0.08, 0.26), 0)
	for i in 26:
		_blood(f.visual, _torso_uv(0.5 + _rng.randfn(0, 0.13), _rng.randf_range(0.2, 0.92)), 0, _rng.randf_range(0.6, 1.0))
	for i in 9:
		_blood(f.visual, BodyMesh.HEAD.position + BodyMesh.HEAD.size * Vector2(0.58 + _rng.randfn(0, 0.07), _rng.randf_range(0.15, 0.6)), 0, 0.95)
	# And the man who did it.
	var foe := _fighters[1 - who]
	if foe.visual:
		for i in 34:
			_blood(foe.visual, _torso_uv(0.5 + _rng.randfn(0, 0.12), _rng.randf_range(0.25, 0.95)), 0 if _rng.randf() < 0.8 else 1, _rng.randf_range(0.6, 1.0))
		for i in 12:
			_blood(foe.visual, BodyMesh._uv(BodyMesh.ARM[1], BodyMesh.ARM_Y, _rng.randf_range(-PI, PI), _rng.randf_range(0.92, 1.2)), _rng.randi_range(0, 1), 1.0)


static func _torso_uv(u: float, v: float) -> Vector2:
	return BodyMesh.TORSO.position + BodyMesh.TORSO.size * Vector2(u, v)


## A trickle already run: thick where it starts, a bead at the end. length in atlas units.
func _stream(v: BodyVisual, from: Vector2, length: float, size: int) -> void:
	var steps := maxi(int(length * BodyVisual.MAP / 2.6), 2)
	var bend := _rng.randf() * TAU
	for i in steps:
		var u := float(i) / steps
		var at := from + Vector2(sin(bend + u * 5.0) * 0.0035, -length * u)
		_blood(v, at, size, lerpf(1.0, 0.62, u))
	_blood(v, from + Vector2(sin(bend + 5.0) * 0.0035, -length), size, 1.0)


func _stump_at(f: Fighter, side: int) -> Vector3:
	var seg := Seg.UPPER_ARM_L + side * 3
	return f.rig.pos[seg] + f.rig.rot[seg] * (Vector3(0, 1.195, (-1.0 if side == 0 else 1.0) * 0.19) * f.profile.scale - f.rig.segments[seg].center)


## The heart keeps pushing: a jet at every beat, weaker and weaker, and a pool below.
func _pump(dt: float) -> void:
	for s in _stumps:
		var f := _fighters[s.who]
		if not is_instance_valid(f):
			continue
		s.t += dt
		var flow := exp(-float(s.t) / 11.0)
		var beat := pow(maxf(sin(float(s.t) * TAU * 1.9), 0.0), 2.0)
		var seg := Seg.UPPER_ARM_L + int(s.side) * 3
		var at := _stump_at(f, s.side)
		var way: Vector3 = -f.rig.rot[seg].y
		s.drip += dt * flow * (110.0 + 1500.0 * beat)
		while s.drip >= 1.0:
			s.drip -= 1.0
			if _drops_pos.size() >= _most_drops:
				break
			var wild := Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn())
			_drops_pos.append(at + wild * 0.007)
			_drops_vel.append(f.rig.vel[seg] * 0.7 + way * (0.5 + 3.3 * beat * flow) * _rng.randf_range(0.75, 1.15) + Vector3.UP * 0.7 * beat + wild * (0.10 + 0.20 * beat))
			_drops_size.append(0.0022 + 0.0085 * pow(_rng.randf(), 2.4))
			_drops_owner.append(s.who)
		# Down the side, and onto the ground.
		if _rng.randf() < dt * 9.0 * flow:
			_stream(f.visual, _torso_uv((0.72 if s.side == 1 else 0.28) + _rng.randfn(0, 0.05), _rng.randf_range(0.15, 0.6)), _rng.randf_range(0.03, 0.10), 0)
			_blood(f.visual, BodyMesh._uv(BodyMesh.LEG[s.side], BodyMesh.LEG_Y, _rng.randf_range(0.2, 2.4), _rng.randf_range(0.2, 0.95)), 0, 0.9)
		s.pool -= dt
		if s.pool <= 0.0:
			s.pool = _rng.randf_range(0.25, 0.6)
			_add_stain(Vector3(at.x + _rng.randfn(0, 0.10), 0, at.z + _rng.randfn(0, 0.08)), 0.08, 0.08, _rng.randf() * TAU, 0, _rng.randf_range(0.20, 0.46) * (0.5 + 0.5 * flow))
			# The lost limb empties where it lies.
			var limb := Seg.FOREARM_L + int(s.side) * 3
			if f.rig.pos[limb].y < 0.16 and s.t < 5.0:
				var end := f.rig.joint_position(limb)
				_add_stain(Vector3(end.x, 0, end.z), 0.05, 0.05, _rng.randf() * TAU, 1, _rng.randf_range(0.10, 0.24))


func spray(at: Vector3, push: Vector3, count: int, owner_id := -1) -> void:
	for i in count:
		if _drops_pos.size() >= _most_drops:
			return
		var wild := Vector3(_rng.randfn(), _rng.randfn(0.35, 0.8), _rng.randfn())
		_drops_pos.append(at + wild * 0.012)
		_drops_vel.append(push * _rng.randf_range(0.25, 1.25) + wild * push.length() * 0.30)
		_drops_size.append((pow(_rng.randf(), 2.2) * 0.0060 + 0.0018) * (1.3 if savage else 1.0))
		_drops_owner.append(owner_id)


# --- Simulation -------------------------------------------------------------------------

## Drops are only looked at: once for every picture is enough.
func _process(dt: float) -> void:
	if level > 0 and _drops_pos.size() + _drops_mesh.visible_instance_count > 0:
		_move_drops(minf(dt, 0.034))


func _physics_process(dt: float) -> void:
	if level == 0:
		return
	_bleed(dt)
	_trickle(dt)
	_pump(dt)
	_grow_pools(dt)
	_dry_clock += dt
	if _dry_clock > 0.5:
		_dry(_dry_clock)
		_dry_clock = 0.0


func _move_drops(dt: float) -> void:
	var i := 0
	while i < _drops_pos.size():
		var v := _drops_vel[i]
		v.y -= Tuning.gravity * dt
		v *= 1.0 - 0.9 * dt
		var p := _drops_pos[i] + v * dt
		_drops_vel[i] = v
		_drops_pos[i] = p
		var gone := false
		if p.y <= 0.0:
			_splat(p, v, _drops_size[i])
			gone = true
		elif absf(p.x) > Arena.limit and p.y < (Arena.stains.x if p.x < 0.0 else Arena.stains.y):
			_wall_stain(signf(p.x), p.y, p.z, _drops_size[i] * _rng.randf_range(7.0, 13.0))
			gone = true
		elif absf(p.x) > 9.0 or absf(p.z) > 6.0:
			gone = true
		else:
			gone = _hits_other_body(i, p, v)
		if gone:
			var last := _drops_pos.size() - 1
			_drops_pos[i] = _drops_pos[last]
			_drops_vel[i] = _drops_vel[last]
			_drops_size[i] = _drops_size[last]
			_drops_owner[i] = _drops_owner[last]
			_drops_pos.resize(last)
			_drops_vel.resize(last)
			_drops_size.resize(last)
			_drops_owner.resize(last)
		else:
			i += 1
	_drops_mesh.visible_instance_count = _drops_pos.size()
	for k in _drops_pos.size():
		var dir := _drops_vel[k]
		var speed := dir.length()
		var y := dir / speed if speed > 0.01 else Vector3.DOWN
		var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
		var r := _drops_size[k]
		var long := r * (1.0 + speed * 1.15)
		_drops_mesh.set_instance_transform(k, Transform3D(Basis(x * r, y * long, x.cross(y) * r), _drops_pos[k]))


## Drops that reach the other fighter stain skin and clothes.
func _hits_other_body(i: int, p: Vector3, v: Vector3) -> bool:
	var from := _drops_owner[i]
	if from < 0 or _fighters.size() < 2:
		return false
	var other := _fighters[1 - from]
	if not is_instance_valid(other) or other.visual == null:
		return false
	for seg: int in [Seg.CHEST, Seg.ABDOMEN, Seg.PELVIS, Seg.HEAD, Seg.THIGH_L, Seg.THIGH_R]:
		if p.distance_squared_to(other.rig.pos[seg]) < (0.030 if seg != Seg.HEAD else 0.014):
			_blood(other.visual, BodyMesh.atlas_uv(other.rig, seg, p), 0 if _drops_size[i] < 0.006 else 1, 0.9)
			return true
	return false


func _bleed(dt: float) -> void:
	for who in mini(_fighters.size(), 2):
		var f := _fighters[who]
		if not is_instance_valid(f) or f.visual == null:
			continue
		for w: Dictionary in _wounds[who]:
			w.next -= dt
			w.run -= dt
			var s := f.profile.scale
			var world: Vector3 = f.rig.pos[Seg.HEAD] + f.rig.rot[Seg.HEAD] * ((w.at as Vector3) * s - f.rig.segments[Seg.HEAD].center)
			if w.next <= 0.0:
				w.next = _rng.randf_range(0.18, 0.75) / w.flow
				if _drops_pos.size() < _most_drops:
					_drops_pos.append(world + Vector3(0, -0.012, 0))
					_drops_vel.append(f.rig.vel[Seg.HEAD] * 0.8 + Vector3(_rng.randfn(0, 0.06), -0.1, _rng.randfn(0, 0.06)))
					_drops_size.append(_rng.randf_range(0.0030, 0.0048))
					_drops_owner.append(-1)
			if w.run <= 0.0 and f.state < Fighter.State.FALLING:
				w.run = _rng.randf_range(1.2, 3.5) / w.flow
				_runs.append({who = who, uv = BodyMesh.bind_to_uv(Seg.HEAD, w.at), seg = 0, speed = _rng.randf_range(0.05, 0.13),
					life = _rng.randf_range(1.0, 2.6), strength = _rng.randf_range(0.7, 1.0), wander = _rng.randf() * TAU})
		if savage and _wounds[who].size() > 2 and f.state < Fighter.State.FALLING and _rng.randf() < dt * 0.35 * _wounds[who].size():
			# He is leaking where he stands.
			var by := f.rig.com
			_add_stain(Vector3(by.x + _rng.randfn(0, 0.16), 0, by.z + _rng.randfn(0.06, 0.12)), 0.03, 0.03, _rng.randf() * TAU, _rng.randi() % 2, _rng.randf_range(0.07, 0.16))
		if savage and f.state == Fighter.State.DOWN and f.knocked_out and _rng.randf() < dt * 2.0:
			var chest := f.rig.pos[Seg.CHEST]
			_add_stain(Vector3(chest.x + _rng.randfn(0, 0.12), 0, chest.z + _rng.randfn(0, 0.10)), 0.08, 0.08, _rng.randf() * TAU, 0, _rng.randf_range(0.30, 0.62))
		# A fighter on the floor leaves a pool under the head.
		if f.state == Fighter.State.DOWN and _wounds[who].size() > 0 and f.rig.pos[Seg.HEAD].y < 0.35:
			if _rng.randf() < dt * 1.4:
				var h := f.rig.pos[Seg.HEAD]
				_add_stain(Vector3(h.x + _rng.randfn(0, 0.05), 0, h.z + _rng.randfn(0, 0.05)), 0.07, 0.07, _rng.randf() * TAU, 0, _rng.randf_range(0.16, 0.34))


## Trickles crawl down the face, cross the neck and continue on the chest or the shirt.
func _trickle(dt: float) -> void:
	for k in range(_runs.size() - 1, -1, -1):
		var r: Dictionary = _runs[k]
		var f := _fighters[r.who]
		r.life -= dt
		if r.life <= 0.0 or not is_instance_valid(f) or f.visual == null:
			_runs.remove_at(k)
			continue
		r.wander += dt * 3.0
		var uv: Vector2 = r.uv
		uv.y -= r.speed * dt * (1.7 if r.seg == 0 else 0.55)
		uv.x += sin(r.wander) * 0.004 * dt
		if r.seg == 0 and uv.y < BodyMesh.HEAD.position.y + 0.012:
			# From the chin to the front of the neck.
			var u := (uv.x - BodyMesh.HEAD.position.x) / BodyMesh.HEAD.size.x
			uv = BodyMesh.TORSO.position + BodyMesh.TORSO.size * Vector2(lerpf(0.5, u, 0.5), 0.93)
			r.seg = 1
			r.life += 1.4
		elif r.seg == 1 and uv.y < BodyMesh.TORSO.position.y + 0.02:
			_runs.remove_at(k)
			continue
		r.uv = uv
		_blood(f.visual, uv, 0, r.strength)


# --- Floor ---------------------------------------------------------------------------------

func _splat(p: Vector3, v: Vector3, size: float) -> void:
	var speed := v.length()
	var flat := Vector2(v.x, v.z)
	var slant := clampf(flat.length() / maxf(absf(v.y), 0.4), 0.0, 3.2)
	var r := size * _rng.randf_range(6.0, 11.0) * (0.8 + 0.12 * speed)
	_add_stain(Vector3(p.x, 0, p.z), r * (1.0 + slant * 0.9), r, atan2(-flat.y, flat.x) if flat.length() > 0.1 else _rng.randf() * TAU,
		2 + _rng.randi() % 2 if slant > 0.8 else _rng.randi() % 2)


func _add_stain(p: Vector3, length: float, width: float, yaw: float, shape: int, grow_to := 0.0) -> void:
	var i := _stain_next
	_stain_next = (_stain_next + 1) % MAX_STAINS
	_stain_count = mini(_stain_count + 1, MAX_STAINS)
	_floor.visible_instance_count = _stain_count
	_stain_age[i] = 0.0
	_stain_shape[i] = shape
	var b := Basis(Vector3.UP, yaw).scaled_local(Vector3(length, 1.0, width))
	_floor.set_instance_transform(i, Transform3D(b, Vector3(p.x, FLOOR_Y + i * 0.000012, p.z)))
	_floor.set_instance_custom_data(i, Color(shape, 0.0, 0.96, 0.0))
	if grow_to > 0.0:
		_stain_grow.append({i = i, p = p, yaw = yaw, size = length, to = grow_to})


## The same stains, standing up.
func _wall_stain(side: float, y: float, z: float, size: float, long := 1.0) -> void:
	_add_stain(Vector3.ZERO, size, size, 0.0, _rng.randi() % 2)
	var i := posmod(_stain_next - 1, MAX_STAINS)
	var flat := Basis(Vector3(0, 0, 1), Vector3(-side, 0, 0), Vector3(0, 1, 0)).rotated(Vector3.RIGHT, _rng.randf_range(-0.5, 0.5) if long == 1.0 else 0.0)
	if flat.determinant() < 0.0:
		flat.x = -flat.x
	_floor.set_instance_transform(i, Transform3D(Basis(flat.x * size, flat.y, flat.z * size * long), Vector3(side * (Arena.limit - 0.006 - i * 0.00001), y, z)))


## A bleeding man thrown against a wall leaves his mark on it.
func on_wall(who: int, side: float, power: float) -> void:
	if level == 0 or (_wounds[who] as Array).is_empty() and _stumps.is_empty():
		return
	var h := _fighters[who].rig.pos[Seg.HEAD]
	for i in int((3.0 + 8.0 * power) * (1.0 if level == 2 else 0.4)):
		var y := h.y + _rng.randfn(-0.05, 0.13)
		if y > (Arena.stains.x if side < 0.0 else Arena.stains.y) - 0.05:
			continue
		_wall_stain(side, y, h.z + _rng.randfn(0, 0.16), _rng.randf_range(0.03, 0.16), _rng.randf_range(1.0, 2.2))


func _grow_pools(dt: float) -> void:
	for k in range(_stain_grow.size() - 1, -1, -1):
		var g: Dictionary = _stain_grow[k]
		g.size = lerpf(g.size, g.to, 1.0 - exp(-dt * 0.55))
		_floor.set_instance_transform(g.i, Transform3D(Basis(Vector3.UP, g.yaw).scaled_local(Vector3(g.size, 1, g.size)), Vector3(g.p.x, FLOOR_Y + g.i * 0.000012, g.p.z)))
		if g.to - g.size < 0.008:
			_stain_grow.remove_at(k)


func _dry(dt: float) -> void:
	# A quarter of them each time, four times as much.
	_dry_turn = (_dry_turn + 1) % 4
	for i in range(_dry_turn, _stain_count, 4):
		if _stain_age[i] < 0.75:
			_stain_age[i] += dt * 4.0 / 75.0
			_floor.set_instance_custom_data(i, Color(_stain_shape[i], _stain_age[i], 0.96, 0.0))


# --- Painting on bodies -----------------------------------------------------------------------

func _scatter(amount: float) -> Vector2:
	return Vector2(_rng.randfn(0, amount), _rng.randfn(0, amount))


func _splash(v: BodyVisual, uv: Vector2, amount: float) -> void:
	_blood(v, uv, clampi(int(amount * 1.8), 0, 3), minf(0.55 + amount * 0.4, 1.0))
	for i in int(3 + amount * 7):
		_blood(v, uv + _scatter(0.022), 0, _rng.randf_range(0.5, 1.0))
	for i in int(amount * 5):
		_blood(v, BodyMesh.TORSO.position + BodyMesh.TORSO.size * Vector2(0.5 + _rng.randfn(0, 0.09), _rng.randf_range(0.55, 0.92)), 0 if _rng.randf() < 0.8 else 1, 0.9)


func _blood(v: BodyVisual, uv: Vector2, size: int, strength: float) -> void:
	_stamp(v, uv, _splats[clampi(size, 0, 4)], 0, strength)


func _bruise(v: BodyVisual, uv: Vector2, radius: float, strength: float) -> void:
	_stamp(v, uv, _splats[clampi(int(radius / 8.0) + 1, 1, 4)], 1, strength)


static var _inks := {}

## A splat in one colour and one of six strengths, ready to be laid down by the engine: done
## point by point from here, every punch made a phone skip a beat.
func _ink(splat: Image, strength: float) -> Image:
	var step := clampi(roundi(strength * 6.0), 1, 6)
	var key := splat.get_width() * 10 + step
	if not _inks.has(key):
		var n := splat.get_width()
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var a := splat.get_pixel(x, y).r * step / 6.0
				img.set_pixel(x, y, Color(1, 0, 0, a if a >= 0.03 else 0.0))
		_inks[key] = img
	return _inks[key]


## channel 0 = blood, 1 = bruise.
func _stamp(v: BodyVisual, uv: Vector2, splat: Image, channel: int, strength: float) -> void:
	if v == null:
		return
	var ink := _ink(splat, strength * (0.75 if channel == 0 else 0.35))
	var n := ink.get_width()
	if channel == 0:
		v.marks.blend_rect(ink, Rect2i(0, 0, n, n), Vector2i(uv * BodyVisual.MAP) - Vector2i.ONE * (n / 2))
		v.mark_dirty()
	else:
		ink = _ink(_splats[maxi(_splats.find(splat) - 1, 0)], strength * 0.35)      # The other map has half the points.
		n = ink.get_width()
		v.bruises.blend_rect(ink, Rect2i(0, 0, n, n), Vector2i(uv * BodyVisual.BRUISE_MAP) - Vector2i.ONE * (n / 2))
		v.mark_bruised()


## A drop that burst: a wet heart, fingers around it, a few satellites.
static func _make_splat(size: int) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_R8)
	var rng := RandomNumberGenerator.new()
	rng.seed = size
	var c := (size - 1) * 0.5
	var blobs: Array = [[Vector2.ZERO, 0.30]]
	for i in 11:
		var way := Vector2.from_angle(rng.randf() * TAU)
		var far := rng.randf_range(0.18, 0.78)
		blobs.append([way * far, rng.randf_range(0.05, 0.17) * (1.15 - far * 0.8)])
	for y in size:
		for x in size:
			var p := Vector2(x - c, y - c) / c
			var sum := 0.0
			for b: Array in blobs:
				var q: float = b[1] / maxf(p.distance_to(b[0]), 0.01)
				sum += q * q
			img.set_pixel(x, y, Color(clampf(sum * 0.75 - 0.18, 0.0, 1.0) * smoothstep(1.0, 0.82, p.length()), 0, 0))
	return img


## Four shapes in a 2x2 sheet: two round bursts, two directional streaks.
static func _make_shapes() -> ImageTexture:
	const S := 96
	var img := Image.create(S * 2, S * 2, false, Image.FORMAT_R8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for shape in 4:
		var blobs: Array = []
		if shape < 2:
			blobs.append([Vector2.ZERO, 0.22 + 0.04 * shape])
			for i in 26:
				var a := rng.randf() * TAU
				var far := rng.randf_range(0.16, 0.44)
				blobs.append([Vector2.from_angle(a) * far, rng.randf_range(0.012, 0.055) * (1.25 - far)])
		else:
			for i in 9:
				blobs.append([Vector2(-0.34 + i * 0.055, rng.randfn(0, 0.012)), 0.055 + 0.085 * sin(minf(i / 5.0, 1.0) * PI * 0.62)])
			for i in 16:
				blobs.append([Vector2(rng.randf_range(0.1, 0.46), rng.randfn(0, 0.11)), rng.randf_range(0.010, 0.030)])
		for y in S:
			for x in S:
				var p := Vector2(x + 0.5, y + 0.5) / S - Vector2(0.5, 0.5)
				var sum := 0.0
				for b: Array in blobs:
					var q: float = b[1] / maxf(p.distance_to(b[0]), 0.004)
					sum += q * q * q
				img.set_pixel(x + (shape % 2) * S, y + (shape / 2) * S, Color(clampf(sum * 0.45, 0.0, 1.0), 0, 0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
