shader_type spatial;
render_mode cull_disabled;
// Meera's jacket. Vertex alpha: 1 = leather, 0.5 = zip metal, 0 = glowing piping.
uniform sampler2D albedo : source_color, filter_linear_mipmap;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap;
void fragment() {
	float leather = step(0.75, COLOR.a);
	float glow = step(COLOR.a, 0.25);
	vec3 base = mix(COLOR.rgb, texture(albedo, UV).rgb * COLOR.rgb, leather);
	ALBEDO = base * (1.0 - glow) * (FRONT_FACING ? 1.0 : 0.35);
	EMISSION = COLOR.rgb * glow * 1.3;
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), texture(bumps, UV).rgb, leather);
	ROUGHNESS = mix(0.35, 0.5, leather);
	SPECULAR = 0.45 * (1.0 - glow);
}
