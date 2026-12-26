shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx, shadows_disabled;

// Pools and splatters on the floor. INSTANCE_CUSTOM: x shape (0..3), y age 0..1, z opacity.
uniform sampler2D shapes : filter_linear_mipmap, repeat_disable;
uniform float soak = 0.0;       // 1 = sand: it drinks the blood, no mirror left.
varying flat vec4 data;

void vertex() { data = INSTANCE_CUSTOM; }

void fragment() {
	vec2 cell = vec2(mod(data.x, 2.0), floor(data.x / 2.0));
	float mask = texture(shapes, (UV + cell) * 0.5).r;
	float edge = smoothstep(0.34, 0.50, mask);
	float deep = smoothstep(0.45, 0.95, mask);
	vec3 wet = mix(vec3(0.26, 0.004, 0.005), vec3(0.055, 0.001, 0.002), deep);
	vec3 dry = mix(vec3(0.085, 0.008, 0.006), vec3(0.028, 0.004, 0.004), deep);
	vec3 color = mix(wet, dry, data.y);
	ALBEDO = OUTPUT_IS_SRGB ? pow(color, vec3(0.4545)) : color;
	ROUGHNESS = max(mix(0.10, 0.62, data.y), soak * 0.85);
	SPECULAR = mix(0.6, 0.08, soak);
	ALPHA = edge * data.z;
}
