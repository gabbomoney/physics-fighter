class_name BodyVisual
extends Node3D
## The skinned body of a fighter: follows the ragdoll, breathes sweat, collects blood.

const Seg := BodyProfile.Seg
const MAP := 512
const BRUISE_MAP := 256

static var _shader: Shader
static var _grain: ImageTexture

var fighter: Fighter
var build: Build
var material: ShaderMaterial
var marks: Image                    ## Blood on the atlas. Painted during the fight.
var bruises: Image
var _marks_texture: ImageTexture
var _bruises_texture: ImageTexture
var _bruised := false
var _dirty := false
var _upload := 0.0
var turn := 0.0                      ## Menu preview: extra rotation around the pelvis.
var shift := Vector3.ZERO            ## Menu preview: drawn somewhere else, beside or behind somebody.
var _skeleton: Skeleton3D
var _body: MeshInstance3D


# --- Flesh that gives ---------------------------------------------------------------------
## Per place (head, trunk): the segment it belongs to, the point on it, which way, how deep, seconds.
var _blows: Array[Dictionary] = [{}, {}]


## A blow has just landed here. force 0..1.
func dent(seg: int, at: Vector3, way: Vector3, force: float) -> void:
	var head := seg in [Seg.HEAD, Seg.NECK]
	var t := fighter.rig.bodies[seg].global_transform
	_blows[0 if head else 1] = {seg = seg, at = t.affine_inverse() * at, way = way.normalized(), force = force, t = 0.0, head = head}


func _update_dents(dt: float) -> void:
	if _blows[0].is_empty() and _blows[1].is_empty():
		return
	var at := [Vector4.ZERO, Vector4.ZERO]
	var way := [Vector4.ZERO, Vector4.ZERO]
	var wave := [Vector2.ZERO, Vector2.ZERO]
	for i in 2:
		var b := _blows[i]
		if b.is_empty():
			continue
		b.t += dt
		var soft := clampf(fighter.profile.fat, 0.0, 1.6)
		var life := 0.34 if b.head else 0.50 + 0.35 * soft
		if b.t > life:
			_blows[i] = {}
			continue
		var p := fighter.rig.bodies[b.seg].get_global_transform_interpolated() * (b.at as Vector3)
		var most: float = b.force * (0.046 if b.head else 0.048 + 0.050 * soft)
		# In at once, out like something with water in it.
		var depth := most * minf(b.t / 0.008, 1.0) * exp(-b.t * (10.0 if b.head else 8.0)) * cos(b.t * (25.0 if b.head else 20.0))
		at[i] = Vector4(p.x, p.y, p.z, 0.080 if b.head else 0.125 + 0.05 * soft)
		way[i] = Vector4(b.way.x, b.way.y, b.way.z, depth)
		wave[i] = Vector2(b.force * (0.0045 if b.head else 0.004 + 0.013 * soft) * smoothstep(life, life * 0.3, b.t), b.t * 38.0)
	material.set_shader_parameter(&"blow_at", at)
	material.set_shader_parameter(&"blow_way", way)
	material.set_shader_parameter(&"blow_wave", wave)


static func dress(f: Fighter, b: Build) -> BodyVisual:
	var v := BodyVisual.new()
	v.name = "BodyVisual"
	v.fighter = f
	v.build = b
	f.visual = v
	f.add_child(v)
	return v


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _shader == null:
		_shader = load("res://src/look/body.gdshader")
		_grain = _make_grain()
	material = ShaderMaterial.new()
	material.shader = _shader
	marks = Image.create(MAP, MAP, false, Image.FORMAT_RGBA8)
	marks.fill(Color.BLACK)
	bruises = Image.create(BRUISE_MAP, BRUISE_MAP, false, Image.FORMAT_RGBA8)
	bruises.fill(Color.BLACK)
	_bruises_texture = ImageTexture.create_from_image(bruises)
	material.set_shader_parameter(&"bruise_map", _bruises_texture)
	_marks_texture = ImageTexture.create_from_image(marks)
	material.set_shader_parameter(&"blood_map", _marks_texture)
	material.set_shader_parameter(&"grain", _grain)
	material.set_shader_parameter(&"paint_map", _paint())
	material.set_shader_parameter(&"cloth_map", _cloth())
	_skeleton = Skeleton3D.new()
	add_child(_skeleton)
	for i in Seg.COUNT:
		_skeleton.add_bone(Seg.keys()[i])
		_skeleton.set_bone_rest(i, Transform3D(Basis(), fighter.rig.segments[i].center))
	var mi := MeshInstance3D.new()
	_body = mi
	mi.mesh = _sculpt()
	mi.material_override = material
	_skeleton.add_child(mi)
	mi.skin = _skeleton.create_skin_from_rest_transforms()
	mi.skeleton = mi.get_path_to(_skeleton)
	mi.custom_aabb = AABB(Vector3(-12, -2, -6), Vector3(24, 6, 12))
	_hang()
	_follow()


