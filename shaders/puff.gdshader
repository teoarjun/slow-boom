shader_type spatial;
render_mode unshaded, shadows_disabled;
// Chunky cartoon fire and smoke: solid balls in two flat tones, no transparency to overdraw.
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float up = dot(NORMAL, normalize((VIEW_MATRIX * vec4(0.35, 1.0, 0.25, 0.0)).xyz));
	ALBEDO = c * mix(0.62, 1.0, step(0.05, up)) + c * 0.25 * step(0.72, up);
}
