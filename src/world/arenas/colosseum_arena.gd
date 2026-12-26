class_name ColosseumArena
extends Arena
## Rome, late afternoon: hot sand, a stone wall, and fifty thousand people above it.

const SAND := "shader_type spatial;
render_mode specular_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 world;
vec3 ink(vec3 c, bool srgb) { return srgb ? pow(c, vec3(0.4545)) : c; }
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float broad = texture(noise, world.xz * vec2(0.05, 0.11)).r;
	float fine = texture(noise, world.xz * vec2(0.55, 1.3)).r;
	float tracks = smoothstep(0.52, 0.60, texture(noise, world.xz * vec2(0.18, 0.62) + 0.4).r);
	vec3 c = mix(vec3(0.36, 0.235, 0.125), vec3(0.54, 0.375, 0.21), broad * 0.7 + fine * 0.4);
	c = mix(c, vec3(0.27, 0.165, 0.085), tracks * 0.35);
	float old_blood = smoothstep(0.66, 0.74, texture(noise, world.xz * vec2(0.10, 0.24) + 0.17).r);
	c = mix(c, vec3(0.16, 0.030, 0.018), old_blood * 0.55);
	ALBEDO = ink(c, OUTPUT_IS_SRGB);
	ROUGHNESS = 1.0;
}"

const STANDS := "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 world;
vec3 ink(vec3 c, bool srgb) { return srgb ? pow(c, vec3(0.4545)) : c; }
float speck(vec2 p) { return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float h = world.y;
	float a = atan(world.x, -world.z);
	float sun = smoothstep(-0.9, 0.9, a);
	float n = texture(noise, vec2(a * 1.4, h * 0.21)).r;
	vec3 stone = mix(vec3(0.20, 0.125, 0.085), vec3(0.70, 0.50, 0.31), sun) * (0.75 + 0.5 * n);
	vec3 c = stone;
	if (h < 6.6) {
		// People: every row a little higher, nobody quite still.
		float row = floor(h * 3.1);
		vec2 g = vec2(a * 62.0 + mod(row, 2.0) * 0.5, h * 3.1);
		float who = speck(g + 0.01);
		float hop = 0.10 * sin(TIME * (3.0 + 3.0 * who) + who * 40.0);
		vec2 q = fract(g) - vec2(0.5, 0.42 + hop);
		float body = smoothstep(0.40, 0.30, length(q * vec2(1.0, 0.80) + vec2(0.0, 0.16)));
		float head = smoothstep(0.17, 0.12, length(q * vec2(1.0, 1.25) - vec2(0.0, 0.33)));
		vec3 tunic = who < 0.34 ? vec3(0.66, 0.58, 0.46) : (who < 0.55 ? vec3(0.45, 0.13, 0.085) : (who < 0.75 ? vec3(0.50, 0.36, 0.16) : vec3(0.17, 0.19, 0.25)));
		vec3 people = mix(stone * 0.16, tunic * mix(0.22, 0.78, sun) * (0.65 + 0.6 * n), body);
		people = mix(people, vec3(0.42, 0.24, 0.15) * mix(0.42, 1.15, sun), head);
		c = mix(people, stone * 0.8, smoothstep(0.03, 0.0, abs(fract(h * 0.31) - 0.5)));
	} else {
		// The upper arcade, sky behind it.
		vec2 u = vec2(fract(a * 7.0) - 0.5, (h - 6.6) / 3.0);
		float arch = step(length(vec2(u.x * 1.9, max(u.y - 0.52, 0.0) * 2.4)), 0.60) * step(0.10, u.y) * step(u.y, 0.86);
		c = mix(stone * 1.05, mix(vec3(0.93, 0.60, 0.33), vec3(0.50, 0.50, 0.60), smoothstep(7.0, 9.6, h)), arch);
		c *= 1.0 - 0.35 * smoothstep(0.93, 0.97, u.y) * step(u.y, 1.02);
	}
	// Dust in the air: the far side fades into the light.
	c = mix(c, vec3(0.82, 0.52, 0.29), 0.10 + 0.14 * smoothstep(3.0, 0.0, h));
	ALBEDO = ink(c, OUTPUT_IS_SRGB);
}"


func _init() -> void:
	half_length = 4.8
	rim_color = Color(1.0, 0.72, 0.42)
	rim_power = 0.80


