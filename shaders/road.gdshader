shader_type spatial;
render_mode specular_disabled;
// Dry cartoon asphalt: flat colour with a few large, soft patches.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D shade : repeat_disable, filter_linear, hint_default_white;  // Level.bake_shade
uniform vec4 shade_area = vec4(0.0, 0.0, 1.0, 1.0);
uniform float shade_on = 0.0;
varying float sunlit;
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
	sunlit = mix(1.0, smoothstep(0.35, 0.65, texture(shade, (wp.xz - shade_area.xy) / shade_area.zw).r), shade_on);
}
void light() {
	// Real-time shadows of moving things and baked shade never stack.
	float lit = min(sunlit, smoothstep(0.35, 0.65, ATTENUATION));
	DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * mix(0.3, 1.0, lit) * LIGHT_COLOR / PI;
}
