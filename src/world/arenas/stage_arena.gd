class_name StageArena
extends Arena
## A great dark hall and one warm light: nothing to look at but the two of them.

const FLOOR := "shader_type spatial;
render_mode specular_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 world;
vec3 ink(vec3 c, bool srgb) { return srgb ? pow(c, vec3(0.4545)) : c; }
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float broad = texture(noise, world.xz * vec2(0.045, 0.16)).r;
	float brush = texture(noise, world.xz * vec2(0.16, 0.85)).r;
	float d = length(world.xz * vec2(0.86, 1.0)) + (broad - 0.5) * 0.9;
	float pool = smoothstep(4.7, 3.0, d);
	vec3 lit = mix(vec3(0.36, 0.255, 0.17), vec3(0.50, 0.375, 0.265), brush);
	vec3 dark = mix(vec3(0.0085, 0.0125, 0.043), vec3(0.015, 0.021, 0.064), brush);
	ALBEDO = ink(mix(dark, lit, pool), OUTPUT_IS_SRGB);
	ROUGHNESS = 1.0;
}"

const HALL := "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 world;
vec3 ink(vec3 c, bool srgb) { return srgb ? pow(c, vec3(0.4545)) : c; }
float speck(vec2 p) { return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float h = world.y;
	float a = atan(world.x, -world.z);
	float n = texture(noise, vec2(a * 0.7, h * 0.10)).r;
	vec3 c = mix(vec3(0.0050, 0.0080, 0.032), vec3(0.0016, 0.0026, 0.011), smoothstep(0.5, 9.0, h));
	c *= 0.75 + 0.55 * n;
	// Tiers of seats, and people too far to be anything but dots of colour.
	float tier = smoothstep(0.42, 0.5, abs(fract(h * 0.62) - 0.5));
	c *= 1.0 - 0.35 * tier;
	vec2 g = vec2(a * 46.0, h * 5.2);
	float who = speck(g);
	vec2 q = fract(g) - 0.5;
	float dot_ = smoothstep(0.30, 0.05, length(q * vec2(1.0, 1.2))) * step(0.70, who) * smoothstep(0.7, 1.4, h) * smoothstep(6.4, 4.2, h);
	c += dot_ * mix(vec3(0.012, 0.016, 0.045), vec3(0.055, 0.034, 0.030), step(0.93, who));
	// A few openings with warm light behind them.
	float door = smoothstep(0.030, 0.006, abs(fract(a * 1.7 + 0.31) - 0.5)) * smoothstep(2.9, 3.1, h) * smoothstep(4.6, 3.5, h);
	c += door * vec3(0.075, 0.040, 0.024) * (0.6 + 0.6 * smoothstep(4.0, 3.1, h));
	c = mix(c, vec3(0.0095, 0.0145, 0.052), 0.75 * smoothstep(1.9, -0.4, h));
	ALBEDO = ink(c, OUTPUT_IS_SRGB);
}"

var _haze: Array[MeshInstance3D] = []


func _init() -> void:
	half_length = 4.4
	plaster = Vector2(1.10, 1.10)
	rim_color = Color(0.42, 0.56, 1.0)
	rim_power = 0.95


