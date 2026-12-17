shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_always, shadows_disabled;
// Clean projection that stays readable in daylight: flat blue body, white edges, crisp scan lines.
uniform vec3 col : source_color = vec3(0.10, 0.72, 1.0);
uniform float lines = 90.0;
uniform float fill = 0.3;
uniform float rim_power = 0.9;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float edge = smoothstep(0.45, 0.80, 1.0 - abs(dot(NORMAL, VIEW)));
	float tone = 0.45 + 0.35 * step(0.15, dot(NORMAL, normalize(vec3(0.3, 0.8, 0.5)))) + 0.2 * step(0.75, NORMAL.y);
	float y = wp.y * lines * 0.159 - TIME * 0.8;
	float w = fwidth(y);
	float line = smoothstep(0.5 - w, 0.5 + w, abs(fract(y) * 2.0 - 1.0));  // fades out before it can flicker
	line = mix(line, 0.5, clamp(w * 1.5, 0.0, 1.0));
	ALBEDO = mix(col * tone * (0.8 + 0.4 * line), vec3(0.85, 1.0, 1.0), edge * rim_power);
	ALPHA = clamp(fill + edge * rim_power, 0.0, 1.0);
}
