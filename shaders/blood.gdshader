shader_type spatial;
// Blood: smelled and felt, so it has colour. Each drop flies from the wound, lands, and stays.
// COLOR: velocity (xyz, stored * 0.1 + 0.5). INSTANCE_CUSTOM: x spawn time, y floor height, z size, w random.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/mind.gdshaderinc"
uniform float now = 0.0;
varying float v_light;
void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	vec3 p0 = MODEL_MATRIX[3].xyz;
	vec3 v = (COLOR.xyz - 0.5) * 10.0;
	float t = now - cd.x;
	float tl = (v.y + sqrt(max(v.y * v.y + 19.6 * (p0.y - cd.y), 0.0))) / 9.8;
	float a = clamp(t, 0.0, tl);
	vec3 p = p0 + v * a + vec3(0.0, -4.9 * a * a, 0.0);
	bool down = t > tl;
	float rest = down ? exp(-(t - tl) * 0.12) : 1.0;
	v_light = smoothstep(0.0, 0.05, t) * (down ? 0.3 + 0.5 * rest : 1.0) * (0.6 + 0.4 * cd.w) * (0.85 + 0.15 * sin(TIME * 2.0 + cd.w * 40.0));
	float size = (0.0028 + 0.011 * cd.z) * (down ? 1.4 : 1.0);
	if (down) { // a flat stain
		vec3 w = p + vec3(VERTEX.x * size * 1.3, 0.006, VERTEX.y * size * 1.3);
		POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(w, 1.0) + vec4(mind_move(p, TIME), 0.0, 0.0));
	} else {
		vec4 vc = VIEW_MATRIX * vec4(p, 1.0);
		vc.xy += mind_move(p, TIME) + VERTEX.xy * size;
		POSITION = PROJECTION_MATRIX * vc;
	}
	if (v_light < 0.004) POSITION = vec4(2.0, 2.0, 2.0, 1.0);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(1.0, 0.02, 0.015) * v_light * (1.0 - smoothstep(0.45, 1.0, d)) * 1.1;
}
