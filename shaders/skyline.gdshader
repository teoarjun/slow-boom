shader_type spatial;
render_mode unshaded, shadows_disabled;
// Far buildings: pale blue shapes with a simple window grid, fading into the haze.
uniform vec3 haze : source_color = vec3(0.8, 0.92, 1.0);
varying vec3 p;
varying vec3 n;
varying vec3 tint;
void vertex() { p = VERTEX; n = NORMAL; tint = pow(COLOR.rgb, vec3(2.2)); }
void fragment() {
	float u = dot(p, normalize(vec3(n.z, 0.0, -n.x) + vec3(0.0001, 0.0, 0.0)));
	vec2 f = fract(vec2(u * 0.4, p.y * 0.33));
	float win = step(0.3, f.x) * step(f.x, 0.7) * step(0.35, f.y) * step(f.y, 0.75) * step(abs(n.y), 0.5);
	vec3 c = tint * (n.x + n.z > 0.0 ? 1.0 : 0.9) * mix(1.0, 0.86, win);
	ALBEDO = mix(c, haze, smoothstep(24.0, -2.0, p.y) * 0.6);
}
