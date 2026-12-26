shader_type spatial;
render_mode unshaded, fog_disabled, specular_disabled;
// Hero material for painted models (the commando). The street's sun colour, blue ambient and fog
// never touch it: it carries its own three-step toon light that rides with the camera, so the
// painted colours reach the screen as painted. The texture is pre-corrected for the tonemapper
// (tools: ~/3d-tools/scripts/game/calibrate.py), so a lit face shows the palette exactly.
// Vertex colour multiplies the texture (eyes use it on a white swatch); alpha < 0.25 = self-lit.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 key_dir = vec3(-0.45, 0.6, 0.66);  // view space: up, left, towards the camera
uniform float mid = 0.80;
uniform float dark = 0.62;
varying vec4 tint;
void vertex() {
	tint = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
}
void fragment() {
	vec3 base = texture(albedo_tex, UV).rgb * tint.rgb;
	float d = dot(normalize(NORMAL), normalize(key_dir));
	float ramp = mix(dark, mid, smoothstep(-0.03, 0.03, d));
	ramp = mix(ramp, 1.0, smoothstep(0.40, 0.46, d));
	ALBEDO = base * mix(ramp, 1.0, step(tint.a, 0.25));
}
