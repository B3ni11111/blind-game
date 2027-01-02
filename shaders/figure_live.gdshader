shader_type spatial;
// A person as they are right now, without a click:
//  - their own voice comes out of the mouth, so it lights the face from there: the lips, the
//    teeth, the underside of the nose, and you see the mouth move with the words
//  - whatever else makes noise near them lights them, softly and from its own side
//  - touch: when you touch each other, all of them shows, spreading from the touch
//  - rain draws whatever faces the sky, drop by drop
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/dot.gdshaderinc"
#include "res://shaders/figure.gdshaderinc"
#include "res://shaders/song.gdshaderinc"
#include "res://shaders/fire_light.gdshaderinc"
uniform float fire_k = 0.0;    // 1: nothing between them and the fire
uniform float now = 0.0;
uniform vec4 amb[14];          // what is making noise: place, and how loud it is to you
uniform float amb_r[14];
uniform vec3 amb_lo[14];
uniform vec3 amb_hi[14];
uniform vec3 touch_at = vec3(0.0);
uniform float touch_t0 = 0.0;
uniform float touch_k = 0.0;
uniform float touch_v = 5.0;   // how fast they show, from where you touched them (m/s)
uniform float touch_far = 0.8; // ...and how far: a hand tells you of an arm, not of a face
uniform vec3 touch_from = vec3(0.0, -0.4, 0.0); // the light of it comes from your eyes, and from there
uniform vec3 wash = vec3(1.0); // what is on it (blood)
uniform float horror = 0.0;    // he has you: harder light, from under the chin
uniform float voice = 0.0;     // how loud they are to you now (0..1)
uniform vec3 mouth = vec3(0.0);
uniform vec3 blow = vec3(0.0, 0.0, -1.0); // the way they face
uniform float rain = 0.0;
uniform float smell = 0.0;
uniform float gain = 1.0;
uniform float finest = 1.0;    // (what is in your own hand is so near: no dot of it gets bigger than that, seen from you)
uniform float loud = 0.0;      // a loud place (echo_fixed.gdshader)
uniform float ghost = 0.0;     // somebody who is only remembered: made of the music (0 scattered .. 1 there)
uniform float upto = 9.0;      // ...from the ground up to here (m, as she was sculpted; her arms come with her shoulders)
uniform float big = 1.0;       // she can be as big as she likes
uniform float hem = 0.0;       // what is behind her skirt, down to here, does not show (m, as she was sculpted)
uniform float foot = 0.0;      // (and where she stands)
uniform mat4 hand_xf;          // a hand has struck here, flat: from the world to that hand (x across, y along the fingers)
uniform float hand_k = 0.0;    // and how hot it still is
varying vec3 v_col;
varying float v_soft;

// Which way a hair lies (tools/gen_people.mjs writes it where the number of its second bone would be).
vec3 lies(mat4 m) {
	vec3 a = normalize(cross(m[0].xyz, vec3(0.0, 1.0, 0.01)));
	float w = m[1].y - 100.0;
	vec3 t = cos(w) * a + sin(w) * cross(m[0].xyz, a);
	int b = int(m[1].x + 0.5) * 3;
	return normalize(vec3(dot(bones[b].xyz, t), dot(bones[b + 1].xyz, t), dot(bones[b + 2].xyz, t)));
}

float finger(vec2 q, vec2 a, vec2 b, float r) {
	vec2 e = b - a;
	return 1.0 - smoothstep(r * 0.7, r * 1.25, length(q - a - e * clamp(dot(q - a, e) / dot(e, e), 0.0, 1.0)));
}

