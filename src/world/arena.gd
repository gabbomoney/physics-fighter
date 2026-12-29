class_name Arena
extends Node3D
## Base arena: a physical floor at y = 0 and invisible limits. Subclasses only add
## scenery and light; gameplay is identical everywhere except for the usable length.

const IDS: Array[StringName] = [&"cage", &"ring", &"alley", &"stage", &"palenque", &"depot"]
const NAMES: Array[String] = ["Gabbia", "Ring", "Vicolo", "Arena", "Palenque", "Deposito 13"]
const BLURBS: Array[String] = [
	"Rete metallica e luci bianche. Spazio largo.",
	"Corde, angoli e folla. Spazio stretto: si combatte vicini.",
	"Asfalto bagnato e neon. Nessun arbitro.",
	"Buio, un solo faro e migliaia di occhi.",
	"Messico. Pali, rete arrugginita, paglia e scommesse.",
	"Russia. Container, fuoco nei bidoni, neve dal tetto."]

@export var half_length := 5.0
@export var half_depth := 2.2
## Light that outlines the fighters from behind.
var rim_color := Color(0.60, 0.70, 1.0)
var rim_power := 0.55
var exposure := 1.0

var _t := 0.0
## Inner face of the side walls, the same for everybody in the place (m from the centre).
static var limit := 5.0
static var soft := false               ## Ropes: they give, and throw back.
static var _press := [Vector2.ZERO, Vector2.ZERO]     ## Left, right: depth and place (z) of who leans there.
@export var elastic := false
## How high blood can stick on the left and on the right side (m). 0 = it goes through.
var plaster := Vector2(1.9, 1.9)
static var stains := Vector2(1.9, 1.9)


## Somebody is leaning on a side.
static func press(side: float, depth: float, z: float) -> void:
	var k := 0 if side < 0.0 else 1
	if depth > _press[k].x:
		_press[k] = Vector2(depth, z)


## A body has just met one side. power 0..1. Subclasses shake, rattle, sound the alarm.
func struck(_side: float, _power: float, _at: Vector3) -> void:
	pass


## What it sounds like: [id, volume, pitch].
func thump(_side: float) -> Array:
	return [&"fall", 1.0, 0.8]


static func create(id: StringName) -> Arena:
	match id:
		&"cage": return CageArena.new()
		&"ring": return RingArena.new()
		&"alley": return AlleyArena.new()
		&"stage": return StageArena.new()
		&"palenque": return PalenqueArena.new()
		&"depot": return DepotArena.new()
		&"colosseum": return ColosseumArena.new()
	return Arena.new()


func _ready() -> void:
	BodyVisual.rim = [Vector3(rim_color.r, rim_color.g, rim_color.b), rim_power]
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	limit = half_length
	soft = elastic
	stains = Vector2.ZERO if elastic else plaster
	_press = [Vector2.ZERO, Vector2.ZERO]
	_solid(Vector3(half_length * 2.0 + 12.0, 0.5, 14.0), Vector3(0, -0.25, 0))
	# The sides are where each place draws its walls; front and back only keep bodies on the strip.
	for s: float in [-1.0, 1.0]:
		_side(s)
		_solid(Vector3(half_length * 2.0, 4.0, 0.5), Vector3(0, 2.0, s * (half_depth + 0.25)), true)
	_decorate()
	_weld()


## Hundreds of little boxes and rods are hundreds of orders for the graphics card, three
## times each with light and shadow. What never moves becomes one piece for each material.
func _weld() -> void:
	var moving := {}
	for one in _loose:
		moving[one[0]] = true
	for mi in _flashes:
		moving[mi] = true
	for mi in _alive():
		moving[mi] = true
	var groups := {}
	_gather(self, Transform3D.IDENTITY, moving, groups)
	for key: String in groups:
		var pieces: Array = groups[key]
		if pieces.size() < 2:
			continue
		var st := SurfaceTool.new()
		var first: MeshInstance3D = pieces[0][0]
		for piece: Array in pieces:
			var mesh: Mesh = piece[0].mesh
			for k in mesh.get_surface_count():
				st.append_from(mesh, k, piece[1])
		var whole := MeshInstance3D.new()
		whole.mesh = st.commit()
		whole.material_override = first.material_override
		whole.cast_shadow = first.cast_shadow
		add_child(whole)
		for piece: Array in pieces:
			piece[0].get_parent().remove_child(piece[0])
			piece[0].queue_free()