func _decorate() -> void:
	var noise := StageArena._brush_noise()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 46)
	MeshKit.add(self, plane, _code(SAND, noise), Vector3(0, -0.001, -6))
	# Podium: the wall that keeps the beasts in, with bronze shields and red cloth.
	var stone := _worn(Color("b08a62"), Color("6b4c33"), 0.35, 0.95)
	var dark := _worn(Color("7d5b3f"), Color("46301f"), 0.5, 0.95)
	var radius := 9.2
	for i in range(-7, 8):
		var a := i * 0.165
		var at := Vector3(sin(a) * radius, 0, -cos(a) * radius + 2.2)
		var turn := Vector3(0, -rad_to_deg(a), 0)
		_slab(Vector3(1.56, 1.75, 0.35), at + Vector3.UP * 0.87, stone, turn)
		_slab(Vector3(1.60, 0.16, 0.55), at + Vector3.UP * 1.80, dark, turn)
		_slab(Vector3(1.60, 0.20, 0.48), at + Vector3.UP * 0.10, dark, turn)
		var front := at + Vector3(-sin(a), 0, cos(a)) * 0.20
		if i % 2 == 0:
			_slab(Vector3(0.62, 1.05, 0.03), front + Vector3.UP * 1.18, MeshKit.matte(Color("8e1f1b")), turn)
			_slab(Vector3(0.62, 0.07, 0.05), front + Vector3.UP * 1.70, MeshKit.matte(Color("c79a3c")), turn)
		else:
			var boss := MeshKit.add(self, MeshKit.cylinder(0.30, 0.34, 0.07, 24), _bronze(), front + Vector3.UP * 1.05, Vector3(90, 0, 0))
			boss.rotation_degrees = Vector3(90, -rad_to_deg(a), 0)
	# The gate the fighters come from.
	_slab(Vector3(2.3, 2.75, 0.5), Vector3(-3.4, 1.37, -6.35), stone, Vector3(0, 22, 0))
	_slab(Vector3(2.6, 0.22, 0.7), Vector3(-3.4, 2.80, -6.30), dark, Vector3(0, 22, 0))
	_slab(Vector3(1.36, 1.55, 0.06), Vector3(-3.30, 0.78, -6.10), MeshKit.matte(Color("1a100b")), Vector3(0, 22, 0))
	var vault := MeshKit.add(self, MeshKit.cylinder(0.68, 0.68, 0.06, 28), MeshKit.matte(Color("1a100b")), Vector3(-3.30, 1.55, -6.10))
	vault.rotation_degrees = Vector3(90, 22, 0)
	for k in 6:
		_rod(Vector3(-3.86 + k * 0.215, 0.0, -5.82 - k * 0.087), Vector3(-3.86 + k * 0.215, 1.72 + 0.42 * sin(PI * (k + 0.5) / 6.0), -5.82 - k * 0.087), 0.024, MeshKit.matte(Color("5b4a3c")), 6)
	var ring := CylinderMesh.new()
	ring.top_radius = 20.0
	ring.bottom_radius = 11.5
	ring.height = 8.0
	ring.radial_segments = 64
	ring.rings = 1
	ring.cap_top = false
	ring.cap_bottom = false
	var stands := MeshKit.add(self, ring, _code(STANDS, noise), Vector3(0, 5.8, 1.5))
	stands.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam(Vector3(5.5, 9.0, -6.5), Vector3(-0.8, 0.0, -1.2), 1.2, 3.4, Color(1.0, 0.72, 0.42), 0.30)
	_sun(Vector3(-34, 52, 0), Color("ffd3a2"), 1.0)
	_rim(Vector3(-16, 160, 0), Color("ffb878"), 0.45)
	_rim(Vector3(-12, -20, 0), Color("a9b4d8"), 0.14)
	_sky(Color("e0a56a"), Color("b99a86"), 0.38)


static func _bronze() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("b9853f")
	m.metallic = 0.55
	m.roughness = 0.38
	return m


func _code(code: String, noise: Texture2D) -> ShaderMaterial:
	var s := Shader.new()
	s.code = code
	var m := ShaderMaterial.new()
	m.shader = s
	m.set_shader_parameter(&"noise", noise)
	return m
