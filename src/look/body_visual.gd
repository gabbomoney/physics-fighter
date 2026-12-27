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
var _skeleton: Skeleton3D
var _body: MeshInstance3D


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
	var key := "%s|%.3f" % [plain, fighter.profile.scale]
	if not _sculpted.has(key):
		if _sculpted.size() > 24:
			_sculpted.clear()
		_sculpted[key] = BodyMesh.create(fighter.profile, build, null)
	return _sculpted[key]


func _paint() -> ImageTexture:
	var key := "%d|%d|%d|%d|%d|%s" % [build.skin, build.scars, build.ink, build.tattoo, roundi(build.carved() * 20.0) if build.top <= 1 else 0, [build.top, build.short_sleeves(), build.chain]]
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
	if turn != 0.0 or not transform.is_equal_approx(Transform3D.IDENTITY):
		var hip := fighter.rig.bodies[Seg.PELVIS].get_global_transform_interpolated().origin
		var spin := Basis(Vector3.UP, turn)
		transform = Transform3D(spin, hip - spin * hip) if turn != 0.0 else Transform3D.IDENTITY
	for i in Seg.COUNT:
		var t := fighter.rig.bodies[i].get_global_transform_interpolated()
		_skeleton.set_bone_pose_position(i, t.origin)
		_skeleton.set_bone_pose_rotation(i, t.basis.get_rotation_quaternion())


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
