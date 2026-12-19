// Three flat light steps and a hard highlight, shared by every toon surface.
void light() {
	float d = dot(NORMAL, LIGHT);
	float ramp = 0.18 + 0.42 * smoothstep(-0.04, 0.02, d) + 0.40 * smoothstep(0.42, 0.48, d);
	DIFFUSE_LIGHT += ramp * mix(0.35, 1.0, smoothstep(0.35, 0.65, ATTENUATION)) * LIGHT_COLOR / PI;
	float h = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	SPECULAR_LIGHT += smoothstep(0.965, 0.975, h) * step(ROUGHNESS, 0.5) * 0.45 * LIGHT_COLOR / PI;
}
