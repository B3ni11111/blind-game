shader_type spatial;
// His face, in dots, right in front of yours (scripts/scare_face.gd).
// INSTANCE_CUSTOM: x brightness, y random, z how much this dot goes with the jaw, w dot size.
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
uniform float open = 0.0;   // the jaw dropping
uniform float level = 1.0;
uniform float shake = 0.0;
varying float v_light;
float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	vec3 p = MODEL_MATRIX[3].xyz;
	vec4 vc = VIEW_MATRIX * vec4(p, 1.0);
	float tk = floor(TIME * 24.0);
	vc.y -= cd.z * open * 0.055;
	vc.xy += (vec2(h(vec2(cd.y, tk)), h(vec2(tk, cd.y))) - 0.5) * shake * 0.012;
	vc.x += (h(vec2(floor(vc.y * 60.0), tk)) - 0.5) * shake * 0.02; // torn into strips
	v_light = cd.x * level * (0.75 + 0.25 * h(vec2(cd.y * 3.0, tk)));
	vc.xy += VERTEX.xy * 0.0016 * cd.w * max(-vc.z / 0.4, 0.8);
	POSITION = PROJECTION_MATRIX * vc;
	if (v_light < 0.004) POSITION = vec4(2.0, 2.0, 2.0, 1.0);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.95, 0.97, 1.0) * v_light * (1.0 - smoothstep(0.5, 1.0, d));
}
