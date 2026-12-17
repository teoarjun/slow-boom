shader_type spatial;
render_mode specular_disabled;
// Dry cartoon asphalt: flat colour with a few large, soft patches.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
varying vec3 tint;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tint = pow(COLOR.rgb, vec3(2.2));
}
void fragment() {
	float big = texture(grain, wp.xz * vec2(0.05, 0.03)).r;
	ALBEDO = tint * (0.93 + 0.14 * smoothstep(0.46, 0.54, big));
	ROUGHNESS = 1.0;
}
