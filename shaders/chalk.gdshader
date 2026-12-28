shader_type spatial;
// What is written on a blackboard, heard (scripts/chalk.gd): a line of light where the chalk goes, and
// it stays for a while. INSTANCE_CUSTOM: x how far along the writing (m), y random, z random.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/mind.gdshaderinc"
uniform float head = 0.0;        // how much of it has been written (m)
uniform float level = 1.0;
varying float v_l;

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	float ago = head - cd.x;
	v_l = level * step(0.0, ago) * (0.3 + 1.1 * exp(-ago * 2.2)) * (0.35 + 0.65 * cd.y);
	vec4 vc = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	vc.xy += mind_move(MODEL_MATRIX[3].xyz, TIME) + VERTEX.xy * max(0.002, -vc.z * 0.0011) * (0.7 + 0.7 * cd.z);
	POSITION = v_l > 0.004 ? PROJECTION_MATRIX * vc : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	ALBEDO = vec3(0.94, 0.97, 1.0) * v_l * (1.0 - smoothstep(0.4, 1.0, length(UV - 0.5) * 2.0));
}
