shader_type spatial;
// A letter that stops the moment (scripts/letters.gd), in dots like everything else: they come from
// all round you, stand there as a letter with colours running through it, and burst into sparks that
// fly to where they are needed.
// The instance transform is the dot's place in the letter (as high as 1).
// INSTANCE_CUSTOM: three random numbers, and what it is (0 inside, 1 its edge, 2 a raised dot under
// your finger, 3 a flat one).
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/mind.gdshaderinc"
uniform mat4 stands;           // where it stands, how it is turned and how big it is
uniform float t = 0.0;         // seconds, whatever the time in the story does
uniform float come = 0.0;      // 0: its dots are still everywhere .. 1: a letter
uniform float gone = -1.0;     // how long ago it burst (s)
uniform float beat = 0.0;      // its heart
uniform float wrong = 0.0;     // that was another key: it shivers
uniform float level = 1.0;
uniform float hue = 0.0;
uniform float rainbow = 1.0;   // all colours, or only these three
uniform vec3 ink_a = vec3(1.0, 0.55, 0.15);
uniform vec3 ink_b = vec3(1.0, 0.85, 0.45);
uniform vec3 ink_c = vec3(1.0, 0.25, 0.1);
uniform vec4 goal = vec4(0.0); // where its sparks go (w = 1), and how wide that is
uniform vec2 wide = vec2(0.4);
varying vec3 v_col;
varying float v_soft;

vec3 ink(vec3 h, vec4 r) {
	float x = h.y * 0.3 + h.x * 0.22 + r.z * 0.09 - t * 0.22;
	vec3 all = clamp(abs(fract(hue + x + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
	all = pow(mix(vec3(1.0), all, 0.88), vec3(1.6));
	float k = fract(x * 1.3) * 3.0;
	vec3 few = k < 1.0 ? mix(ink_a, ink_b, k) : (k < 2.0 ? mix(ink_b, ink_c, k - 1.0) : mix(ink_c, ink_a, k - 2.0));
	return mix(few, all, rainbow);
}

vec3 fly(vec3 here, vec3 v, float g, vec4 r) {
	vec3 p = here + v * (1.0 - exp(-3.4 * g)) / 3.4;
	p.y -= 1.2 * g * g * r.z * (1.0 - goal.w);
	if (goal.w > 0.5) { // round in a curve, and in
		float k = smoothstep(0.12 + 0.35 * r.x, 0.7 + 0.5 * r.x, g);
		float a = r.y * TAU + g * 2.5;
		vec3 there = goal.xyz + vec3(cos(a) * wide.x, (r.z * 2.0 - 1.0) * wide.y, sin(a) * wide.x) * sqrt(r.x);
		p = mix(p, there, k);
	}
	return p;
}

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	vec3 h = MODEL_MATRIX[3].xyz;
	bool edge = r.w > 0.5 && r.w < 1.5;
	bool cell = r.w > 1.5;
	vec3 mid = stands[3].xyz;
	vec3 right = stands[0].xyz;
	vec3 up = stands[1].xyz;
	vec3 near = stands[2].xyz;
	vec3 here = (stands * vec4(h * (1.0 + 0.045 * beat * (cell ? 0.3 : 1.0)), 1.0)).xyz;
	here += (right * sin(t * 3.1 + r.y * 40.0) + up * cos(t * 2.7 + r.z * 40.0)) * (edge ? 0.0022 : 0.006);
	here += right * wrong * 0.035 * sin(t * 75.0 + h.y * 5.0);
	// from all round you, each in its own time, and none of them straight
	float own = r.x * 0.5;
	float k = smoothstep(own, own + 0.5, come);
	float z = r.y * 2.0 - 1.0;
	float az = r.z * TAU;
	vec3 dir = vec3(sqrt(1.0 - z * z) * cos(az), z, sqrt(1.0 - z * z) * sin(az));
	vec3 p = mix(mid + dir * (1.0 + 2.4 * r.x), here, k);
	p += cross(dir, normalize(near)) * sin(k * PI) * 0.45 * (0.4 + r.y);
	float wave = 0.5 + 0.5 * sin(h.x * 5.0 + h.y * 7.0 - t * 5.0);
	vec3 c = ink(h, r);
	float a = edge ? 2.4 : 0.7 + 1.3 * wave;
	c = mix(c, vec3(1.0), edge ? 0.4 : 0.0);
	a *= 1.0 + 0.45 * beat;
	if (cell) {
		c = mix(c, vec3(1.0), 0.6);
		a = r.w < 2.5 ? 1.0 : 0.13;
	}
	a *= smoothstep(0.0, 0.25, k) * (0.45 + 0.55 * k);
	vec3 was = p;
	if (gone >= 0.0) {
		vec3 wild = vec3(fract(r.x * 91.7), fract(r.y * 37.3), fract(r.z * 53.9)) * 2.0 - 1.0;
		vec3 v = normalize((right * h.x + up * h.y) * 1.6 + wild * length(right) * 0.8 + near * 0.35 * wild.z + vec3(1e-4)) * (1.2 + 7.0 * r.y * r.y);
		p = fly(here, v, gone, r);
		was = fly(here, v, max(gone - 0.022, 0.0), r);
		float dies = goal.w > 0.5 ? 1.0 - smoothstep(0.8 + 0.5 * r.x, 1.25 + 0.6 * r.x, gone) : exp(-gone * (0.9 + 3.2 * r.z));
		float glints = step(0.3, fract(sin(floor(t * 26.0 + r.x * 9.0) * 12.9 + r.y * 78.2) * 4375.8));
		a = (edge ? 1.1 : 0.8) * dies * mix(1.0, 0.25 + 1.1 * glints, smoothstep(0.05, 0.25, gone)) * (1.0 + 3.5 * exp(-gone * 13.0));
		c = mix(vec3(1.0), c, smoothstep(0.0, 0.16, gone));
	}
	vec4 vc = VIEW_MATRIX * vec4(p, 1.0);
	vec4 vw = VIEW_MATRIX * vec4(was, 1.0);
	vec2 mind = mind_move(p, TIME);
	vc.xy += mind;
	vw.xy += mind;
	float d = max(-vc.z, 0.05);
	float size = max(0.0017, d * 0.00165) * (edge ? 1.65 : 1.05 + 1.0 * r.y * r.y);
	if (cell) size = d * 0.0014;
	v_soft = cell ? 0.25 : (edge ? 0.7 : 0.6);
	vec2 along = vc.xy - vw.xy; // what flies leaves a streak
	float far = min(length(along), d * 0.12);
	vec2 e = far > 1e-5 ? normalize(along) : vec2(1.0, 0.0);
	vc.xy += e * (VERTEX.x * size + (VERTEX.x * 0.5 - 0.5) * far) + vec2(-e.y, e.x) * VERTEX.y * size;
	a *= level / (1.0 + 0.35 * far / size) * smoothstep(0.06, 0.2, d);
	v_col = c * a;
	POSITION = a > 0.004 ? PROJECTION_MATRIX * vc : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	ALBEDO = v_col * (1.0 - smoothstep(1.0 - v_soft, 1.0, length(UV - 0.5) * 2.0));
}
