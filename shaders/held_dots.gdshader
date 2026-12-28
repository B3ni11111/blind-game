shader_type spatial;
// A small thing in someone's hand (a fork, a knife): a few fine dots along it, as bright as
// the light that is on the hand (scripts/alive.gd). INSTANCE_CUSTOM.x: random.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/mind.gdshaderinc"
uniform float level = 0.0;

void vertex() {
	vec4 vc = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	vc.xy += (mind_move(MODEL_MATRIX[3].xyz, TIME) - mind_sway(MODEL_MATRIX[3].xyz, TIME)) * 0.5 + VERTEX.xy * max(0.0014, -vc.z * 0.00125);
	vc.z += 0.012;
	POSITION = level > 0.01 ? PROJECTION_MATRIX * vc : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	ALBEDO = vec3(0.92, 0.95, 1.0) * level * (1.0 - smoothstep(0.6, 1.0, length(UV - 0.5) * 2.0));
}
