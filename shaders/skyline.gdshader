shader_type spatial;
render_mode unshaded, shadows_disabled;
// Far buildings: dark silhouettes with a grid of lit windows. One draw call, no lights.
uniform vec3 haze : source_color = vec3(0.35, 0.33, 0.42);
uniform float lit = 0.3;
varying vec3 p;
varying vec3 n;
varying vec3 tint;
float hash(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { p = VERTEX; n = NORMAL; tint = pow(COLOR.rgb, vec3(2.2)); }
void fragment() {
	float u = dot(p, normalize(vec3(n.z, 0.0, -n.x) + vec3(0.0001, 0.0, 0.0)));
	vec2 g = vec2(u * 0.62, p.y * 0.5);
	vec2 c = floor(g);
	vec2 f = fract(g);
	float on = step(1.0 - lit, hash(c + floor(tint.r * 900.0)));
	on *= step(0.25, f.x) * step(f.x, 0.75) * step(0.3, f.y) * step(f.y, 0.75) * step(abs(n.y), 0.5);
	vec3 w = mix(vec3(1.0, 0.56, 0.2), vec3(0.45, 0.75, 1.0), step(0.82, hash(c.yx)));
	ALBEDO = mix(tint, haze, smoothstep(26.0, -2.0, p.y) * 0.75) + w * on * (0.35 + 0.5 * hash(c + 3.0));
}
