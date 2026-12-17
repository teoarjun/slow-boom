shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_opaque, shadows_disabled;
// Projected hologram: bright rims, moving scan lines, a soft flicker.
uniform vec3 col : source_color = vec3(0.3, 0.9, 0.95);
uniform float lines = 90.0;
uniform float fill = 0.3;
uniform float rim_power = 0.9;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
	float scan = 0.65 + 0.35 * sin(wp.y * lines - TIME * 5.0);
	float shade = fill * (0.5 + 1.2 * max(dot(NORMAL, normalize(vec3(0.3, 0.8, 0.5))), 0.0)) + rim * rim_power;
	ALBEDO = col * shade * scan * (0.94 + 0.06 * sin(TIME * 31.0));
}