## Meshes a subclass moves by itself.
func _alive() -> Array:
	return []


func _gather(from: Node3D, at: Transform3D, moving: Dictionary, groups: Dictionary) -> void:
	for n in from.get_children():
		if not n is Node3D or n.get_script() != null or moving.has(n) or n is CollisionObject3D:
			continue
		var here: Transform3D = at * (n as Node3D).transform
		_gather(n, here, moving, groups)
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or mi.get_child_count() > 0 or here.basis.determinant() <= 0.0:
			continue
		var m := mi.material_override as StandardMaterial3D
		if m == null or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.next_pass or mi.mesh is PlaneMesh:
			continue
		var key := "%s|%s|%.2f|%.2f|%.2f|%d|%d|%s|%s|%d" % [m.albedo_color, m.albedo_texture.get_rid() if m.albedo_texture else null, m.roughness, m.metallic, m.metallic_specular,
			m.shading_mode, m.diffuse_mode, m.uv1_scale, m.uv1_world_triplanar, mi.cast_shadow]
		if not groups.has(key):
			groups[key] = []
		groups[key].append([mi, here])


## What stops a body on one side.
func _side(s: float) -> void:
	_solid(Vector3(0.5, 4.0, 14.0), Vector3(s * (half_length + 0.25 + (0.45 if elastic else 0.0)), 2.0, 0), true)


## A wall that runs behind the fighters and comes round on both sides toward the camera:
## [centre of the inner face, turn in degrees, inward direction], one for each panel.
func _round(behind: float, step: float, front := 5.2) -> Array[Array]:
	var line: Array[Vector3] = []
	var from := -0.5
	for i in 12:
		line.append(Vector3(-half_length, 0, lerpf(front, from, i / 12.0)))
	for i in 61:
		var a := lerpf(-PI * 0.5, PI * 0.5, i / 60.0)
		line.append(Vector3(sin(a) * half_length, 0, from - cos(a) * (behind + from)))
	for i in range(1, 13):
		line.append(Vector3(half_length, 0, lerpf(from, front, i / 12.0)))
	var out: Array[Array] = []
	var last := line[0]
	for p in line:
		if p.distance_to(last) < step:
			continue
		var t := (p - last).normalized()
		out.append([(p + last) * 0.5, rad_to_deg(atan2(-t.z, t.x)), Vector3(-t.z, 0, t.x), p.distance_to(last)])
		last = p
	return out


## Walls that come round toward the camera would put half the fight in the dark.
func _no_shade(from: int) -> void:
	for i in range(from, get_child_count()):
		var node := get_child(i) as GeometryInstance3D
		if node and absf(node.position.x) > half_length - 0.9:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Panels that jump when hit: [node, where it belongs, side].
var _loose: Array[Array] = []
var _jolt := [0.0, 0.0]
var _jolt_age := [9.0, 9.0]


func _shudder(side: float, power: float) -> void:
	var k := 0 if side < 0.0 else 1
	_jolt[k] = power
	_jolt_age[k] = 0.0


func _shake_loose(dt: float) -> void:
	for k in 2:
		if _jolt_age[k] > 1.6:
			continue
		_jolt_age[k] += dt
		var push: float = (-1.0 if k == 0 else 1.0) * _jolt[k] * 0.11 * sin(_jolt_age[k] * 26.0 + 0.6) * exp(-_jolt_age[k] * 4.5)
		for one in _loose:
			if one[2] == k:
				one[0].position.x = one[1].x + push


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
	sun.directional_shadow_max_distance = 13.0
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 1.4
	add_child(sun)
	sun.shadow_enabled = true         # Always: see Platform._process.


