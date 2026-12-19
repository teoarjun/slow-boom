shader_type spatial;
render_mode specular_disabled;
// The one toon material. Three flat light steps, a lit rim, saturated vertex colours.
// Vertex alpha picks the finish: 1 = matte, 0.5 = gloss (hard highlight), 0 = self-lit.
uniform float rim = 0.0;  // characters and props; walls would glow at a glancing view
varying vec4 tint;
void vertex() {
	tint = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
}
void fragment() {
	float glow = step(tint.a, 0.25);
	float gloss = step(tint.a, 0.75) * (1.0 - glow);
	ALBEDO = tint.rgb * (1.0 - glow);
	float edge = smoothstep(0.62, 0.70, 1.0 - max(dot(NORMAL, VIEW), 0.0));
	EMISSION = tint.rgb * glow * 1.15 + (tint.rgb * 0.5 + 0.12) * edge * max(rim, gloss * 0.5) * (1.0 - glow);
	ROUGHNESS = 1.0 - gloss * 0.8;
}
#include "res://shaders/toon_light.gdshaderinc"
