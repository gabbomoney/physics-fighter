class_name AirFx
extends Node3D
## What a fast body does to the air around it: streaks behind the fists, sweat knocked
## loose by a blow, dust under the feet. Drawn from what the physics did, never scripted.

const Seg := BodyProfile.Seg
const TRAIL_LIFE := 0.17
const MAX_DROPS := 110
const MAX_PUFFS := 40

var fighters: Array[Fighter] = []

var _trails: Array[Array] = [[], [], [], [], [], [], [], []]       ## Per hand and foot: [position, time, strength].
var _ribbon := ImmediateMesh.new()
var _burst := ImmediateMesh.new()
var _drops: MultiMesh
var _drop := []                                    ## [position, velocity, age, life, size]
var _puffs: MultiMesh
var _puff := []                                    ## [position, velocity, age, life, size, alpha]
var _flash: MeshInstance3D
var _flash_age := 1.0
var _flash_size := 1.0
var _t := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var line := MeshInstance3D.new()
	line.mesh = _ribbon
	line.material_override = _material(null, BaseMaterial3D.BLEND_MODE_MIX)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.custom_aabb = AABB(Vector3(-12, -1, -6), Vector3(24, 6, 12))
	add_child(line)
	var star := line.duplicate() as MeshInstance3D
	star.mesh = _burst
	star.material_override = _material(null, BaseMaterial3D.BLEND_MODE_MIX)
	(star.material_override as StandardMaterial3D).no_depth_test = true
	add_child(star)
	var bead := SphereMesh.new()
	bead.radius = 1.0
	bead.height = 2.0
	bead.radial_segments = 6
	bead.rings = 3
	_drops = _multi(bead, MAX_DROPS, _material(null, BaseMaterial3D.BLEND_MODE_MIX))
	var quad := QuadMesh.new()
	_puffs = _multi(quad, MAX_PUFFS, _material(StageArena._soft_disc(), BaseMaterial3D.BLEND_MODE_MIX))
	_flash = MeshInstance3D.new()
	_flash.mesh = QuadMesh.new()
	var glow := _material(StageArena._soft_disc(), BaseMaterial3D.BLEND_MODE_ADD)
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.no_depth_test = true
	_flash.material_override = glow
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flash)
	_flash.scale = Vector3.ONE * 0.001


func _material(texture: Texture2D, blend: BaseMaterial3D.BlendMode) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = blend
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = texture
	m.disable_receive_shadows = true
	return m


