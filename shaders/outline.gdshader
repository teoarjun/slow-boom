shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Inverted hull. MeshKit stores the smoothed normal in TANGENT so hard-edged boxes stay closed;
// imported models already have smooth normals.
uniform float width = 0.018;
uniform bool smooth_tangent = true;
uniform vec3 ink : source_color = vec3(0.08, 0.07, 0.16);
void vertex() {
	vec3 n = smooth_tangent ? TANGENT : NORMAL;
	float dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float unit = length(MODEL_MATRIX[1].xyz);  // imported skeletons are scaled
	VERTEX += n * width / unit * clamp(dist * 0.12, 0.5, 2.2);
}
void fragment() { ALBEDO = ink; }
