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
	var first := get_child_count()
	var i := 0
	for panel in _round(6.9, 1.42):
		var at: Vector3 = panel[0]
		var inward: Vector3 = panel[2]
		var turn := Vector3(0, panel[1], 0)
		var wide: float = panel[3] + 0.10
		_slab(Vector3(wide, 1.95, 0.35), at - inward * 0.175 + Vector3.UP * 0.97, stone, turn)
		_slab(Vector3(wide + 0.02, 0.18, 0.60), at - inward * 0.10 + Vector3.UP * 2.02, dark, turn)
		_slab(Vector3(wide, 0.16, 0.37), at - inward * 0.175 + Vector3.UP * 0.08, dark, turn)
		var beside := absf(inward.x) > 0.9
		if i % 2 == 0:
			_slab(Vector3(0.62, 1.05, 0.02), at + inward * 0.005 + Vector3.UP * 1.34, MeshKit.matte(Color("8e1f1b")), turn)
			_slab(Vector3(0.62, 0.07, 0.03), at + inward * 0.008 + Vector3.UP * 1.86, MeshKit.matte(Color("c79a3c")), turn)
		elif not beside:                 # Nothing sticks out where people are thrown.
			var boss := MeshKit.add(self, MeshKit.cylinder(0.30, 0.34, 0.07, 24), _bronze(), at + inward * 0.03 + Vector3.UP * 1.15)
			boss.basis = Basis(Vector3.UP, deg_to_rad(panel[1])) * Basis(Vector3.RIGHT, PI * 0.5)
		i += 1
	_no_shade(first)
	# The gate the fighters come from.
	var gate := Node3D.new()
	add_child(gate)
	gate.position = Vector3(-2.55, 0, -5.72)
	gate.rotation_degrees.y = 27
	var black := MeshKit.matte(Color("1a100b"))
	var iron := MeshKit.matte(Color("5b4a3c"))
	MeshKit.add(gate, MeshKit.box(Vector3(2.3, 2.75, 0.5)), stone, Vector3(0, 1.37, -0.12))
	MeshKit.add(gate, MeshKit.box(Vector3(2.6, 0.22, 0.7)), dark, Vector3(0, 2.80, -0.10))
	MeshKit.add(gate, MeshKit.box(Vector3(1.36, 1.55, 0.06)), black, Vector3(0, 0.78, 0.13))
	MeshKit.add(gate, MeshKit.cylinder(0.68, 0.68, 0.06, 28), black, Vector3(0, 1.55, 0.13), Vector3(90, 0, 0))
	for k in 6:
		var tall := 1.72 + 0.42 * sin(PI * (k + 0.5) / 6.0)
		MeshKit.add(gate, MeshKit.cylinder(0.024, 0.024, tall, 6), iron, Vector3(-0.56 + k * 0.224, tall * 0.5, 0.20))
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


var _fame: Node3D
var _known := ""