func _multi(mesh: Mesh, count: int, material: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	node.custom_aabb = AABB(Vector3(-12, -1, -6), Vector3(24, 6, 12))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return mm


func clear() -> void:
	_drop.clear()
	_puff.clear()
	for t in _trails:
		t.clear()
	_flash_age = 1.0
	_rays.clear()


# --- Events ------------------------------------------------------------------------------

## power 0..1 from the speed, weight 0..1 from the wind-up.
func impact(at: Vector3, normal: Vector3, power: float, weight: float) -> void:
	var force := clampf(power * 0.7 + weight * 0.6, 0.0, 1.0)
	_flash.position = at
	_flash_age = 0.0
	_flash_size = lerpf(0.16, 0.48, force)
	for i in int(lerpf(3.0, 16.0, force)):
		if _drop.size() >= MAX_DROPS:
			_drop.pop_front()
		var around := Vector3(randfn(0.0, 0.55), randfn(0.35, 0.55), randfn(0.0, 0.45))
		_drop.append([at + around * randf_range(0.03, 0.12), (normal * randf_range(0.6, 2.4) + around) * lerpf(0.9, 2.1, force) * randf_range(0.5, 1.3), 0.0, randf_range(0.35, 0.95), randf_range(0.0035, 0.0105)])


## A clean one. Thin strokes of light open around the fist, and from a face the sweat leaves
## all together, the way the fist was going; from a belly it jumps off in a ring.
func burst(at: Vector3, way: Vector3, force: float, head: bool) -> void:
	_rays.clear()
	_rays_at = at + Vector3(0, 0, 0.10)
	_rays_age = 0.0
	_rays_size = lerpf(0.16, 0.42, force)
	var main := atan2(way.y, way.x)
	var n := int(lerpf(6.0, 12.0, force))
	for i in n:
		var a := main + TAU * (i + randf_range(-0.3, 0.3)) / n
		# Longer behind the head than in front of it.
		_rays.append([a, lerpf(0.55, 1.0, 0.5 + 0.5 * cos(a - main)) * randf_range(0.75, 1.15), randf_range(0.6, 1.2)])
	var spit := int(lerpf(8.0, 26.0, force))
	for i in spit:
		if _drop.size() >= MAX_DROPS:
			_drop.pop_front()
		var v: Vector3
		if head:
			v = way * randf_range(1.6, 5.2) * lerpf(0.7, 1.15, force) + Vector3(randfn(0, 0.35), randfn(0.7, 0.45), randfn(0, 0.45))
		else:
			var a := randf() * TAU
			v = Vector3(0, sin(a), cos(a)) * randf_range(0.8, 2.4) + way * randf_range(0.2, 0.9) + Vector3.UP * 0.4
		_drop.append([at + v * randf_range(0.01, 0.06), v, 0.0,      # Already on their way when the picture stops.
			randf_range(0.30, 0.75), randf_range(0.004, 0.011)])


var _rays := []                    ## [angle, length, width]
var _rays_at := Vector3.ZERO
var _rays_age := 1.0
var _rays_size := 0.3
const RAYS_LIFE := 0.15


func _draw_rays(cam: Camera3D, dt: float) -> void:
	_burst.clear_surfaces()
	_rays_age += minf(dt / maxf(Engine.time_scale, 0.02), 0.033)      # The frame in which time slows still carries the old step.
	if _rays.is_empty() or _rays_age > RAYS_LIFE:
		_rays.clear()
		return
	var u := _rays_age / RAYS_LIFE
	var right := cam.global_basis.x
	var up := cam.global_basis.y
	_burst.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for ray: Array in _rays:
		var way: Vector3 = right * cos(ray[0]) + up * sin(ray[0])
		var side: Vector3 = (right * -sin(ray[0]) + up * cos(ray[0])) * 0.012 * ray[2] * (1.0 - 0.8 * u)
		var from: float = _rays_size * lerpf(0.22, 0.75, 1.0 - pow(1.0 - u, 3.0))
		var to: float = from + _rays_size * ray[1] * lerpf(0.75, 0.10, u)
		for p: Array in [[from, 0.0], [lerpf(from, to, 0.35), 1.0], [lerpf(from, to, 0.35), -1.0], [to, 0.0], [lerpf(from, to, 0.35), -1.0], [lerpf(from, to, 0.35), 1.0]]:
			_burst.surface_set_color(Color(1.0, 0.95, 0.84, 0.85 * (1.0 - u * u)))
			_burst.surface_add_vertex(_rays_at + way * p[0] + side * p[1])
	_burst.surface_end()


## Bronze on steel: short, hot, falling.
func sparks(at: Vector3, way: Vector3, power: float) -> void:
	_flash.position = at
	_flash_age = 0.0
	_flash_size = lerpf(0.12, 0.34, power)
	for i in int(lerpf(4.0, 20.0, power)):
		if _drop.size() >= MAX_DROPS:
			_drop.pop_front()
		var wild := Vector3(randfn(0.0, 1.0), randfn(0.5, 0.9), randfn(0.0, 0.8))
		_drop.append([at, way.limit_length(2.0) * 0.4 + wild * lerpf(1.2, 2.6, power), 0.0, randf_range(0.12, 0.38), randf_range(0.003, 0.006), Color(1.0, 0.72, 0.28)])


## Fine red spray that hangs in the air for an instant.
func mist(at: Vector3, way: Vector3) -> void:
	for i in 14:
		if _puff.size() >= MAX_PUFFS:
			_puff.pop_front()
		var wild := Vector3(randfn(0, 0.5), randfn(0.2, 0.5), randfn(0, 0.4))
		_puff.append([at + wild * 0.05, way.normalized() * randf_range(0.3, 1.8) + wild, 0.0, randf_range(0.25, 0.75), randf_range(0.10, 0.26), randf_range(0.16, 0.34), Color(0.50, 0.03, 0.025)])


func dust(at: Vector3, amount: float) -> void:
	for i in int(lerpf(1.0, 9.0, clampf(amount, 0.0, 1.0))):
		if _puff.size() >= MAX_PUFFS:
			_puff.pop_front()
		var way := Vector3(randf_range(-1, 1), 0.0, randf_range(-0.6, 0.6)).normalized()
		_puff.append([Vector3(at.x, 0.05, at.z) + way * 0.08, way * randf_range(0.15, 0.9) * (0.5 + amount) + Vector3.UP * randf_range(0.08, 0.30), 0.0, randf_range(0.5, 1.1), lerpf(0.16, 0.42, amount) * randf_range(0.7, 1.3), lerpf(0.10, 0.26, amount)])


# --- Every frame ----------------------------------------------------------------------------

func _process(dt: float) -> void:
	_t += dt
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_draw_trails(cam)
	_draw_rays(cam, dt)
	_move_drops(dt, cam)
	_move_puffs(dt, cam)
	_flash_age += minf(dt / maxf(Engine.time_scale, 0.02), 0.033)
	var f := clampf(_flash_age / 0.11, 0.0, 1.0)
	_flash.scale = Vector3.ONE * (_flash_size * lerpf(0.6, 1.25, f) if f < 1.0 else 0.001)
	(_flash.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.93, 0.80, 0.62 * (1.0 - f) * (1.0 - f))


func _draw_trails(cam: Camera3D) -> void:
	_ribbon.clear_surfaces()
	var begun := false
	for who in mini(fighters.size(), 2):
		var fighter := fighters[who]
		if not is_instance_valid(fighter):
			continue
		for side in 4:
			var trail: Array = _trails[who * 4 + side]
			var hand := Seg.HAND_L + side * 3 if side < 2 else Seg.FOOT_L + (side - 2) * 3
			var at := fighter.rig.bodies[hand].get_global_transform_interpolated().origin
			var speed := (fighter.rig.vel[hand] - fighter.rig.vel[Seg.PELVIS]).length()
			trail.append([at, _t, smoothstep(3.4, 8.5, speed) * (fighter.arms.effort[side] if side < 2 else fighter.legs.effort[side - 2])])
			while trail.size() > 2 and _t - trail[0][1] > TRAIL_LIFE:
				trail.pop_front()
			if trail.size() < 4:
				continue
			var strongest := 0.0
			for q: Array in trail:
				strongest = maxf(strongest, q[2])
			if strongest < 0.08:
				continue
			if not begun:
				_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
				begun = true
			for strand in (range(1, 5, 2) if Platform.is_mobile else range(4)):
				_strand(trail, cam.global_position, (strand - 1.5) * 0.034, 0.0035 + 0.006 * float(strand % 3 == 1), 0.42 if strand % 3 == 1 else 0.24)
	if begun:
		_ribbon.surface_end()


## One thread of air: offset across the path, thin at both ends.
func _strand(trail: Array, eye: Vector3, offset: float, width: float, alpha: float) -> void:
	var points: Array[Vector3] = []
	var across: Array[Vector3] = []
	var fade: Array[float] = []
	var n := trail.size()
	for i in n:
		var p: Vector3 = trail[i][0]
		var along: Vector3 = (trail[mini(i + 1, n - 1)][0] - trail[maxi(i - 1, 0)][0])
		var side := along.cross(eye - p)
		side = side.normalized() if side.length_squared() > 1e-8 else Vector3.UP
		points.append(p + side * offset)
		across.append(side)
		var u := float(i) / (n - 1)
		fade.append(sin(PI * pow(u, 0.65)) * trail[i][2])
	for i in n - 1:
		var a := across[i] * width * fade[i]
		var b := across[i + 1] * width * fade[i + 1]
		var ca := Color(0.90, 0.95, 1.0, alpha * fade[i])
		var cb := Color(0.90, 0.95, 1.0, alpha * fade[i + 1])
		for v: Array in [[points[i] - a, ca], [points[i] + a, ca], [points[i + 1] + b, cb], [points[i] - a, ca], [points[i + 1] + b, cb], [points[i + 1] - b, cb]]:
			_ribbon.surface_set_color(v[1])
			_ribbon.surface_add_vertex(v[0])


func _move_drops(dt: float, _cam: Camera3D) -> void:
	var i := 0
	while i < _drop.size():
		var d: Array = _drop[i]
		d[2] += dt
		if d[2] > d[3] or d[0].y < 0.0:
			_drop.remove_at(i)
			continue
		d[1] = (d[1] + Vector3.DOWN * 5.5 * dt) * (1.0 - 1.4 * dt)
		d[0] += d[1] * dt
		var stretch: float = clampf(d[1].length() * 0.45, 1.0, 2.6)
		var y: Vector3 = d[1].normalized() if d[1].length() > 0.01 else Vector3.UP
		var x := y.cross(Vector3.BACK).normalized()
		_drops.set_instance_transform(i, Transform3D(Basis(x * d[4], y * d[4] * stretch, x.cross(y) * d[4]), d[0]))
		_drops.set_instance_color(i, Color(d[5] if d.size() > 5 else Color(0.93, 0.97, 1.0), 0.85 * (1.0 - d[2] / d[3])))
		i += 1
	_drops.visible_instance_count = _drop.size()


func _move_puffs(dt: float, cam: Camera3D) -> void:
	var i := 0
	while i < _puff.size():
		var d: Array = _puff[i]
		d[2] += dt
		if d[2] > d[3]:
			_puff.remove_at(i)
			continue
		d[1] *= 1.0 - 2.6 * dt
		d[0] += d[1] * dt
		var u: float = d[2] / d[3]
		var size: float = d[4] * lerpf(0.5, 2.1, sqrt(u))
		_puffs.set_instance_transform(i, Transform3D(cam.global_basis.scaled(Vector3(size, size * 0.7, size)), d[0]))
		var tone: Color = d[6] if d.size() > 6 else Color(0.80, 0.80, 0.90)
		_puffs.set_instance_color(i, Color(tone, d[5] * (1.0 - u) * minf(u * 8.0, 1.0)))
		i += 1
	_puffs.visible_instance_count = _puff.size()
