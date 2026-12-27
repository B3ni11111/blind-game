shader_type spatial;
// What you taste (scripts/taste.gd). It comes out of your mouth, below the middle of the picture, and
// grows from there; every bite, and every time you chew, is a wave of its own. What kind of taste it
// is you see by how it moves:
//   0 sweet   swells: round rings, one in the other, like something blown up
//   1 sour    shoots out, thin and quick, and pulls everything together again
//   2 salt    is small, and sparkles
//   3 bitter  stays low and creeps to the sides
//   4 smoke   curls up in long threads
//   5 warm    (what is soft, and fat, and good) rolls up in broad bands
// It is flat on the picture: it is in you, not in the room. INSTANCE_CUSTOM: three numbers of its own,
// and which wave it belongs to (+ 0.5: a wisp of mist, not a dot).
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/smoke.gdshaderinc"
const int WAVES = 8;
const float TASTE_PACE = 0.7;     // it unfolds slowly: a taste is not a blow
const float TASTE_REACH = 0.68;     // of how far it could go
const float TASTE_GLOW = 0.6;    // and of how bright it could be
uniform float now = 0.0;
uniform vec4 wave[WAVES];      // when it began, how far it goes (1: to the top of the picture), what kind, how strong
uniform vec3 ink[WAVES];
uniform vec3 ink2[WAVES];      // ...and what else is in it
uniform float down = -99.0;    // when you swallowed
uniform float lip = -1.0;      // where the picture ends below
uniform vec2 sway = vec2(0.0); // (your head turns, and it comes after)
varying vec4 v_c;
varying float v_wisp;
varying float v_seed;

