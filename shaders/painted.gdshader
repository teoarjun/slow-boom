shader_type spatial;
render_mode specular_disabled;
// surface.gdshader for sculpted models: colour and finish come from a painted texture, not vertices.
// Texture alpha picks the finish: 1 = matte, 0.5 = gloss (hard highlight), 0 = self-lit.
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
uniform float rim = 0.0;
void fragment() {
	vec4 tint = texture(paint, UV);
	float glow = step(tint.a, 0.25);
	float gloss = step(tint.a, 0.75) * (1.0 - glow);
	ALBEDO = tint.rgb * (1.0 - glow);
	float edge = smoothstep(0.62, 0.70, 1.0 - max(dot(NORMAL, VIEW), 0.0));
	EMISSION = tint.rgb * glow * 1.15 + (tint.rgb * 0.5 + 0.12) * edge * max(rim, gloss * 0.5) * (1.0 - glow);
	ROUGHNESS = 1.0 - gloss * 0.8;
}
#include "res://shaders/toon_light.gdshaderinc"
