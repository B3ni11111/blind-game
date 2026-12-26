shader_type spatial;
// Your hands hide what is behind them, and their own fingers: from so near it has to be exact. A hand that
// does not show hides nothing.
render_mode unshaded, cull_back, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/figure.gdshaderinc"
uniform vec2 shows = vec2(0.0);

void vertex() {
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	bool there = (VERTEX.x > 0.0 ? shows.y : shows.x) > 0.12;
	skin(p, n, CUSTOM0.xyz, CUSTOM1.xyz);
	vec3 vc = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	VERTEX = there ? vc + (vc / max(length(vc), 1e-4)) * 0.0025 : vec3(0.0, 0.0, 10.0);
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
}

void fragment() {
	ALBEDO = vec3(0.0);
}
