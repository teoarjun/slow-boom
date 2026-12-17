shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// MeshKit stores a per-vertex "grow" direction in UV.xy + UV2.x.
uniform float width = 0.022;
uniform vec3 ink : source_color = vec3(0.13, 0.08, 0.2);
void vertex() { VERTEX += vec3(UV, UV2.x) * width; }
void fragment() { ALBEDO = ink; }
