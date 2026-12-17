shader_type sky;
// Blue hour: deep blue above, a band of amber on the horizon, clouds lit from below.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 top : source_color = vec3(0.05, 0.09, 0.18);
uniform vec3 mid : source_color = vec3(0.22, 0.28, 0.42);
uniform vec3 glow : source_color = vec3(0.95, 0.55, 0.3);
uniform vec3 ground : source_color = vec3(0.05, 0.06, 0.09);
uniform vec3 glow_dir = vec3(0.3, 0.0, -1.0);
uniform float clouds = 0.6;
void sky() {
	vec3 d = normalize(EYEDIR);
	float h = max(d.y, 0.0);
	float side = 0.5 + 0.5 * dot(normalize(d.xz + vec2(0.0001)), normalize(glow_dir.xz));
	vec3 c = mix(mid, top, smoothstep(0.0, 0.55, h));
	c = mix(c, glow, exp(-h * 9.0) * mix(0.25, 1.0, side * side));
	vec2 uv = d.xz / (d.y + 0.16);
	float n = texture(grain, uv * vec2(0.07, 0.16)).r * 0.65 + texture(grain, uv * vec2(0.23, 0.41) + 0.3).r * 0.35;
	float k = smoothstep(0.46, 0.7, n) * clouds * smoothstep(0.02, 0.16, d.y);
	vec3 cc = mix(top * 1.5, glow * 0.75, exp(-h * 5.0) * side);
	c = mix(c, cc, k);
	COLOR = d.y < 0.0 ? mix(c, ground, smoothstep(0.0, -0.12, d.y)) : c;
}
