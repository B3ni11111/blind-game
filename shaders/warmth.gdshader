shader_type spatial;
// Your own face, as you feel it by a fire (scripts/warmth.gd; sculpted by tools/gen_face.mjs). You have
// never seen it, but where it is warm, there it is. The heat comes from below, from three tongues of
// one fire: what is turned to them glows, what is behind something else (behind your nose, your
// cheeks) stays cold. The better it burns, the further round it comes. Your eyes are not in it.
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/smoke.gdshaderinc"
const vec2 SIZE = vec2(23.36, 29.2);   // of what was sculpted (cm)
uniform sampler2D calm : filter_linear, repeat_disable, hint_default_black; // looks right, looks up, how near (cm), what it is
uniform sampler2D glad : filter_linear, repeat_disable, hint_default_black;
uniform float smile = 0.0;
uniform vec3 place = vec3(0.0, 0.0, 1.0); // its middle (right, up; 1: the height of the picture), and how high it is
uniform vec2 turn = vec2(0.0);         // (nobody holds their head quite still)
uniform vec3 tongues = vec3(0.0);      // how much gets to you from the left one, the middle one, the right one
uniform float heat = 0.0;
uniform float t = 0.0;

vec4 face(vec2 at) {
	vec2 uv = vec2(at.x, -at.y) / SIZE + 0.5;
	if (uv.x < 0.002 || uv.y < 0.002 || uv.x > 0.998 || uv.y > 0.998) return vec4(0.0, 0.0, -99.0, 0.0);
	vec4 a = mix(textureLod(calm, uv, 0.0), textureLod(glad, uv, 0.0), smile);
	return a.w > 0.03 ? a : vec4(0.0, 0.0, -99.0, 0.0);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.5, 1.0);
}

void fragment() {
	vec2 p = (SCREEN_UV - 0.5) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, -1.0);
	vec2 at = (p - place.xy) * SIZE.y / place.z;
	at += (vec2(vnoise(at * 0.45 + vec2(3.0, 40.0 - t * 2.4)), vnoise(at * 0.45 + vec2(17.0, 60.0 - t * 2.0))) - 0.5) * 0.2 * heat; // hot air
	vec2 q = at;
	vec4 f = face(q);
	for (int i = 0; i < 3; i++) {
		q = at - turn * (max(f.z, 0.0) - 2.0);
		f = face(q);
	}
	vec3 lit = vec3(0.0);
	if (f.w > 0.03) {
		vec3 n = vec3(f.xy, sqrt(max(0.0, 1.0 - dot(f.xy, f.xy))));
		n = normalize(n + vec3(turn * n.z, -dot(turn, n.xy)));
		vec3 here = vec3(q, f.z);
		float grain = h11(dot(floor(FRAGCOORD.xy), vec2(0.7548, 0.5698)) + floor(t * 12.0) * 0.137);
		float sum = 0.0;
		float shine = 0.0;
		for (int i = 0; i < 3; i++) {
			if (tongues[i] < 0.004) continue;
			vec3 fire = i == 0 ? vec3(-15.0, -21.0, 23.0) : (i == 1 ? vec3(1.0, -25.0, 26.0) : vec3(15.0, -21.0, 23.0));
			float s = t * (4.3 + float(i) * 1.3) + float(i) * 9.0;
			fire += vec3(sin(s) + 0.5 * sin(s * 2.3), 0.8 * sin(s * 1.31 + 2.0), 0.0) * 1.1; // (no flame is twice in the same place)
			vec3 to = fire - here;
			float d = length(to);
			to /= d;
			float l = dot(n, to);
			if (l <= 0.0) continue;
			float open = 1.0;
			float far = 0.26 * (0.8 + 0.5 * grain);
			for (int k = 0; k < 11; k++) {
				vec3 o = here + to * far;
				float over = face(o.xy).z - o.z - 0.04;
				open = min(open, 1.0 - clamp(over / (0.05 + 0.13 * far), 0.0, 1.0));
				far *= 1.4;
			}
			float g = tongues[i] * open * pow(30.0 / d, 1.2);
			sum += g * l;
			float h = max(dot(n, normalize(to + vec3(0.0, 0.0, 1.0))), 0.0);
			shine += g * (f.w > 0.9 ? 0.1 * pow(h, 14.0) : (f.w > 0.7 ? 0.5 * pow(h, 60.0) : 0.12 * pow(h, 24.0)));
		}
		// a little of it: thin red lines, where it falls on you straight. A lot: nearly all of you
		float v = pow(clamp(sum / mix(2.5, 1.7, sqrt(heat)), 0.0, 1.6), mix(5.5, 1.35, sqrt(heat))) * mix(0.35, 1.0, heat) + shine * (0.1 + heat * 0.4);
		v *= f.w < 0.3 ? 0.5 : (f.w < 0.6 ? 0.22 : 1.0);
		float eye = length(vec2((abs(q.x) - 3.25) / 2.25, (q.y - 0.35) / 1.15));
		v *= mix(0.05, 1.0, smoothstep(0.45, 1.6, eye)) * smoothstep(-13.4, -8.8, q.y);
		v *= 0.93 + 0.14 * grain; // (skin is not smooth)
		vec3 c = vec3(v * 1.35, pow(v, 1.6) * 0.62 + v * 0.05, pow(v, 2.6) * 0.2);
		lit = pow(1.0 - exp(-c * 1.5), vec3(1.76)); // (as it was looked at while it was made)
	}
	ALBEDO = lit;
	ALPHA = 1.0;
}