## Soft things that follow the body late.
func _hang() -> void:
	Honours.wear(self)
	if Build.HAIRS[build.hair] == &"trecce":
		var tail := Dangle.new()
		tail.seg = Seg.HEAD
		tail.root = Vector3(-0.098, 1.775, 0.0)
		tail.links = 9
		tail.link = 0.052
		tail.strands = 7
		tail.spread = 0.026
		tail.thick = Vector2(0.017, 0.017)
		tail.color = (Build.HAIR_COLORS[build.hair_color] as Color).darkened(0.15)
		tail.away = Vector3(-5.0, 2.0, 0.0)
		_add(tail)
	if build.sash >= 0:
		for i in 2:
			var end := Dangle.new()
			end.seg = Seg.PELVIS
			end.root = Vector3(0.075 - 0.05 * i, 0.985, 0.165)
			end.flat = true
			end.links = 6 + i
			end.link = 0.052
			end.thick = Vector2(0.050, 0.013)
			end.color = (Build.CLOTH_COLORS[build.sash] as Color).darkened(0.06 * i)
			end.away = Vector3(0.0, 0.0, 1.5)
			_add(end)


func _add(d: Dangle) -> void:
	d.fighter = fighter
	add_child(d)


static var _sculpted := {}
static var _paints := {}


## Sculpting takes a noticeable moment on phones: keep the last bodies around.
func _sculpt() -> ArrayMesh:
	var plain := build.to_dict()
	for name: String in Build.EARNED:
		plain.erase(name)              # Worn or painted: the body under them is the same.
	var key := "%s|%.3f|%d|%s" % [plain, fighter.profile.scale, build.hat, build.mask > 0]
	if not _sculpted.has(key):
		if _sculpted.size() > 24:
			_sculpted.clear()
		_sculpted[key] = BodyMesh.create(fighter.profile, build, null)
	return _sculpted[key]


func _paint() -> ImageTexture:
	var key := "%d|%d|%d|%d|%d|%s" % [build.skin, build.scars, build.ink, build.tattoo, roundi(build.carved() * 20.0) if build.top <= 1 else 0, [build.top, build.short_sleeves(), build.chain, build.mask, build.mask_color, build.mask_trim, build.marks]]
	if not _paints.has(key):
		_paints[key] = BodyPaint.texture(build)
	return _paints[key]


static var _cloths := {}


func _cloth() -> ImageTexture:
	var key := "%d|%d|%d|%d|%s" % [build.top, build.top_accent, build.bottom, build.bottom_accent, build.chain]
	if not _cloths.has(key):
		_cloths[key] = BodyPaint.cloth(build)
	return _cloths[key]


static func _make_grain() -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = 5
	n.frequency = 0.045
	n.fractal_octaves = 4
	var img := n.get_seamless_image(128, 128)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Outline light of the place, the same for everybody in it.
static var rim := [Vector3(0.60, 0.70, 1.0), 0.55]
var _rim_shown := []


func _process(dt: float) -> void:
	if _rim_shown != rim:
		_rim_shown = rim.duplicate()
		material.set_shader_parameter(&"rim_color", rim[0])
		material.set_shader_parameter(&"rim_power", rim[1])
	_follow()
	_update_dents(dt)
	_upload -= dt
	if _dirty and _upload <= 0.0:
		_marks_texture.update(marks)
		_dirty = false
		_upload = 0.10 if Platform.is_mobile else 0.05
	elif _bruised and _upload <= 0.0:
		_bruises_texture.update(bruises)
		_bruised = false
		_upload = 0.05


func _follow() -> void:
	if turn != 0.0 or shift != Vector3.ZERO or not transform.is_equal_approx(Transform3D.IDENTITY):
		var hip := fighter.rig.bodies[Seg.PELVIS].get_global_transform_interpolated().origin
		var spin := Basis(Vector3.UP, turn)
		transform = Transform3D(spin, hip - spin * hip + shift) if turn != 0.0 or shift != Vector3.ZERO else Transform3D.IDENTITY
	for i in Seg.COUNT:
		var t := fighter.rig.bodies[i].get_global_transform_interpolated()
		_skeleton.set_bone_pose_position(i, t.origin)
		_skeleton.set_bone_pose_rotation(i, t.basis.get_rotation_quaternion())
	if fighter.profile.fat > Flesh.LEAST:
		for side in 2:
			if not fighter.rig.severed[side]:
				_ease_arm(side)


var _swing: Array[float] = [0.0, 0.0]      ## How far each elbow is turned out to clear the belly.

