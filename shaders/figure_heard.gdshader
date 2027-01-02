shader_type spatial;
// A person you can hear, therefore faintly see, even through a wall: soft blobs, no detail,
// as bright as they are loud. A voice comes out of the chest and the head; a step out of the leg.
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/dot.gdshaderinc"
#include "res://shaders/figure.gdshaderinc"
uniform float now = 0.0;
uniform float voice = 0.0;     // how loud their voice is to you (0..1)
uniform float behind = 0.0;    // 1 = there is a wall or a door between you (else: figure_live lights the face)
uniform vec3 mouth = vec3(0.0);
uniform vec4 step_l = vec4(0.0); // the leg that just stepped: colour, level
uniform vec4 step_r = vec4(0.0);
varying vec3 v_col;

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	int b = int(MODEL_MATRIX[1].x + 0.5);
	float r = fract(cd.x * 13.7);
	float sp = MODEL_MATRIX[2].z * 0.012;
	float share = sp * sp / 0.000144; // even over the body, however close the dots are
	float leg_l = (b == 13 || b == 14) ? 1.0 : 0.0;
	float leg_r = (b == 16 || b == 17) ? 1.0 : 0.0;
	v_col = vec3(0.0);
	if (r < 0.16 * share) v_col = (step_l.rgb * step_l.a * leg_l + step_r.rgb * step_r.a * leg_r) * 0.13;
	bool says = r < 0.09 * share && voice > 0.004 && behind > 0.0;
	if (!says && max(v_col.r, max(v_col.g, v_col.b)) <= 0.003) { // (nearly all of them, nearly always)
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	} else {
		vec3 p;
		vec3 n;
		dot_of(MODEL_MATRIX, p, n, sp);
		if (says) {
			float d = distance(p, mouth);
			v_col += vec3(0.62, 0.74, 1.0) * voice * 0.085 * behind * (0.12 + 0.88 * exp(-d * d * 5.0));
		}
		v_col *= through(distance(p, INV_VIEW_MATRIX[3].xyz));
		float t = now * 0.8 + r * 40.0;
		p += vec3(sin(t * 1.3 + r * 7.0), sin(t * 1.7 + r * 13.0), sin(t * 1.1 + r * 3.0)) * 0.025;
		vec4 vc = VIEW_MATRIX * vec4(p, 1.0);
		float size = max(0.034, -vc.z * 0.0095);
		vc.xy += mind_move(p, TIME) + CORNER(size);
		DOT_SIZE(size, -vc.z)
		POSITION = max(v_col.r, max(v_col.g, v_col.b)) > 0.003 ? PROJECTION_MATRIX * vc : vec4(2.0, 2.0, 2.0, 1.0);
	}
}

void fragment() {
	float d = length(DOT_UV - 0.5) * 2.0;
	ALBEDO = v_col * exp(-d * d * 4.0) * (1.0 - smoothstep(0.8, 1.0, d));
}
