shader_type spatial;
render_mode specular_schlick_ggx, cull_back;

// UV  = body atlas (blood and bruises are painted here while fighting)
// COLOR.rgb = base colour, COLOR.a = material: 1 skin, 0.6 leather, 0.3 cloth, 0.1 hair
uniform sampler2D blood_map : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform sampler2D paint_map : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform sampler2D cloth_map : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float sweat : hint_range(0.0, 1.0) = 0.15;
uniform float flush : hint_range(0.0, 1.0) = 0.0;

varying vec3 bind_normal;

vec3 to_linear(vec3 c) { return pow(c, vec3(2.2)); }

void fragment() {
	float skin = smoothstep(0.85, 0.95, COLOR.a);
	float leather = smoothstep(0.45, 0.55, COLOR.a) * (1.0 - skin);
	float hair = 1.0 - smoothstep(0.12, 0.2, COLOR.a);
	float g = texture(grain, UV * vec2(9.0, 5.0)).r;
	float fine = texture(grain, UV * vec2(44.0, 26.0)).r;
	vec4 paint = texture(paint_map, UV);
	vec3 marks = texture(blood_map, UV).rgb;       // r blood, g bruise, b drying
	vec3 base = to_linear(COLOR.rgb);
	base = mix(vec3(dot(base, vec3(0.3, 0.59, 0.11))), base, mix(1.0, 0.80, skin));
	base *= mix(0.95, 1.05, g);
	base *= mix(1.0, mix(0.90, 1.08, fine), mix(1.0, 0.35, skin));
	// Blood under the skin: red cheeks and knuckles, purple swelling.
	base = mix(base, base * vec3(1.22, 0.78, 0.74), skin * (0.05 + 0.10 * g + 0.40 * flush));
	base = mix(base, paint.rgb, paint.a * skin);
	float cloth = smoothstep(0.20, 0.26, COLOR.a) * (1.0 - smoothstep(0.34, 0.42, COLOR.a));
	vec4 print = texture(cloth_map, UV);
	base = mix(base, print.rgb * mix(0.88, 1.06, fine), print.a * cloth);
	float bruise = marks.g * skin * smoothstep(0.1, 0.7, marks.g + g * 0.25);
	base = mix(base, base * vec3(0.58, 0.30, 0.42), bruise * 0.85);

	float rough = mix(0.88, 0.58, skin);
	rough = mix(rough, 0.42, leather);
	rough = mix(rough, 0.62, hair);
	float wet = skin * sweat;
	rough = mix(rough, 0.24 + 0.22 * fine, wet);

	// Blood: thick where the mask is strong, feathered by the grain, darker as it dries.
	float edge = marks.r + (g - 0.5) * 0.38 * smoothstep(0.02, 0.3, marks.r);
	float cover = smoothstep(0.20, 0.46, edge);
	vec3 fresh = mix(vec3(0.30, 0.004, 0.004), vec3(0.085, 0.002, 0.003), smoothstep(0.4, 1.0, edge));
	vec3 soaked = mix(fresh * 0.62, base * vec3(0.30, 0.02, 0.02) + vec3(0.05, 0.0, 0.0), 0.35);
	vec3 blood = mix(soaked, fresh, max(skin, leather));
	base = mix(base, blood, cover * 0.94);
	rough = mix(rough, mix(0.62, 0.16, max(skin, leather)), cover);

	ALBEDO = base;
	ROUGHNESS = rough;
	SPECULAR = mix(0.32, 0.55, max(max(wet, cover), leather));
	// Cheap translucency: light bleeds warm around thin edges.
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = base * vec3(0.42, 0.24, 0.18) * rim * skin * (1.0 - cover);
}
