class_name BloodSystem
extends Node3D
## Blood that behaves: drops fly with the momentum of the punch, fall, burst on the
## floor and stay there; wounds open with damage, drip, run down skin and soak clothes.

const Seg := BodyProfile.Seg
const MAX_DROPS := 150
const MAX_STAINS := 260
const FLOOR_Y := 0.006

## 0 off, 1 reduced, 2 full.
var level := 2

var _drops_pos := PackedVector3Array()
var _drops_vel := PackedVector3Array()
var _drops_size := PackedFloat32Array()
var _drops_owner := PackedInt32Array()
var _drops_mesh: MultiMesh
var _floor: MultiMesh
var _stain_next := 0
var _stain_count := 0
var _stain_age := PackedFloat32Array()
var _stain_shape := PackedFloat32Array()
var _stain_grow: Array[Dictionary] = []
var _fighters: Array[Fighter] = []
var _wounds: Array = [[], []]          ## { seg, at (bind space), flow, next }
var _runs: Array[Dictionary] = []      ## Trickles moving down the atlas.
var _splats: Array[Image] = []
var _dry_clock := 0.0
var _rng := RandomNumberGenerator.new()
static var _shapes: ImageTexture


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rng.randomize()
	var drop := SphereMesh.new()
	drop.radius = 1.0
	drop.height = 2.0
	drop.radial_segments = 6
	drop.rings = 4
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.34, 0.012, 0.012)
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
	_floor = _multi(quad, MAX_STAINS, true)
	_stain_age.resize(MAX_STAINS)
	_stain_shape.resize(MAX_STAINS)
	# Browsers build a material the first time it is drawn, which would freeze the
	# fight at the first drop: keep one invisible speck of each on screen from the start.
	for source: MultiMesh in [_drops_mesh, _floor]:
		var speck := _multi(source.mesh, 1, source.use_custom_data)
		speck.visible_instance_count = 1
		speck.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * 0.0004), Vector3(0, 0.004, 0)))
	for size: int in [5, 9, 15, 23, 34]:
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
	for f in _fighters:
		if is_instance_valid(f) and f.visual:
			f.visual.clean()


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
	if not head:
		return
	var open := damage_taken / 100.0
	var amount := (power * 0.55 + open * 1.25) * cut
	if amount < 0.30:
		return
	# Thrown the way the fist travelled, fanning out.
	var push: Vector3 = hit.normal * lerpf(1.2, 4.2, power) + hit.defender.rig.vel[Seg.HEAD] * 0.5
	spray(hit.point, push, int(lerpf(4.0, 30.0, clampf(amount - 0.3, 0.0, 1.0)) * (1.0 if level == 2 else 0.4)), victim)
	_splash(v, uv, amount)
	# What was on the face ends up on the glove, and a little on the attacker.
	var glove := BodyMesh.atlas_uv(hit.attacker.rig, hit.striker, hit.attacker.rig.pos[hit.striker])
	_blood(hit.attacker.visual, glove + _scatter(0.02), 2 + int(amount * 1.6), 0.55 + 0.3 * amount)
	var stage := (1 if open > 0.24 else 0) + (1 if open > 0.48 else 0) + (1 if open > 0.70 else 0)
	while (_wounds[victim] as Array).size() < stage:
		_open_wound(victim)


## Nose, then a brow, then the mouth.
func _open_wound(victim: int) -> void:
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	var spots: Array[Vector3] = [Vector3(0.092, 1.684, 0.006 * side), Vector3(0.080, 1.750, 0.034 * side), Vector3(0.090, 1.650, 0.012 * side)]
	var i := (_wounds[victim] as Array).size()
	_wounds[victim].append({at = spots[i], flow = [1.0, 0.8, 0.9][i], next = 0.0, run = 0.0})
	_blood(_fighters[victim].visual, BodyMesh.bind_to_uv(Seg.HEAD, spots[i]), 1, 1.0)


