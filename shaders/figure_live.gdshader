shader_type spatial;
// A person as they are right now, without a click:
//  - their own voice comes out of the mouth, so it lights the face from there: the lips, the
//    teeth, the underside of the nose, and you see the mouth move with the words
//  - whatever else makes noise near them lights them, softly and from its own side
//  - touch: when you touch each other, all of them shows, spreading from the touch
//  - rain draws whatever faces the sky, drop by drop
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/figure.gdshaderinc"
#include "res://shaders/song.gdshaderinc"
uniform float now = 0.0;
uniform vec4 amb[14];          // what is making noise: place, and how loud it is to you
uniform float amb_r[14];
uniform vec3 amb_lo[14];
uniform vec3 amb_hi[14];
uniform vec3 touch_at = vec3(0.0);
uniform float touch_t0 = 0.0;
uniform float touch_k = 0.0;
uniform float touch_v = 5.0;   // how fast they show, from where you touched them (m/s)
uniform float horror = 0.0;    // he has you: harder light, from under the chin
uniform float voice = 0.0;     // how loud they are to you now (0..1)
uniform vec3 mouth = vec3(0.0);
uniform vec3 blow = vec3(0.0, 0.0, -1.0); // the way they face
uniform float rain = 0.0;
uniform float smell = 0.0;
uniform float gain = 1.0;
uniform float loud = 0.0;      // a loud place (echo_fixed.gdshader)
uniform float ghost = 0.0;     // somebody who is only remembered: made of the music (0 scattered .. 1 there)
varying vec3 v_col;
varying float v_soft;

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	vec3 p;
	vec3 n;
	float sp;
	dot_of(MODEL_MATRIX, p, n, sp);
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	float cam_d = distance(cam, p);
	vec3 to_cam = (cam - p) / max(cam_d, 1e-3);
	float nv = dot(n, to_cam);
	float want = cam_d * 0.0031;
	float share = (sp * sp) / (want * want);
	float open = mix(0.05, 1.5, cd.z) * (cd.y > 1.5 && cd.y < 2.5 ? 0.75 : 1.0) * shown(cd.y);
	bool wood = cd.y > 3.5 && cd.y < 4.5;
	vec3 tint = wood ? vec3(1.0, 0.07, 0.04) : vec3(0.92, 0.95, 1.0);
	tint = mix(tint, vec3(0.62, 0.72, 0.16), clamp(cd.w * smell * 1.3, 0.0, 0.85));
	// touch: sharp
	float felt = 0.0;
	if (touch_k > 0.001 && now > touch_t0 + distance(p, touch_at) / touch_v) {
		float shade = 0.05 + 0.95 * pow(max(dot(n, normalize(to_cam + vec3(0.0, -0.4 - 0.55 * horror, 0.0))), 0.0), 1.5 + 0.6 * horror);
		felt = touch_k * (shade * open + 0.3 * (1.0 - 0.6 * horror) * pow(1.0 - max(nv, 0.0), 4.0)) * (1.2 + 0.5 * horror);
	}
	// their own voice: sharp too, and strongest at the lips
	if (voice > 0.004) {
		vec3 lv = mouth + blow * 0.075 + vec3(0.0, -0.02, 0.0) - p;
		float ld = length(lv);
		float near = 1.0 / (1.0 + ld * ld * 95.0);
		felt = max(felt, voice * near * (0.06 + 1.5 * pow(max(dot(n, lv / max(ld, 0.001)), 0.0), 1.1)) * open);
	}
	// sound: soft, and fewer dots
	float heard = 0.0;
	if (fract(cd.x * 7.31) < 0.6) {
		for (int k = 0; k < 14; k++) {
			if (amb[k].w <= 0.004) continue;
			vec3 av = amb[k].xyz - p;
			float ad = length(av);
			if (ad > amb_r[k] || any(lessThan(p, amb_lo[k])) || any(greaterThan(p, amb_hi[k]))) continue;
			float fall = 1.0 - ad / amb_r[k];
			heard += amb[k].w * fall * fall * (0.1 + 0.9 * pow(max(dot(n, av / max(ad, 0.01)), 0.0), 1.2));
		}
		heard = min(heard * 1.5, 0.65 + 0.7 * loud) * open * (0.72 + 0.28 * sin(now * (1.2 + cd.x * 2.6) + cd.x * 50.0));
	}
	// rain: a spark wherever a drop hits
	if (rain > 0.001) {
		float beat = now * 1.7 + cd.x * 31.0;
		float hit = exp(-fract(beat) * 5.0) * step(0.45, fract(sin(floor(beat) * 12.9 + cd.x * 78.2) * 4375.8));
		heard = max(heard, rain * (0.07 + pow(max(n.y, 0.0), 0.8)) * (0.12 + 0.88 * hit) * cd.z);
	}
	if (cd.y > 6.5) heard = 0.0;
	// music: its colours lie on them as on everything else
	vec3 painted = cd.y > 6.5 ? vec3(0.0) : song_at(p, n, now) * open * 1.5;
	if (ghost > 0.001) {
		float mine = smoothstep(cd.x * 0.6, cd.x * 0.6 + 0.4, ghost); // they gather one by one
		vec3 off = normalize(vec3(fract(cd.x * 91.7), fract(cd.x * 37.3), fract(cd.x * 53.9)) - 0.5);
		vec4 note = texture(song_past, vec2(song_src.w - (0.2 + 0.9 * p.y) / song_span, 0.5));
		painted = hue_turn(note.rgb, p.y * 2.6 + off.x * 1.4 - TIME * 0.35) * (0.35 + 1.1 * note.a) * mine * mine * (0.35 + 0.65 * cd.z) * (0.5 + 0.9 * pow(1.0 - max(nv, 0.0), 1.5));
		p += off * (1.0 - mine) * (0.4 + 1.8 * fract(cd.x * 17.0)) + 0.014 * vec3(sin(TIME * 0.7 + cd.x * 41.0), sin(TIME * 0.5 + cd.x * 67.0), cos(TIME * 0.6 + cd.x * 29.0));
		felt = 0.0;
		heard = 0.0;
	}
	float lit = max(painted.r, max(painted.g, painted.b));
	bool on = nv > -0.08 && cd.x < share && max(max(felt, heard), lit) > 0.004;
	v_soft = max(heard, lit * 0.6) > felt ? 1.0 : 0.0;
	v_col = (heard > felt ? mix(tint, tint * vec3(0.56, 0.72, 1.05), 0.85 - 0.75 * loud) * heard * gain : tint * felt * gain) + painted;
	vec4 vc = VIEW_MATRIX * vec4(p, 1.0);
	float size = max(0.0021 * (0.45 + 0.55 * sp / 0.012), -vc.z * 0.00125) * (1.0 + v_soft * 0.9);
	vc.xy += shake_of(cd.x) + VERTEX.xy * size;
	vc.z += 0.004;
	POSITION = on ? PROJECTION_MATRIX * vc : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	ALBEDO = v_col * (1.0 - smoothstep(mix(0.6, 0.05, v_soft), 1.0, length(UV - 0.5) * 2.0));
}
