shader_type spatial;
// The body in plain black: it hides what is behind it. When the rain or the television lights
// the wall, someone standing in the way is a hole in the light with a man's outline.
render_mode unshaded, cull_back, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/figure.gdshaderinc"
uniform float behind = 1.0; // (what is in your own hand is so near that it has to be exact: 0.2)

void vertex() {
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	skin(p, n, CUSTOM0.xyz, CUSTOM1.xyz);
	vec3 vc = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	float d = length(vc);
	VERTEX = vc + (vc / max(d, 1e-4)) * (0.015 + 0.008 * d) * behind; // just behind its own dots
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
}

void fragment() {
	ALBEDO = vec3(0.0);
}