float bell(float x) { return exp(-x * x); }

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	int w = int(floor(c.w));
	bool mist = fract(c.w) > 0.25;
	vec4 v = wave[w];
	float t = (now - v.x) * TASTE_PACE;
	float reach = v.y * TASTE_REACH;
	int kind = int(v.z + 0.5);
	float own = h11(float(w) * 3.7 + floor(v.x * 10.0)); // (no two waves are the same)
	float k = 0.0;
	float size = 0.0024 + 0.0045 * c.z * c.z * c.z;
	float mixed = c.z;         // how much of the other colour
	float white = 0.0;
	vec2 s = vec2(0.0);        // from your mouth: to the right, and up (2: the height of the picture)
	if (kind == 0) {
		float ring = floor(c.x * 3.0);
		float tt = t - ring * 0.2;
		float g = 1.0 - exp(-max(tt, 0.0) * 1.5);
		float a = (c.y * 2.0 - 1.0) * 1.85;
		float wob = 1.0 + 0.06 * sin(a * 3.0 + t * 1.6 + own * 40.0) + 0.045 * sin(a * 5.0 - t * 2.1 + ring * 2.0);
		float thick = (fract(c.x * 3.0) - 0.5) * (0.05 + 0.12 * g) * (0.3 + 0.7 * c.z);
		float r = reach * 2.0 * (1.0 - 0.27 * ring) * g * wob + thick;
		if (c.z > 0.72) r *= sqrt(fract(c.y * 37.0)); // (some of it is inside)
		s = vec2(sin(a), cos(a)) * r;
		s += drift(vec3(s * 0.5, own * 9.0), t * 0.9).xy * 0.22 * reach * smoothstep(0.7, 3.4, tt);
		k = smoothstep(0.0, 0.12, tt) * (1.0 - smoothstep(1.3, 3.3, tt)) * (c.z > 0.72 ? 0.7 : 1.0);
		mixed = fract(ring * 0.5 + 0.35 * c.z);
	} else if (kind == 1) {
		float ray = floor(c.x * 30.0);
		float h = h11(ray + own * 91.0);
		float a = ((ray + 0.5) / 30.0 * 2.0 - 1.0) * 1.45 + (h - 0.5) * 0.12;
		float in_ = smoothstep(0.2, 0.75, t);
		float along = sqrt(c.y);
		a *= 1.0 - 0.5 * in_;
		float r = reach * 2.0 * along * (0.45 + 0.55 * h) * (1.0 - exp(-t * 6.0)) * (1.0 - 0.66 * in_);
		s = vec2(sin(a), cos(a)) * r + (vec2(c.z, fract(c.x * 731.0)) - 0.5) * 0.012;
		s += vec2(sin(t * 14.0 + ray * 3.0), 0.0) * 0.004 * (1.0 - in_);
		k = smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.75, 1.5, t)) * (0.75 + 0.25 * sin(t * 8.0 + ray * 7.0)); // (it shimmers; it does not flicker)
		size *= 0.75;
		white = 0.3 * along * (1.0 - in_);
	} else if (kind == 2) {
		float a = (c.x * 2.0 - 1.0) * 1.5;
		float r = reach * 2.0 * sqrt(c.y) * (1.0 - exp(-t * 6.0));
		s = vec2(sin(a), cos(a)) * r;
		s += (vec2(fract(c.x * 577.0), fract(c.y * 311.0)) - 0.5) * 0.05;
		float lit = bell((t - 0.2 - 1.5 * fract(c.z * 13.0)) / 0.2);
		k = 0.6 * lit;
		size = 0.0024 + 0.0022 * lit;
		white = 0.18;
	} else if (kind == 3) {
		float g = 1.0 - exp(-t * 0.8);
		s = vec2((c.x * 2.0 - 1.0) * reach * 2.4 * g, reach * 0.75 * c.y * c.y * (0.4 + 0.6 * vnoise(vec2(c.x * 7.0 + own * 20.0, t * 0.5))));
		s += drift(vec3(s, own), t * 0.5).xy * 0.05;
		k = 0.7 * smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(1.8, 3.8, t));
	} else if (kind == 4) {
		float thread = floor(c.x * 11.0);
		float h = h11(thread + own * 53.0);
		float age = t - c.y * 1.7;
		float up = max(age, 0.0) * (0.5 + 0.35 * h);
		s.y = reach * 2.0 * (1.0 - exp(-up * 0.9));
		float open = smoothstep(0.0, 1.3, age);
		s.x = (h * 2.0 - 1.0) * 1.25 * s.y * 0.75;
		s.x += reach * open * (0.2 * sin(age * 2.0 + thread * 2.4) + 0.09 * sin(age * 4.7 - thread) + 0.05 * sin(s.y * 9.0 + thread * 5.0));
		s += (vec2(fract(c.x * 577.0), c.z) - 0.5) * (0.004 + 0.05 * open * open);
		k = age > 0.0 ? 1.1 * smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(1.3, 2.9, age)) : 0.0;
		size *= 0.8;
	} else {
		float band = floor(c.x * 3.0);
		float tt = t - band * 0.33;
		float g = 1.0 - exp(-max(tt, 0.0) * 1.05);
		float x = c.y * 2.0 - 1.0;
		s.x = x * mix(0.1, 2.1, g) * min(1.0, 0.35 + reach);
		s.y = reach * 1.9 * g * (1.0 - 0.24 * band) * (1.0 - 0.3 * x * x) + 0.09 * sin(x * 4.0 + t * 0.9 + own * 30.0) * g;
		s.y += (fract(c.x * 3.0) - 0.5) * 0.34 * reach * g;
		s += drift(vec3(s * 0.6, own * 5.0), t * 0.6).xy * 0.06 * g;
		k = 0.8 * smoothstep(0.0, 0.25, tt) * (1.0 - smoothstep(1.7, 3.8, tt));
		size *= 1.35;
		mixed = fract(band * 0.4 + c.z * 0.4);
	}
	if (mist) { // the breath of it, between the dots: the same way, and softer
		float a = (c.x * 2.0 - 1.0) * (kind == 3 ? 1.5 : 1.15);
		float g = 1.0 - exp(-t * (kind == 1 ? 7.0 : 1.4));
		float r = reach * 2.0 * g * (0.12 + 0.75 * c.y) * (kind == 1 ? 1.0 - 0.6 * smoothstep(0.2, 0.75, t) : 1.0);
		s = vec2(sin(a) * r, cos(a) * r * (kind == 3 ? 0.35 : 1.0));
		size = (0.12 + 0.3 * c.z) * min(reach, 1.0) * (0.35 + 0.65 * g);
		k = 0.14 * smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(1.0, kind == 1 ? 1.4 : 3.2, t)) * (kind == 2 ? 0.3 : 1.0);
		white = 0.0;
	}
	if (now > down && v.x < down) { // you have swallowed: down it goes, all of it
		float d = smoothstep(0.0, 0.7, now - down);
		s *= 1.0 - d * d;
		k *= 1.0 - d;
	}
	k *= v.w * TASTE_GLOW * step(0.0, t);
	float wide = VIEWPORT_SIZE.y / VIEWPORT_SIZE.x;
	vec2 at = vec2(s.x * wide, lip + s.y) + sway * (0.2 + 0.5 * length(s));
	at += VERTEX.xy * size * 2.0 * vec2(wide, 1.0);
	at.y *= sign(PROJECTION_MATRIX[1][1]); // (which way is up depends on the graphics card)
	vec3 c_ = mix(ink[w], ink2[w], smoothstep(0.35, 0.95, mixed));
	v_c = vec4(mist ? c_ * vec3(1.0, 0.7, 0.62) : mix(c_, vec3(1.0), white), k); // (dim yellow looks green, and nothing you eat is green)
	v_wisp = mist ? 1.0 : 0.0;
	v_seed = c.z + own;
	POSITION = k > 0.003 ? vec4(at, 0.5, 1.0) : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	float s = v_wisp > 0.5 ? wisp(UV, v_seed, now) : 1.0 - smoothstep(0.25, 1.0, length(UV - 0.5) * 2.0);
	ALBEDO = v_c.rgb * v_c.a * s;
}
