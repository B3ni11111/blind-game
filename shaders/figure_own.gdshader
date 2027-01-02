shader_type spatial;
// Your own hands (scripts/own.gd). Nobody has to hear where their hands are: they show by themselves while
// they do something, the fingers best, and less and less of the sleeve. What lies on everybody else lies
// on them too: the noise in the room, a fire, the song, the rain. And blood.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/dot.gdshaderinc"
#include "res://shaders/figure.gdshaderinc"
#include "res://shaders/song.gdshaderinc"
#include "res://shaders/fire_light.gdshaderinc"
uniform float fire_k = 0.0;
uniform float now = 0.0;
uniform vec4 amb[14];
uniform float amb_r[14];
uniform vec3 amb_lo[14];
uniform vec3 amb_hi[14];
uniform float loud = 0.0;
uniform float rain = 0.0;
uniform vec2 shows = vec2(0.0); // the left one, the right one: how much of it there is to see
uniform float blood = 0.0;      // how much of what is on them is not theirs
varying vec3 v_col;
varying float v_soft;

float stain(vec3 q) {
	q *= 85.0;
	return sin(q.x * 1.1 + 1.7 * sin(q.y * 0.9)) + sin(q.y * 1.3 + 1.9 * sin(q.z * 1.1)) + sin(q.z * 0.8 + 1.4 * sin(q.x * 1.6));
}

void vertex() {
	vec4 cd = INSTANCE_CUSTOM; // random, kind, how open it is, how far up the arm (0: the hand, 1: the elbow)
	vec3 was = MODEL_MATRIX[3].xyz;
	vec3 p;
	vec3 n;
	float sp;
	dot_of(MODEL_MATRIX, p, n, sp);
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	float cam_d = distance(cam, p);
	vec3 to_cam = (cam - p) / max(cam_d, 1e-3);
	float nv = dot(n, to_cam);
	float want = cam_d * 0.00404 / abs(PROJECTION_MATRIX[1][1]);
	float share = (sp * sp) / (want * want);
	if (nv <= -0.08 || cd.x >= share || cam_d <= 0.1) { // (turned away, or more of them than it takes)
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	} else {
		float mine = (was.x > 0.0 ? shows.y : shows.x) * (1.0 - smoothstep(0.1, 1.0, cd.w));
		float open = mix(0.12, 1.25, cd.z);
		bool cloth = cd.y > 0.5;
		// a light of their own, from above: so you see how the fingers lie
		vec3 from = normalize(to_cam * 0.45 + vec3(0.0, 0.85, 0.0));
		float key = pow(max(dot(n, from), 0.0), 1.4);
		float edge = pow(1.0 - max(nv, 0.0), 3.0);
		vec3 tint = cloth ? vec3(0.66, 0.78, 1.0) : vec3(0.95, 0.96, 1.0);
		vec3 col = tint * mine * (0.07 + 0.8 * key + 0.3 * edge) * open * (cloth ? 0.62 : 1.0);
		float red = blood * smoothstep(0.2, 0.75, stain(was) + 1.5 * blood - 0.9 - 1.6 * cd.w);
		col = mix(col, vec3(1.0, 0.07, 0.045) * mine * (0.12 + 0.75 * key + 0.3 * edge) * open, red);
		// what is heard
		float heard = 0.0;
		if (mine > 0.01 && cd.x < min(share, 1.0) * 0.6) {
			for (int k = 0; k < 14; k++) {
				if (amb[k].w <= 0.004) continue;
				vec3 av = amb[k].xyz - p;
				float ad = length(av);
				if (ad > amb_r[k] || any(lessThan(p, amb_lo[k])) || any(greaterThan(p, amb_hi[k]))) continue;
				float fall = 1.0 - ad / amb_r[k];
				heard += amb[k].w * fall * fall * (0.1 + 0.9 * pow(max(dot(n, av / max(ad, 0.01)), 0.0), 1.2));
			}
			heard = min(heard * 0.8, 0.4 + 0.5 * loud) * open * mine;
		}
		if (rain > 0.001) {
			float beat = now * 1.7 + cd.x * 31.0;
			float hit = exp(-fract(beat) * 5.0) * step(0.45, fract(sin(floor(beat) * 12.9 + cd.x * 78.2) * 4375.8));
			heard = max(heard, rain * (0.07 + pow(max(n.y, 0.0), 0.8)) * (0.12 + 0.88 * hit) * cd.z);
		}
		col += vec3(0.56, 0.72, 1.05) * heard;
		col += song_at(p, n, now) * open * 1.2 * max(mine, 0.25);
		if (fire_k > 0.003) { // the heat, on the side that has it
			float warm = fire_on(p, n, 0.05) * fire_k;
			if (warm > 0.003) warm *= mix(0.06, 1.0, fire_past_them(p));
			col += fire_tint(p) * warm * (0.25 + 1.25 * warm) * open * 1.5 * (1.0 - smoothstep(0.5, 1.6, cd.w));
		}
		col *= smoothstep(0.1, 0.27, cam_d); // (right at your face there is nothing to see of it)
		float lit = max(col.r, max(col.g, col.b));
		bool on = nv > -0.08 && cd.x < share && lit > 0.004 && shown(cd.y) > 0.5;
		v_soft = heard > mine * 0.5 ? 0.6 : 0.0;
		v_col = col;
		vec4 vc = VIEW_MATRIX * vec4(p, 1.0);
		float size = min(max(0.0017 * (0.45 + 0.55 * sp / 0.012), -vc.z * 0.00125), cam_d * 0.0038) * (1.0 + v_soft);
		vc.xy += shake_of(cd.x) * 0.35 + mind_sway(p, TIME) * 0.35 + CORNER(size); // (your own hands: less)
		vc.z += 0.003;
		DOT_SIZE(size, -vc.z)
		POSITION = on ? PROJECTION_MATRIX * vc : vec4(2.0, 2.0, 2.0, 1.0);
	}
}

void fragment() {
	ALBEDO = v_col * (1.0 - smoothstep(mix(0.55, 0.05, v_soft), 1.0, length(DOT_UV - 0.5) * 2.0));
}