## The last word on heavy bodies: whatever the physics did in this instant, the arm that is
## seen passes outside the flesh. The hand moves to the surface, the elbow turns around the
## line from shoulder to wrist until it is clear.
func _ease_arm(side: int) -> void:
	var rig := fighter.rig
	var p := fighter.profile
	var a := Seg.UPPER_ARM_L + side * 3
	var outward := -1.0 if side == 0 else 1.0
	var upper := _skeleton.get_bone_pose(a)
	var fore := _skeleton.get_bone_pose(a + 1)
	var hand := _skeleton.get_bone_pose(a + 2)
	var shoulder := upper * (rig.joint_defs[a].anchor - rig.segments[a].center)
	var elbow := fore * (rig.joint_defs[a + 1].anchor - rig.segments[a + 1].center)
	var wrist := hand * (rig.joint_defs[a + 2].anchor - rig.segments[a + 2].center)
	var thick := (0.040 + 0.010 * p.fat)
	var moved := _clear(hand.origin, thick + 0.018, outward) - hand.origin
	var goal := _clear(wrist + moved, thick, outward)
	var l1 := p.upper_arm * p.scale
	var l2 := p.forearm * p.scale
	var line := goal - shoulder
	var far := clampf(line.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.002)
	line = line.normalized()
	goal = shoulder + line * far
	var along := (l1 * l1 + far * far - l2 * l2) / (2.0 * far)
	var radius := sqrt(maxf(l1 * l1 - along * along, 0.0))
	var middle := shoulder + line * along
	var pole := elbow - middle
	pole -= line * pole.dot(line)
	if pole.length_squared() < 1e-6:
		pole = Vector3.DOWN - line * Vector3.DOWN.dot(line)
	pole = pole.normalized()
	# Out and up is where there is room.
	var out := _skeleton.get_bone_pose(Seg.CHEST).basis.z * outward
	var way := signf(line.dot(pole.cross(out)))
	if way == 0.0:
		way = 1.0
	var most := pole.angle_to((out - line * out.dot(line)).normalized())      # Further than straight out is in again.
	var turn_by := minf(_swing[side], most)
	for k in 5:
		if turn_by >= most or not _buried(shoulder, middle + pole.rotated(line, way * turn_by) * radius, goal, thick, outward):
			break
		turn_by = minf(turn_by + 0.14, most)
	if turn_by > 0.0 and turn_by <= _swing[side]:
		var less := maxf(turn_by - 0.07, 0.0)
		if not _buried(shoulder, middle + pole.rotated(line, way * less) * radius, goal, thick, outward):
			turn_by = less
	_swing[side] = turn_by
	if turn_by == 0.0 and goal.distance_squared_to(wrist) < 1e-6:
		return
	var bend := middle + pole.rotated(line, way * turn_by) * radius
	_place(a, upper, elbow - shoulder, bend - shoulder, shoulder)
	_place(a + 1, fore, wrist - elbow, goal - bend, bend)
	var turned := _skeleton.get_bone_pose(a + 1).basis * fore.basis.transposed()
	var b := turned * hand.basis
	_skeleton.set_bone_pose_position(a + 2, goal + b * (rig.segments[a + 2].center - rig.joint_defs[a + 2].anchor))
	_skeleton.set_bone_pose_rotation(a + 2, b.get_rotation_quaternion())


## Turns a bone by the smallest rotation that brings one direction on the other.
func _place(bone: int, was: Transform3D, from: Vector3, to: Vector3, pivot: Vector3) -> void:
	var b := Basis(Quaternion(from.normalized(), to.normalized())) * was.basis
	_skeleton.set_bone_pose_position(bone, pivot + b * (fighter.rig.segments[bone].center - fighter.rig.joint_defs[bone].anchor))
	_skeleton.set_bone_pose_rotation(bone, b.get_rotation_quaternion())


func _clear(point: Vector3, margin: float, outward: float) -> Vector3:
	var s := fighter.profile.scale
	var seg := Seg.ABDOMEN
	var t := _skeleton.get_bone_pose(seg)
	var q := (t.basis.transposed() * (point - t.origin) + fighter.rig.segments[seg].center) / s
	if q.y > 1.27:
		seg = Seg.CHEST
		t = _skeleton.get_bone_pose(seg)
		q = (t.basis.transposed() * (point - t.origin) + fighter.rig.segments[seg].center) / s
	var r := Flesh.outside(q, fighter.profile.fat, margin, outward)
	return point if r == q else point + t.basis * ((r - q) * s)


## Elbow or forearm under the skin. Closer to the armpit arm and body are one thing.
func _buried(shoulder: Vector3, elbow: Vector3, wrist: Vector3, thick: float, outward: float) -> bool:
	return _inside(elbow, thick, outward) or _inside(elbow.lerp(wrist, 0.5), thick, outward) or _inside(shoulder.lerp(elbow, 0.72), 0.0, outward)


func _inside(point: Vector3, margin: float, outward: float) -> bool:
	return _clear(point, margin * 0.8, outward).distance_squared_to(point) > 1e-5


func sever_arm(side: int) -> void:
	_body.mesh = Severing.arm(_body.mesh, side, fighter.profile.scale)


func set_condition(sweat: float, flush: float) -> void:
	material.set_shader_parameter(&"sweat", sweat)
	material.set_shader_parameter(&"flush", flush)


func clean() -> void:
	marks.fill(Color.BLACK)
	bruises.fill(Color.BLACK)
	_dirty = true
	_bruised = true


func mark_bruised() -> void:
	_bruised = true


func mark_dirty() -> void:
	_dirty = true
