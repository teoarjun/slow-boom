shader_type spatial;
// Every MeshKit surface in one draw call. Vertex alpha picks the finish:
// 1 = matte with a little grain (plaster, stone), 0.5 = gloss (paint, glass), 0 = self-lit.
// Object space grain, so debris does not swim.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float grain_amount = 0.76;
uniform float scale = 0.16;
uniform float gamma = 2.2;  // deep colour for walls, softer for skin and cloth
varying vec2 guv;
varying vec4 tint;
void vertex() {
	vec3 a = abs(NORMAL);
	guv = (a.y > 0.6 ? VERTEX.xz : a.x > a.z ? VERTEX.zy : VERTEX.xy) * scale;
	tint = vec4(pow(COLOR.rgb, vec3(COLOR.a < 0.25 ? 1.25 : min(gamma, COLOR.a < 0.75 ? 1.7 : 3.0))), COLOR.a);
}
void fragment() {
	float matte = step(0.75, tint.a);
	float glow = step(tint.a, 0.25);
	float g = mix(1.0, 1.0 - grain_amount * 0.5 + texture(grain, guv).r * grain_amount, matte);
	ALBEDO = tint.rgb * g * (1.0 - glow);
	EMISSION = tint.rgb * glow;
	ROUGHNESS = mix(0.2, 0.85, matte);
	SPECULAR = mix(0.75, 0.25, matte) * (1.0 - glow);
}