## The place knows him: his name on the cloths once he is a champion, his statue after fifty.
func honour(rank: int, name: String, body: BodyProfile, look: Build) -> void:
	var key := "%d %s" % [rank, look.to_dict() if rank >= 8 else {}]
	if key == _known:
		return
	_known = key
	if _fame:
		_fame.queue_free()
	_fame = Node3D.new()
	add_child(_fame)
	if rank < 4:
		return
	var spots := [[0.55, -6.72, 0.0], [-4.12, -3.45, 60.0], [4.12, -3.45, -60.0]]
	for i in (3 if rank >= 6 else 1):
		var cloth := Node3D.new()
		_fame.add_child(cloth)
		cloth.position = Vector3(spots[i][0], 2.45, spots[i][1])
		cloth.scale = Vector3.ONE * (0.92 if i == 0 else 0.62)
		cloth.rotation_degrees.y = spots[i][2]
		var dye := MeshKit.matte(Color("4b1748") if rank >= 9 else Color("8e1f1b"))
		var gold := MeshKit.matte(Color("d0a040"))
		var parts := [MeshKit.add(cloth, MeshKit.box(Vector3(2.05, 0.74, 0.02)), dye), MeshKit.add(cloth, MeshKit.box(Vector3(2.05, 0.045, 0.03)), gold, Vector3(0, 0.35, 0.003)),
			MeshKit.add(cloth, MeshKit.box(Vector3(2.05, 0.045, 0.03)), gold, Vector3(0, -0.35, 0.003))]
		for s: float in [-1.0, 1.0]:
			parts.append(MeshKit.add(cloth, MeshKit.cylinder(0.030, 0.030, 1.15, 8), MeshKit.matte(Color("5b4a3c")), Vector3(s * 1.04, 0.05, 0)))
			parts.append(MeshKit.add(cloth, MeshKit.blob(0.055, 0.055, 0.055, 10, 6), gold, Vector3(s * 1.04, 0.66, 0)))
		for mi: MeshInstance3D in parts:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var word := _label(name.to_upper(), Vector3(0, -0.01, 0.02), Vector3.ZERO, 0.52, Color("e9c56a"))
		word.reparent(cloth, false)
	if rank >= 8:
		_statue(body, look, rank)


## Marble, one arm to the sky, on a block with his number of men.
func _statue(body: BodyProfile, look: Build, rank: int) -> void:
	var at := Node3D.new()
	_fame.add_child(at)
	at.position = Vector3(2.55, 0, -5.05)
	at.rotation_degrees.y = -64
	var marble := StandardMaterial3D.new()
	marble.albedo_color = Color("c9b89a") if rank < 11 else Color("e0b04a")
	marble.roughness = 0.62
	marble.metallic_specular = 0.35
	var stone := _worn(Color("b9a283"), Color("77614a"), 0.6, 0.95)
	var s := body.scale
	var plain := look.copy()
	plain.muscle = maxf(plain.muscle, 0.85)
	plain.sash = -1
	var mesh := BodyMesh.create(body, plain, null)
	var arrays := mesh.surface_get_arrays(0)
	var p: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each := bones.size() / p.size()
	for side in 2:
		var sg := -1.0 if side == 0 else 1.0
		var first := BodyProfile.Seg.UPPER_ARM_L + side * 3
		var shoulder := Vector3(0, BodyMesh.SHOULDER, sg * 0.185) * s
		var far := deg_to_rad(-158.0) if side == 1 else deg_to_rad(16.0)
		for i in p.size():
			var much := 0.0
			for k in each:
				var bone := bones[i * each + k]
				if bone >= first and bone <= first + 2:
					much += weights[i * each + k]
			if much > 0.01:
				var turn := Basis(Vector3.RIGHT, far * smoothstep(0.0, 1.0, much))
				p[i] = shoulder + turn * (p[i] - shoulder)
				n[i] = turn * n[i]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = p
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
	var still := ArrayMesh.new()
	still.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	const BIG := 1.02
	var parts := [MeshKit.add(at, still, marble, Vector3(0, 0.58, 0)), MeshKit.add(at, Honours.crown_mesh(3 if rank == 11 else 2, 0.004), Honours._gold(), Vector3(-0.004, 0.58 + (BodyMesh.HEAD_Y + 0.055) * s * BIG, 0), Vector3(0, 0, 7)),
		MeshKit.add(at, MeshKit.box(Vector3(0.80, 0.42, 0.80)), stone, Vector3(0, 0.31, 0)), MeshKit.add(at, MeshKit.box(Vector3(0.96, 0.12, 0.96)), stone, Vector3(0, 0.06, 0)),
		MeshKit.add(at, MeshKit.box(Vector3(0.90, 0.07, 0.90)), stone, Vector3(0, 0.545, 0))]
	parts[0].scale = Vector3.ONE * BIG
	parts[1].scale = Vector3.ONE * s * BIG
	for mi: MeshInstance3D in parts:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func struck(side: float, power: float, _at: Vector3) -> void:
	_shudder(side, power)
	cheer(0.5 + 0.5 * power)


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
