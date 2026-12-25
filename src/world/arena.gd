class_name Arena
extends Node3D
## Base arena: a physical floor at y = 0 and invisible limits. Subclasses only add
## scenery and light; gameplay is identical everywhere except for the usable length.

const IDS: Array[StringName] = [&"cage", &"ring", &"alley"]
const NAMES: Array[String] = ["Gabbia", "Ring", "Vicolo"]
const BLURBS: Array[String] = [
	"Rete metallica e luci bianche. Spazio largo.",
	"Corde, angoli e folla. Spazio stretto: si combatte vicini.",
	"Asfalto bagnato e neon. Nessun arbitro."]

@export var half_length := 5.0
@export var half_depth := 2.2

var _t := 0.0


static func create(id: StringName) -> Arena:
	match id:
		&"cage": return CageArena.new()
		&"ring": return RingArena.new()
		&"alley": return AlleyArena.new()
	return Arena.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_solid(Vector3(half_length * 2.0 + 12.0, 0.5, 14.0), Vector3(0, -0.25, 0))
	# Invisible limits keep bodies inside the playable strip.
	for s: float in [-1.0, 1.0]:
		_solid(Vector3(0.5, 4.0, 14.0), Vector3(s * (half_length + 0.25), 2.0, 0), true)
		_solid(Vector3(half_length * 2.0, 4.0, 0.5), Vector3(0, 2.0, s * (half_depth + 0.25)), true)
	_decorate()


## Neutral test arena.
func _decorate() -> void:
	_box(Vector3(half_length * 2.0 + 12.0, 0.02, 14.0), Vector3(0, -0.011, 0), Color(0.33, 0.35, 0.38))
	for i in range(-int(half_length), int(half_length) + 1):
		_box(Vector3(0.02, 0.004, half_depth * 2.0), Vector3(i, 0.002, 0), Color(0.42, 0.44, 0.48))
	_sun(Vector3(-55, 28, 0), Color.WHITE, 1.15)
	_sky(Color(0.17, 0.18, 0.20), Color(0.75, 0.78, 0.85), 0.55)


func _solid(size: Vector3, at: Vector3, limit := false) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var mat := PhysicsMaterial.new()
	mat.friction = 1.0
	body.physics_material_override = mat
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	if limit:
		body.add_to_group(&"arena_limits")
	add_child(body)


# --- Scenery helpers -----------------------------------------------------------

func _box(size: Vector3, at: Vector3, color: Color, degrees := Vector3.ZERO) -> MeshInstance3D:
	return MeshKit.add(self, MeshKit.box(size), MeshKit.matte(color), at, degrees)


func _rod(from: Vector3, to: Vector3, radius: float, material: Material, sides := 8) -> MeshInstance3D:
	var mi := MeshKit.add(self, MeshKit.cylinder(radius, radius, from.distance_to(to), sides), material)
	var y := (to - from).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (from + to) * 0.5)
	return mi


func _textured(size: Vector2, at: Vector3, degrees: Vector3, texture: Texture2D, uv: Vector2, cutout := false, tint := Color.WHITE) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var m := StandardMaterial3D.new()
	m.albedo_texture = texture
	m.albedo_color = tint
	m.uv1_scale = Vector3(uv.x, uv.y, 1)
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if cutout:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return MeshKit.add(self, quad, m, at, degrees)


func _label(text: String, at: Vector3, degrees: Vector3, size: float, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Style.display_font()
	l.font_size = 96
	l.outline_size = 0
	l.pixel_size = size / 96.0
	l.modulate = color
	l.position = at
	l.rotation_degrees = degrees
	l.double_sided = false
	add_child(l)
	return l


func _sun(degrees: Vector3, color: Color, energy: float) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = degrees
	sun.light_color = color
	sun.light_energy = energy
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 16.0
	add_child(sun)
	# Shadows are the costly effect: the low quality level uses blob shadows only.
	var apply_shadows := func(_ticks: int) -> void: sun.shadow_enabled = Tuning.physics_quality > 0.5
	Platform.quality_applied.connect(apply_shadows)
	apply_shadows.call(0)


func _lamp(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.shadow_enabled = false
	add_child(lamp)
	return lamp


func _sky(background: Color, ambient: Color, energy: float, fog := 0.0) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = background
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = energy
	if fog > 0.0:
		env.fog_enabled = true
		env.fog_light_color = background
		env.fog_density = fog
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


## Rows of simple spectators, one draw call for bodies and one for heads.
func _crowd(rows: int, per_row: int, start_z: float, width: float, base_y: float, tint: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bodies := _multi(MeshKit.loft([[0, 0.17, 0.15], [0.35, 0.22, 0.15], [0.55, 0.10, 0.09]], 2.2, 8), rows * per_row)
	var heads := _multi(MeshKit.blob(0.10, 0.12, 0.10, 8, 5), rows * per_row)
	var shirts := [Color("a63d2f"), Color("d9a441"), Color("3f6c7a"), Color("ddd3bd"), Color("4a4360"), Color("6f7d4a"), Color("22252e")]
	var i := 0
	for r in rows:
		for k in per_row:
			var p := Vector3((k + 0.5) / per_row * width - width * 0.5 + rng.randf_range(-0.14, 0.14),
				base_y + r * 0.42 + rng.randf_range(-0.05, 0.05), start_z - r * 0.75)
			var turn := Basis(Vector3.UP, rng.randf_range(-0.4, 0.4))
			bodies.multimesh.set_instance_transform(i, Transform3D(turn, p))
			heads.multimesh.set_instance_transform(i, Transform3D(turn, p + Vector3(0, 0.66, 0.02)))
			var dim := lerpf(0.75, 0.32, r / maxf(rows - 1, 1))
			bodies.multimesh.set_instance_color(i, (shirts[rng.randi() % shirts.size()] as Color) * tint * dim)
			heads.multimesh.set_instance_color(i, Color("d79f7c").lerp(Color("7a4b35"), rng.randf()) * tint * dim)
			i += 1


func _multi(mesh: Mesh, count: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_to_group(&"crowd")
	add_child(node)
	return node


var _cheer := 0.0

## The crowd jumps when something happens.
func cheer(amount: float) -> void:
	_cheer = maxf(_cheer, amount)


func _process(dt: float) -> void:
	_t += dt
	_cheer = move_toward(_cheer, 0.0, dt * 0.6)
	for n in get_children():
		if n.is_in_group(&"crowd"):
			n.position.y = absf(sin(_t * (3.0 + _cheer * 6.0))) * (0.015 + 0.10 * _cheer)


static func _paint(size: int, pixel: Callable) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			img.set_pixel(x, y, pixel.call(x, y))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Seamless diamond wire mesh.
static func chain_link_texture(wire: Color) -> ImageTexture:
	return _paint(64, func(x: int, y: int) -> Color:
		var a := absf(fposmod(x + y, 64.0) - 32.0)
		var b := absf(fposmod(x - y, 64.0) - 32.0)
		var d := minf(a, b)
		return Color(wire.r, wire.g, wire.b, clampf(3.6 - d, 0.0, 1.0)))


static func brick_texture(brick: Color, mortar: Color) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var tones := {}
	return _paint(128, func(x: int, y: int) -> Color:
		var row := y / 16
		var shifted := (x + (16 if row % 2 else 0)) % 128
		if y % 16 < 2 or shifted % 32 < 2:
			return mortar
		var key := row * 10 + shifted / 32
		if not tones.has(key):
			tones[key] = rng.randf_range(-0.12, 0.10)
		var t: float = tones[key]
		return brick.lightened(t) if t > 0.0 else brick.darkened(-t))
