shader_type spatial;
// Hair and beard for the sighted view: the same strands of dots, drawn solid.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/figure.gdshaderinc"
uniform vec3 hair_col = vec3(0.17, 0.13, 0.1);
varying float v_b;

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	vec3 p;
	vec3 n;
	float sp;
	dot_of(MODEL_MATRIX, p, n, sp);
	v_b = 0.5 + 0.9 * cd.z * max(n.y * 0.5 + 0.5, 0.0);
	vec4 vc = VIEW_MATRIX * vec4(p, 1.0);
	vc.xy += mind_move(p, TIME) + VERTEX.xy * vec2(0.0016, 0.0035);
	POINT_SIZE = 0.0026 * abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y / max(-vc.z, 0.01);
	POSITION = (cd.y > 1.5 && cd.y < 2.5) ? PROJECTION_MATRIX * vc : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	ALBEDO = hair_col * v_b;
}