float hand_shape(vec2 q) {
	float s = 1.0 - smoothstep(0.8, 1.1, length((q - vec2(0.0, -0.016)) / vec2(0.029, 0.028)));
	for (int i = 0; i < 4; i++) {
		float x = -0.0275 + 0.0183 * float(i);
		s = max(s, finger(q, vec2(x, 0.012), vec2(x * 1.42, 0.056 + 0.012 * float(i == 1 || i == 2) - 0.008 * float(i == 3)), 0.0056));
	}
	return max(s, finger(q, vec2(-0.026, -0.016), vec2(-0.058, 0.016), 0.0066));
}

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	vec3 p;
	vec3 n;
	float sp;
	dot_of(MODEL_MATRIX, p, n, sp);
	sp *= big;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	float cam_d = distance(cam, p);
	vec3 to_cam = (cam - p) / max(cam_d, 1e-3);
	float nv = dot(n, to_cam);
	bool flesh = cd.y < 0.5 || cd.y > 2.5 && cd.y < 3.5;
	float want = cam_d * (flesh ? 0.003 : 0.00404) / abs(PROJECTION_MATRIX[1][1]); // (closer through a narrow lens, too; and a face has more to tell than a coat)
	float share = (sp * sp) / (want * want);
	// Half of the dots face away, and from further off there are more of them than it takes: none of what follows is for those.
	if (nv <= -0.08 || cd.x >= share * (hand_k > 0.003 ? 4.0 : 1.0)) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	} else {
		float open = (flesh ? mix(0.3, 1.35, cd.z) : mix(0.05, 1.5, cd.z)) * (cd.y > 1.5 && cd.y < 2.5 ? 0.75 : 1.0) * shown(cd.y); // (a face: soft, no black holes in it)
		bool wood = cd.y > 3.5 && cd.y < 4.5;
		vec3 tint = wood ? vec3(1.0, 0.07, 0.04) : vec3(0.92, 0.95, 1.0);
		tint = mix(tint, vec3(0.62, 0.72, 0.16), clamp(cd.w * smell * 1.3, 0.0, 0.85)) * wash;
		// touch: sharp
		float felt = 0.0;
		if (touch_k > 0.001 && now > touch_t0 + distance(p, touch_at) / touch_v) {
			float shade = 0.05 + 0.95 * pow(max(dot(n, normalize(to_cam + touch_from - vec3(0.0, 0.55 * horror, 0.0))), 0.0), 1.5 + 0.6 * horror);
			felt = touch_k * (shade * open + 0.3 * (1.0 - 0.6 * horror) * pow(1.0 - max(nv, 0.0), 4.0)) * (1.2 + 0.5 * horror);
			felt *= 1.0 - smoothstep(touch_far * 0.45, touch_far, distance(p, touch_at));
		}
		// their own voice: sharp too, and strongest at the lips. (On the skin the dots run into each other a little.)
		float said = 0.0;
		if (voice > 0.004) {
			vec3 lv = mouth + blow * 0.075 + vec3(0.0, -0.02, 0.0) - p;
			float ld = length(lv);
			float near = 1.0 / (1.0 + ld * ld * 95.0);
			said = voice * near * (0.06 + 1.5 * pow(max(dot(n, lv / max(ld, 0.001)), 0.0), 1.1)) * open;
			if (flesh) said *= 1.05 / (1.0 + 1.25 * said); // (a face is never burnt out: you see its shape to the lips)
		}
		// sound: soft, and fewer dots (of a face all of them)
		float heard = 0.0;
		if (cd.x < min(share, 1.0) * (flesh ? 1.0 : 0.6)) {
			for (int k = 0; k < 14; k++) {
				if (amb[k].w <= 0.004) continue;
				vec3 av = amb[k].xyz - p;
				float ad = length(av);
				if (ad > amb_r[k] || any(lessThan(p, amb_lo[k])) || any(greaterThan(p, amb_hi[k]))) continue;
				float fall = 1.0 - ad / amb_r[k];
				heard += amb[k].w * fall * fall * (0.1 + 0.9 * pow(max(dot(n, av / max(ad, 0.01)), 0.0), 1.2));
			}
			heard = min(heard * 1.5, 0.65 + 0.7 * loud) * open * mix(1.0, 0.72 + 0.28 * sin(now * (1.2 + cd.x * 2.6) + cd.x * 50.0), flesh ? 0.3 : 1.0);
			// a face is read by its shadows, and they are soft: under the brows, beside the nose, under the lip
			if (flesh) heard *= 0.32 + 0.85 * pow(max(dot(n, normalize(to_cam * 0.8 + vec3(0.0, 0.8, 0.0))), 0.0), 1.5);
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
		vec3 strand = vec3(0.0);
		if (ghost > 0.001) {
			vec3 was = MODEL_MATRIX[3].xyz;
			float part = cd.y < 0.5 && abs(was.x) > 0.19 && was.y > 0.5 ? max(was.y, 1.24) : was.y;
			float mine = smoothstep(cd.x * 0.6, cd.x * 0.6 + 0.4, ghost) * smoothstep(-0.05, 0.12, upto - part - 0.16 * cd.x); // they gather one by one
			vec3 off = normalize(vec3(fract(cd.x * 91.7), fract(cd.x * 37.3), fract(cd.x * 53.9)) - 0.5);
			float up = (p.y - foot) / big;
			vec4 note = texture(song_past, vec2(song_src.w - (0.2 + 0.9 * up) / song_span, 0.5));
			bool face = cd.y < 0.5 || cd.y > 2.5; // she sings: it is that which lights her face, from the lips
			bool hair = cd.y > 1.5 && cd.y < 2.5;
			painted = not_green(hue_turn(note.rgb, up * 2.6 + off.x * (face ? 0.25 : (hair ? 0.3 : 1.4)) - TIME * 0.35)) * (0.35 + 1.1 * note.a) * mine * mine * (face ? 0.75 : 0.35 + 0.65 * cd.z) * (0.5 + 0.9 * pow(1.0 - max(nv, 0.0), 1.5));
			vec3 lv = mouth + (blow * 0.1 + vec3(0.0, -0.035, 0.0)) * big - p;
			float ld = length(lv) / big;
			vec3 word = texture(song_past, vec2(song_src.w - 0.03 / song_span, 0.5)).rgb;
			float above = max(dot(n, normalize(to_cam + vec3(0.0, 0.8, 0.0))), 0.0);
			painted *= face ? 0.3 : 1.0;
			vec3 aside = normalize(cross(to_cam, vec3(0.0, 1.0, 0.0)));
			vec3 from_above = normalize(to_cam * 0.55 + vec3(0.0, 0.75, 0.0) + aside * 0.5);
			if (hair) { // it shines across, as combed hair does
				strand = MODEL_MATRIX[1].y > 99.0 ? lies(MODEL_MATRIX) : vec3(0.0);
				float to_l = dot(strand, from_above);
				float to_h = dot(strand, normalize(from_above + to_cam));
				float shine = pow(sqrt(max(1.0 - to_h * to_h, 0.0)), 60.0);
				vec3 own = not_green(hue_turn(note.rgb, up * 0.9 - TIME * 0.35)) * (0.4 + 0.6 * note.a);
				painted = (own * (0.1 + 0.5 * sqrt(max(1.0 - to_l * to_l, 0.0)) * max(dot(n, from_above) * 0.7 + 0.3, 0.0)) + mix(own, vec3(1.0), 0.45) * shine * 0.9) * (0.15 + 0.85 * cd.z) * mine * mine * clamp(nv * 2.0 + 0.2, 0.0, 1.0);
			}
			if (cd.y > 0.5 && cd.y < 1.5 || cd.y > 4.5 && cd.y < 5.5) { // her dress is white: the one thing in all of it that is
				vec3 white = vec3(0.95, 0.97, 1.0) * (0.25 + 0.85 * above) * (0.08 + 0.92 * cd.z * cd.z) * (0.85 + 0.45 * note.a);
				painted = (white + painted * 0.5 * pow(1.0 - max(nv, 0.0), 2.5)) * mine * mine;
			}
			if (face) { // the word on her lips, and the light of her own white dress
				painted += mix(word, vec3(1.0, 0.9, 0.8) * max(word.r, max(word.g, word.b)), 0.4) * (0.3 + voice) * mine * mine * (0.05 + 3.0 * pow(max(dot(n, lv / max(length(lv), 1e-3)), 0.0), 1.3)) * open / (1.0 + ld * ld * 42.0);
				// skin: a warm light from above on one side of her, the song on the other. (Its dots are so close that they
				// add up: more of them where it turns away, so there each of them is less)
				float key = pow(max(dot(n, from_above), 0.0), 1.25);
				float other_side = pow(max(dot(n, normalize(to_cam * 0.2 - aside)), 0.0), 1.6);
				vec3 tone = mix(vec3(1.0, 0.8, 0.68), vec3(1.0, 0.22, 0.28), cd.w * 0.85);
				bool lid = cd.y > 2.5 && cd.y < 3.5; // (her eyes are shut. You know faces by your fingers, and under a finger every eye is)
				float in_folds = lid ? smoothstep(-0.34, -0.16, MODEL_MATRIX[0].y) : mix(0.3, 1.0, cd.z);
				painted = painted * 0.6 + tone * (0.09 + 0.6 * key) * in_folds * mine * mine;
				painted += not_green(hue_turn(note.rgb, -0.6)) * other_side * 0.3 * in_folds * mine * mine;
				painted *= clamp(nv, 0.0, 1.0) * 0.34 * mix(1.0, 0.5, smoothstep(1.38, 1.44, MODEL_MATRIX[3].y));
			}
			p += (face ? 0.1 : 1.0) * big * (off * (1.0 - mine) * (0.4 + 1.8 * fract(cd.x * 17.0))) + (face ? 0.0012 : 0.003) * big * vec3(sin(TIME * 0.7 + cd.x * 41.0), sin(TIME * 0.5 + cd.x * 67.0), cos(TIME * 0.6 + cd.x * 29.0));
			felt = 0.0;
			said = 0.0;
			heard = 0.0;
		}
		if (fire_k > 0.003 && cd.y < 6.5) { // the side of them that faces a fire
			float warm = fire_on(p, n, 0.03) * fire_k;
			if (warm > 0.003) warm *= mix(0.06, 1.0, fire_past_them(p));
			painted += fire_tint(p) * (wood ? vec3(1.0, 0.35, 0.3) : vec3(1.0)) * warm * (0.25 + 1.25 * warm) * open * 1.7;
		}
		bool burnt = false;
		if (hand_k > 0.003 && (cd.y < 0.5 || cd.y > 1.5 && cd.y < 2.5)) { // (hair does not hide it)
			vec3 q = (hand_xf * vec4(p, 1.0)).xyz;
			if (abs(q.z) < 0.09 && nv > 0.05) {
				float s = hand_shape(q.xy / 1.5) * hand_k * (cd.y < 0.5 ? 1.0 : 0.8);
				burnt = s > 0.05;
				painted += vec3(0.62, 0.13, 0.035) * s * (0.85 + 0.15 * sin(now * 2.2 + cd.x * 20.0));
			}
		}
		float sharp = said > felt && flesh ? 0.85 : 0.0;
		felt = max(felt, said);
		float lit = max(painted.r, max(painted.g, painted.b));
		bool on = nv > -0.08 && cd.x < (burnt ? share * 4.0 : share) && max(max(felt, heard), lit) > 0.004;
		bool her_face = ghost > 0.5 && (cd.y < 0.5 || cd.y > 2.5 && cd.y < 3.5 || cd.y > 6.5);
		if (her_face && MODEL_MATRIX[3].y < 1.0 && MODEL_MATRIX[3].y > hem && abs(MODEL_MATRIX[3].x) < 0.2) on = false; // (her legs)
		float by_ear = smoothstep(-0.45, 0.45, (max(heard, lit * 0.6) - felt) / max(max(heard, lit * 0.6) + felt, 0.001)); // (what is heard of them and what is seen run into each other: no seam)
		v_soft = burnt || ghost > 0.5 ? (her_face ? 1.0 : 0.3) : mix(sharp, 1.0, by_ear);
		v_col = mix(tint, tint * vec3(0.56, 0.72, 1.05), (0.85 - 0.75 * loud) * smoothstep(-0.45, 0.45, (heard - felt) / max(heard + felt, 0.001)) * (flesh ? 1.0 - 0.75 * min(voice * 3.0, 1.0) : 1.0)) * max(heard, felt) * gain + painted;
		v_col *= through(cam_d);
		vec4 vc = VIEW_MATRIX * vec4(p, 1.0);
		float size = max(min(0.0021 * (0.45 + 0.55 * sp / 0.012), flesh ? sp * 0.55 : 1.0), -vc.z * 0.00125) * (1.0 + v_soft * 0.9);
		if (flesh && sp < 0.0031 && ghost <= 0.5 && !burnt) { // a face: its dots just run into each other, and the same light lies on more of it
			float wide = mix(size, max(size, max(sp, want) * 1.08), v_soft);
			v_col *= mix(1.0, min(1.0, 1.4 * size * size / (wide * wide)), v_soft);
			size = wide;
		}
		if (finest < 1.0) {
			size = min(size, cam_d * finest);
			v_col *= smoothstep(0.06, 0.2, cam_d);
		}
		if (ghost > 0.5) size = her_face ? max(sp, want) * (cd.y > 0.5 ? 1.5 : mix(2.35, 3.5, smoothstep(1.38, 1.44, MODEL_MATRIX[3].y))) : // (once her face fills the picture: there they run into each other, like skin)
			 (cd.y > 1.5 && cd.y < 2.5 ? max(0.0007 * big, -vc.z * 0.0011) : max(size, sp * (cd.y > 0.5 && cd.y < 1.5 ? 0.36 : 0.2))); // (her hair: fine. Cloth: hardly anything shows through)
		vec2 own = CORNER(size);
#ifdef SQUARES
		if (dot(strand, strand) > 0.5) { // a piece of a hair, not a dot
			vec2 along = (VIEW_MATRIX * vec4(strand, 0.0)).xy;
			float l = length(along);
			vec2 e = l > 0.01 ? along / l : vec2(1.0, 0.0);
			own = e * VERTEX.x * max(0.0052 * big * l, size) + vec2(-e.y, e.x) * VERTEX.y * size;
		}
#endif
		vc.xy += shake_of(cd.x) + own + mind_sway(p, TIME);
		vc.z += 0.004;
		DOT_SIZE(size, -vc.z)
		POSITION = on ? PROJECTION_MATRIX * vc : vec4(2.0, 2.0, 2.0, 1.0);
	}
}

void fragment() {
	ALBEDO = v_col * (1.0 - smoothstep(mix(0.6, 0.05, v_soft), 1.0, length(DOT_UV - 0.5) * 2.0));
}
