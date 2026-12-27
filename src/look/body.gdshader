shader_type spatial;
render_mode cull_back;

// UV  = body atlas (blood and bruises are painted here while fighting)
// COLOR.rgb = base colour, COLOR.a = material: 1 skin, 0.6 leather, 0.3 cloth, 0.1 hair
//
// Painted light: the shadow side keeps its colour, the edge of the light on skin glows
// red, broad strokes break up the surface, and a coloured rim cuts the figure out.
uniform sampler2D blood_map : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform sampler2D bruise_map : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D paint_map : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform sampler2D cloth_map : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float sweat : hint_range(0.0, 1.0) = 0.15;
uniform float flush : hint_range(0.0, 1.0) = 0.0;
uniform vec3 rim_color = vec3(0.55, 0.68, 1.0);
uniform float rim_power = 0.55;

// The vest: how far (metres) a point of the torso is inside the cloth. UV gives angle and height.
float vest(vec2 uv) {
	float a = (uv.x - 0.75) * 12.56637;
	float y = 0.86 + uv.y * 1.56;
	float wide = y < 1.45 ? 0.187 : (y < 1.495 ? mix(0.187, 0.152, (y - 1.45) / 0.045) : mix(0.152, 0.082, (y - 1.495) / 0.035));
	float z = pow(abs(sin(a)), 0.86) * wide;
	float arm = mix(0.215, 0.132, smoothstep(1.335, 1.435, y)) - z;
	float low = cos(a) > 0.0 ? 1.418 : 1.462;
	float neck = max(low + 0.085 * pow(z / 0.076, 2.6) - y, z - 0.076);
	return min(arm, neck);
}

// Two fresh blows, one on the head and one on the trunk, in the space of the world: where
// (w = how wide), which way (w = how deep), and the wave that runs away from there
// (x = height, y = phase). Skin gives, then comes back.
uniform vec4 blow_at[2];
uniform vec4 blow_way[2];
uniform vec2 blow_wave[2];

varying float is_skin;
varying float gloss;

// The browser renderer works in sRGB, the others in linear light. Colours are written as
// they should look (tone) or as physical amounts (ink) and brought to the right space.
vec3 tone(vec3 c, bool srgb) { return srgb ? c : pow(c, vec3(2.2)); }
vec3 ink(vec3 c, bool srgb) { return srgb ? pow(c, vec3(0.4545)) : c; }

void vertex() {
	for (int i = 0; i < 2; i++) {
		if (blow_at[i].w <= 0.0) continue;
		vec3 off = VERTEX - blow_at[i].xyz;
		float r = blow_at[i].w;
		float d2 = dot(off, off) / (r * r);
		if (d2 > 9.0) continue;
		float w = exp(-d2);
		float d = sqrt(d2);
		// A dent under the knuckles, a swelling around it.
		float deep = blow_way[i].w * w * (1.0 - 0.45 * d2);
		float wave = blow_wave[i].x * exp(-0.55 * d2) * sin(d * 5.0 - blow_wave[i].y) * smoothstep(0.0, 0.6, d);
		vec3 slope = -2.0 * off / (r * r) * w * blow_way[i].w;
		VERTEX += blow_way[i].xyz * deep + NORMAL * wave;
		NORMAL = normalize(NORMAL - slope * dot(blow_way[i].xyz, NORMAL) + off / r * wave * 6.0);
	}
}

void fragment() {
	float inside = 1.0;
	if (COLOR.a > 0.255 && COLOR.a < 0.285) {
		inside = vest(UV);
		if (inside < 0.0) discard;
	}
	float skin = smoothstep(0.85, 0.95, COLOR.a);
	float leather = smoothstep(0.45, 0.55, COLOR.a) * (1.0 - skin);
	float hair = 1.0 - smoothstep(0.12, 0.2, COLOR.a);
	float g = texture(grain, UV * vec2(9.0, 5.0)).r;
	float fine = texture(grain, UV * vec2(44.0, 26.0)).r;
	float stroke = texture(grain, UV * vec2(3.1, 4.3) + texture(grain, UV * 2.0).rr * 0.12).r;
	vec4 paint = texture(paint_map, UV);
	vec2 marks = vec2(texture(blood_map, UV).r, texture(bruise_map, UV).r);       // blood, bruise
	vec3 base = tone(COLOR.rgb, OUTPUT_IS_SRGB);
	base = mix(vec3(dot(base, vec3(0.3, 0.59, 0.11))), base, mix(1.02, 1.10, skin));
	base *= mix(1.0, 0.93, skin);
	base *= mix(vec3(0.965), vec3(1.035), smoothstep(0.35, 0.65, stroke));
	base *= mix(1.0, mix(0.92, 1.06, fine), mix(1.0, 0.25, skin));
	// Blood under the skin: red cheeks and knuckles, purple swelling.
	base = mix(base, base * vec3(1.12, 0.86, 0.82), skin * (0.06 + 0.03 * g + 0.40 * flush));
	base = mix(base, paint.rgb, paint.a * skin);
	float cloth = smoothstep(0.20, 0.26, COLOR.a) * (1.0 - smoothstep(0.34, 0.42, COLOR.a));
	vec4 print = texture(cloth_map, UV);
	base = mix(base, print.rgb * mix(0.88, 1.06, fine), print.a * cloth);
	base *= mix(0.62, 1.0, smoothstep(0.0055, 0.0070, inside));      // Bound edges of the vest.
	float bruise = marks.g * skin * smoothstep(0.1, 0.7, marks.g + g * 0.25);
	base = mix(base, base * vec3(0.58, 0.30, 0.42), bruise * 0.85);

	float wet = skin * sweat;
	// Blood: thick where the mask is strong, feathered by the grain, darker as it dries.
	float edge = marks.r + (g - 0.5) * 0.38 * smoothstep(0.02, 0.3, marks.r);
	float cover = smoothstep(0.20, 0.46, edge);
	vec3 fresh = ink(mix(vec3(0.30, 0.004, 0.004), vec3(0.085, 0.002, 0.003), smoothstep(0.4, 1.0, edge)), OUTPUT_IS_SRGB);
	vec3 soaked = mix(fresh * 0.62, base * vec3(0.30, 0.02, 0.02) + vec3(0.05, 0.0, 0.0), 0.35);
	vec3 blood = mix(soaked, fresh, max(skin, leather));
	base = mix(base, blood, cover * 0.94);

	is_skin = skin * (1.0 - cover);
	gloss = max(max(0.16 * skin + 0.40 * wet, 0.55 * leather), max(0.20 * hair, 0.75 * cover * max(skin, leather)));
	ALBEDO = base;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	// The rim comes from behind and above, broken by the strokes.
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(0.52, 0.12, facing + (stroke - 0.5) * 0.12) * smoothstep(-0.55, 0.65, dot(NORMAL, up));
	EMISSION = rim * rim_power * rim_color * (0.10 + 0.55 * base);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// Wide, soft edge between light and shade.
	float lit = smoothstep(-0.22, 0.80, ndl);
	float cast = mix(ATTENUATION, smoothstep(0.0, 1.0, ATTENUATION), 0.5);
	vec3 tone = vec3(lit * cast);
	// Light bleeding through skin where it turns away.
	float turn = lit * (1.0 - lit) * 4.0;
	tone += is_skin * turn * cast * vec3(0.10, 0.018, 0.006);
	DIFFUSE_LIGHT += tone * LIGHT_COLOR / PI;
	float shine = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), 26.0);
	SPECULAR_LIGHT += smoothstep(0.25, 0.75, shine) * gloss * cast * LIGHT_COLOR / PI * 0.42;
}