## Light from behind: separates the fighters from the background and models muscles.
func _rim(degrees: Vector3, color: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = degrees
	light.light_color = color
	light.light_energy = energy
	light.shadow_enabled = false
	add_child(light)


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
	# Highlights roll off gently: burnt skin looks like plastic.
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR if RenderingServer.get_current_rendering_method() == "gl_compatibility" else Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = exposure
	env.tonemap_white = 6.0
	if fog > 0.0:
		env.fog_enabled = true
		env.fog_light_color = background
		env.fog_density = fog
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


## Physical-looking floor or wall: worn colour, uneven gloss.
func _worn(color: Color, grime: Color, tiles: float, rough := 0.85, shine := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.WHITE
	m.albedo_texture = _worn_texture(color, grime)
	m.roughness = rough
	m.metallic_specular = 0.3 + shine
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * tiles
	return m


static var _worn_cache := {}


static func _worn_texture(color: Color, grime: Color) -> ImageTexture:
	var key := color.to_html() + grime.to_html()
	if _worn_cache.has(key):
		return _worn_cache[key]
	var broad := FastNoiseLite.new()
	broad.seed = 3
	broad.frequency = 0.018
	broad.fractal_octaves = 5
	var fine := FastNoiseLite.new()
	fine.seed = 9
	fine.frequency = 0.32
	var a := broad.get_seamless_image(128, 128)
	var b := fine.get_seamless_image(128, 128)
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			var t := smoothstep(0.45, 0.95, a.get_pixel(x, y).r)
			var k := 0.90 + 0.20 * b.get_pixel(x, y).r
			var c := color.lerp(grime, t * 0.75)
			img.set_pixel(x, y, Color(c.r * k, c.g * k, c.b * k))
	img.generate_mipmaps()
	_worn_cache[key] = ImageTexture.create_from_image(img)
	return _worn_cache[key]


func _slab(size: Vector3, at: Vector3, material: Material, degrees := Vector3.ZERO) -> MeshInstance3D:
	return MeshKit.add(self, MeshKit.box(size), material, at, degrees)


## Visible beam from a spotlight.
func _beam(from: Vector3, to: Vector3, top: float, bottom: float, color: Color, strength: float) -> void:
	var mi := _rod(from, to, 1.0, null, 20)
	var cone := CylinderMesh.new()
	cone.top_radius = bottom
	cone.bottom_radius = top
	cone.height = from.distance_to(to)
	cone.radial_segments = 20
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	mi.mesh = cone
	var shader := Shader.new()
	shader.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled; uniform vec3 tint; uniform float power; void fragment() { float f = pow(abs(dot(NORMAL, VIEW)), 2.2); ALBEDO = tint; ALPHA = f * power * smoothstep(0.98, 0.35, 1.0 - UV.y); }"
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter(&"tint", Vector3(color.r, color.g, color.b))
	m.set_shader_parameter(&"power", strength)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Rows of simple spectators, one draw call for bodies and one for heads.
func _crowd(rows: int, per_row: int, start_z: float, width: float, base_y: float, tint: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bodies := _multi(MeshKit.loft([[0, 0.15, 0.13], [0.30, 0.20, 0.13], [0.44, 0.23, 0.12], [0.52, 0.16, 0.10], [0.56, 0.06, 0.06], [0.62, 0.055, 0.055]], 2.2, 8), rows * per_row)
	var heads := _multi(MeshKit.blob(0.082, 0.112, 0.092, 8, 6), rows * per_row)
	var shirts := [Color("6e3b34"), Color("8a7a5c"), Color("3d4c58"), Color("a39d90"), Color("3b3a48"), Color("55583f"), Color("23252b")]
	var i := 0
	for r in rows:
		for k in per_row:
			var p := Vector3((k + 0.5) / per_row * width - width * 0.5 + rng.randf_range(-0.14, 0.14),
				base_y + r * 0.42 + rng.randf_range(-0.05, 0.05), start_z - r * 0.75)
			var turn := Basis(Vector3.UP, rng.randf_range(-0.4, 0.4))
			bodies.multimesh.set_instance_transform(i, Transform3D(turn, p))
			heads.multimesh.set_instance_transform(i, Transform3D(turn, p + Vector3(0, 0.66, 0.02)))
			var dim := lerpf(0.30, 0.07, r / maxf(rows - 1, 1))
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
var _flashes: Array[MeshInstance3D] = []

## The crowd jumps when something happens.
func cheer(amount: float) -> void:
	_cheer = maxf(_cheer, amount)


func _add_flashes(count: int, z: float, width: float, base_y: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in count:
		var mi := MeshKit.add(self, MeshKit.blob(0.05, 0.05, 0.05, 6, 4), MeshKit.glow(Color(0.9, 0.95, 1.0), 2.2),
			Vector3(rng.randf_range(-width, width) * 0.5, base_y + rng.randf_range(0.7, 2.4), z - rng.randf_range(0.0, 3.0)))
		mi.visible = false
		_flashes.append(mi)


func _process(dt: float) -> void:
	_t += dt
	_shake_loose(dt)
	for mi in _flashes:
		mi.visible = randf() < dt * (0.10 + 1.6 * _cheer)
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
