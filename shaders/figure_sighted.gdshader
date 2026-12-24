shader_type spatial;
// The sighted (debug) view of a person: flat colours by what each part is made of.
render_mode cull_back, skip_vertex_transform;
#include "res://shaders/figure.gdshaderinc"
uniform vec3 skin_col = vec3(0.72, 0.56, 0.47);
uniform vec3 cloth_col = vec3(0.3, 0.33, 0.38);
uniform vec3 hair_col = vec3(0.17, 0.13, 0.1);
varying flat vec3 v_col;

void vertex() {
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	skin(p, n, CUSTOM0.xyz, CUSTOM1.xyz);
	int kind = int(CUSTOM0.w + 0.5);
	v_col = kind == 0 ? skin_col : (kind == 1 ? cloth_col : (kind == 2 ? hair_col : (kind == 3 ? vec3(0.85, 0.85, 0.8) : (kind == 4 ? vec3(0.42, 0.22, 0.11) : vec3(0.1, 0.09, 0.085)))));
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}

void fragment() {
	ALBEDO = v_col;
	ROUGHNESS = 0.85;
}