func _decorate() -> void:
	var noise := _brush_noise()
	var floor_material := _shader(FLOOR, noise)
	var plane := PlaneMesh.new()
	plane.size = Vector2(44, 34)
	MeshKit.add(self, plane, floor_material, Vector3(0, -0.001, -4))
	var hall := CylinderMesh.new()
	hall.top_radius = 17.0
	hall.bottom_radius = 13.0
	hall.height = 13.0
	hall.radial_segments = 48
	hall.rings = 1
	hall.cap_top = false
	hall.cap_bottom = false
	var wall := MeshKit.add(self, hall, _shader(HALL, noise), Vector3(0, 6.0, 0))
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A padded barrier all round, the size of the light.
	var pad := _worn(Color("2c3350"), Color("171b2e"), 0.9, 0.8)
	var rail := _worn(Color("8a5a34"), Color("4c301c"), 1.2, 0.5, 0.15)
	var first := get_child_count()
	for panel in _round(5.2, 1.18):
		var at: Vector3 = panel[0]
		var turn := Vector3(0, panel[1], 0)
		var side := (0 if at.x < 0.0 else 1) if absf(panel[2].x) > 0.9 else -1
		for part: Array in [[Vector3(panel[3] - 0.03, 1.14, 0.16), 0.08, 0.57, pad], [Vector3(panel[3] + 0.05, 0.09, 0.22), 0.09, 1.18, rail]]:
			var node := _slab(part[0], at - panel[2] * part[1] + Vector3.UP * part[2], part[3], turn)
			if side >= 0:
				_loose.append([node, node.position, side])
	_no_shade(first)
	_beam(Vector3(0.0, 9.5, -1.6), Vector3(0.0, 0.0, -0.9), 0.55, 4.1, Color(0.26, 0.36, 0.80), 0.55)
	_beam(Vector3(0.4, 9.5, -1.8), Vector3(0.0, 0.0, -0.7), 0.30, 2.5, Color(0.85, 0.66, 0.50), 0.26)
	var soft := _soft_disc()
	for i in 4:                        # Few and wide: phones pay for every layer.
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_texture = soft
		m.albedo_color = Color(0.20, 0.27, 0.55, 0.075)
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.disable_receive_shadows = true
		var quad := QuadMesh.new()
		quad.size = Vector2(9.5, 2.3)
		var mi := MeshKit.add(self, quad, m, Vector3(-9.0 + i * 5.2, 0.75 + 0.35 * (i % 3), -3.4 - (i % 2) * 1.6))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_haze.append(mi)
	_motes()
	_sun(Vector3(-52, 34, 0), Color("ffd9ae"), 0.98)
	_rim(Vector3(-18, 158, 0), Color("6f8dff"), 0.45)
	_rim(Vector3(-10, -8, 0), Color("8fa4e8"), 0.16)
	_sky(Color("0a1026"), Color("6d7cc6"), 0.27)


func struck(side: float, power: float, _at: Vector3) -> void:
	_shudder(side, power)


func thump(_side: float) -> Array:
	return [&"shield", 0.9, 0.55]


## Dust hanging in the light.
func _motes() -> void:
	var p := CPUParticles3D.new()
	p.amount = 46
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(4.2, 1.7, 1.6)
	p.position = Vector3(0, 1.8, -0.6)
	p.gravity = Vector3(0.012, -0.010, 0)
	p.initial_velocity_min = 0.01
	p.initial_velocity_max = 0.05
	p.spread = 180.0
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.0
	var dot := QuadMesh.new()
	dot.size = Vector2(0.017, 0.017)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _soft_disc()
	m.albedo_color = Color(1.0, 0.90, 0.76, 0.42)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dot.material = m
	p.mesh = dot
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


func _process(dt: float) -> void:
	super(dt)
	for i in _haze.size():
		_haze[i].position.x = fposmod(_haze[i].position.x + 9.0 + dt * (0.10 + 0.04 * (i % 3)), 21.0) - 9.0 if _haze[i].position.x < 12.0 else -9.0


func _shader(code: String, noise: Texture2D) -> ShaderMaterial:
	var s := Shader.new()
	s.code = code
	var m := ShaderMaterial.new()
	m.shader = s
	m.set_shader_parameter(&"noise", noise)
	return m


static var _noise_texture: ImageTexture
static var _disc_texture: ImageTexture


static func _brush_noise() -> ImageTexture:
	if _noise_texture == null:
		var n := FastNoiseLite.new()
		n.seed = 21
		n.frequency = 0.022
		n.fractal_octaves = 5
		var img := n.get_seamless_image(256, 256)
		img.generate_mipmaps()
		_noise_texture = ImageTexture.create_from_image(img)
	return _noise_texture


static func _soft_disc() -> ImageTexture:
	if _disc_texture == null:
		_disc_texture = _paint(64, func(x: int, y: int) -> Color:
			var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
			return Color(1, 1, 1, pow(clampf(1.0 - d, 0.0, 1.0), 1.7)))
	return _disc_texture