func spray(at: Vector3, push: Vector3, count: int, owner_id := -1) -> void:
	for i in count:
		if _drops_pos.size() >= MAX_DROPS:
			return
		var wild := Vector3(_rng.randfn(), _rng.randfn(0.35, 0.8), _rng.randfn())
		_drops_pos.append(at + wild * 0.012)
		_drops_vel.append(push * _rng.randf_range(0.25, 1.25) + wild * push.length() * 0.30)
		_drops_size.append(pow(_rng.randf(), 2.2) * 0.0060 + 0.0018)
		_drops_owner.append(owner_id)


# --- Simulation -------------------------------------------------------------------------

func _physics_process(dt: float) -> void:
	if level == 0:
		return
	_move_drops(dt)
	_bleed(dt)
	_trickle(dt)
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
		var long := r * (1.0 + speed * 0.55)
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
				if _drops_pos.size() < MAX_DROPS:
					_drops_pos.append(world + Vector3(0, -0.012, 0))
					_drops_vel.append(f.rig.vel[Seg.HEAD] * 0.8 + Vector3(_rng.randfn(0, 0.06), -0.1, _rng.randfn(0, 0.06)))
					_drops_size.append(_rng.randf_range(0.0030, 0.0048))
					_drops_owner.append(-1)
			if w.run <= 0.0 and f.state < Fighter.State.FALLING:
				w.run = _rng.randf_range(1.2, 3.5) / w.flow
				_runs.append({who = who, uv = BodyMesh.bind_to_uv(Seg.HEAD, w.at), seg = 0, speed = _rng.randf_range(0.05, 0.13),
					life = _rng.randf_range(1.0, 2.6), strength = _rng.randf_range(0.7, 1.0), wander = _rng.randf() * TAU})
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


func _grow_pools(dt: float) -> void:
	for k in range(_stain_grow.size() - 1, -1, -1):
		var g: Dictionary = _stain_grow[k]
		g.size = lerpf(g.size, g.to, 1.0 - exp(-dt * 0.55))
		_floor.set_instance_transform(g.i, Transform3D(Basis(Vector3.UP, g.yaw).scaled_local(Vector3(g.size, 1, g.size)), Vector3(g.p.x, FLOOR_Y + g.i * 0.000012, g.p.z)))
		if g.to - g.size < 0.008:
			_stain_grow.remove_at(k)


func _dry(dt: float) -> void:
	for i in _stain_count:
		if _stain_age[i] < 0.75:
			_stain_age[i] += dt / 75.0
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


## Adds a soft stamp to one channel. Small areas only, so plain pixels are fast enough.
func _stamp(v: BodyVisual, uv: Vector2, splat: Image, channel: int, strength: float) -> void:
	if v == null:
		return
	var n := splat.get_width()
	var x0 := int(uv.x * BodyVisual.MAP) - n / 2
	var y0 := int(uv.y * BodyVisual.MAP) - n / 2
	for y in n:
		var py := y0 + y
		if py < 0 or py >= BodyVisual.MAP:
			continue
		for x in n:
			var a := splat.get_pixel(x, y).r * strength
			var px := x0 + x
			if a < 0.03 or px < 0 or px >= BodyVisual.MAP:
				continue
			var c := v.marks.get_pixel(px, py)
			c[channel] = minf(c[channel] + a * (0.75 if channel == 0 else 0.35), 1.0)
			v.marks.set_pixel(px, py, c)
	v.mark_dirty()


static func _make_splat(size: int) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_R8)
	var n := FastNoiseLite.new()
	n.seed = size
	n.frequency = 0.16
	var c := (size - 1) * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x - c, y - c)
			var r := c * (0.80 + 0.45 * n.get_noise_2d(d.angle() * 7.0, size))
			img.set_pixel(x, y, Color(clampf((r - d.length()) / maxf(c * 0.45, 0.8) + 0.25, 0.0, 1.0), 0, 0))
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
