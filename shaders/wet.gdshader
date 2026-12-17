shader_type spatial;
// Rain-wet asphalt: puddles are smooth and mirror the dusk sky, the rest stays rough.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float wetness = 0.5;
varying vec3 wp;
varying vec3 tint;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tint = pow(COLOR.rgb, vec3(2.2));
}
void fragment() {
	float big = texture(grain, wp.xz * vec2(0.045, 0.028)).r;
	float fine = texture(grain, wp.xz * 0.45).r;
	float pud = smoothstep(0.5 - wetness * 0.2, 0.82 - wetness * 0.2, big) * (0.45 + 0.55 * wetness);
	ALBEDO = tint * (0.6 + fine * 0.8) * mix(1.0, 0.45, pud);
	ROUGHNESS = mix(0.62, 0.12, pud);
	SPECULAR = mix(0.35, 0.95, pud);
}
