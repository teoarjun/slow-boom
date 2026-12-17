shader_type sky;
// Cartoon day: clean three-colour gradient, a soft sun and flat two-tone clouds.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 top : source_color = vec3(0.13, 0.5, 0.95);
uniform vec3 mid : source_color = vec3(0.5, 0.82, 1.0);
uniform vec3 glow : source_color = vec3(1.0, 0.88, 0.62);
uniform vec3 sun_dir = vec3(0.4, 0.5, -0.7);
uniform float clouds = 0.6;
void sky() {
	vec3 d = normalize(EYEDIR);
	float h = max(d.y, 0.0);
	vec3 c = mix(mid, top, smoothstep(0.05, 0.6, h));
	c = mix(c, glow, exp(-h * 7.0) * 0.85);
	float s = max(dot(d, normalize(sun_dir)), 0.0);
	c += vec3(1.0, 0.9, 0.65) * (smoothstep(0.9975, 0.9985, s) * 0.9 + pow(s, 24.0) * 0.18);
	vec2 uv = d.xz / (d.y + 0.22);
	float n = texture(grain, uv * vec2(0.05, 0.09)).r * 0.75 + texture(grain, uv * vec2(0.17, 0.26) + 0.3).r * 0.25;
	float fade = smoothstep(0.03, 0.14, d.y) * clouds;
	c = mix(c, vec3(0.82, 0.91, 1.0), smoothstep(0.50, 0.54, n) * fade);
	c = mix(c, vec3(1.0), smoothstep(0.56, 0.60, n) * fade);
	COLOR = c;
}
