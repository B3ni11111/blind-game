shader_type spatial;
// Air that smells, on its way: it comes out of somewhere, hangs about, follows the draught and is
// gone (scripts/puff.gd). Every speck has its own delay, so the cloud is drawn out long wherever it
// is in a hurry. INSTANCE_CUSTOM: x random, y how late it is (0..1), z random, w 1 = haze, 0 = dust.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/mind.gdshaderinc"
#include "res://shaders/smoke.gdshaderinc"
uniform float now = 0.0;         // seconds since it came out
uniform vec4 way[8];             // where the middle of it is, and when (w, seconds)
uniform float spread = 0.55;     // how wide it gets (m)
uniform float gush = 0.9;        // how long it takes to come out (s)
uniform float trail = 2.4;       // how far the last of it is behind the first, later on (s)
uniform float level = 1.0;
uniform float steady = 0.0;      // 1: it goes on coming, a ribbon all along the way
uniform vec3 tint = vec3(0.62, 0.8, 0.12);
varying vec3 v_col;
varying float v_smoke;
varying flat float v_seed;

vec3 along(float t) {
	vec3 p = way[0].xyz;
	for (int i = 0; i < 7; i++) {
		if (t < way[i].w) break;
		float k = clamp((t - way[i].w) / max(way[i + 1].w - way[i].w, 0.001), 0.0, 1.0);
		vec3 a = way[max(i - 1, 0)].xyz;
		vec3 b = way[i].xyz;
		vec3 c = way[i + 1].xyz;
		vec3 d = way[min(i + 2, 7)].xyz;
		p = 0.5 * (2.0 * b + (c - a) * k + (2.0 * a - 5.0 * b + 4.0 * c - d) * k * k + (3.0 * b - a - 3.0 * c + d) * k * k * k);
	}
	return p;
}

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	bool haze = cd.w > 0.5;
	v_smoke = haze ? 1.0 : 0.0;
	v_seed = cd.x;
	float ends = way[7].w;
	float t = steady > 0.5 ? fract(now / ends + cd.y) * ends : now - cd.y * mix(gush, trail, smoothstep(1.5, 9.0, now));
	vec3 r = h13(cd.x * 91.0 + cd.z * 7.0) - 0.5;
	r = normalize(r + 1e-4) * pow(cd.z, 0.6);
	float wide = 0.025 + spread * (1.0 - exp(-max(t, 0.0) * 0.42));
	vec3 p = along(max(t, 0.0)) + r * wide * vec3(1.0, 0.62, 1.0);
	p += drift(p * 0.45 + vec3(cd.x), now * 0.8) * (0.02 + 0.3 * wide);
	float k = level * smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(ends - 1.6, ends, t));
	k *= mix(1.0, 0.3, smoothstep(0.0, 6.0, t)); // (the more of the room it has, the thinner)
	v_col = tint * k * (haze ? 0.066 : 0.55 * (0.3 + 0.7 * fract(cd.x * 13.0)));
	vec4 vc = VIEW_MATRIX * vec4(p, 1.0);
	float depth = -vc.z;
	v_col *= smoothstep(0.15, haze ? 0.8 : 0.4, depth);
	vc.xy += mind_move(p, TIME) + VERTEX.xy * (haze ? 0.04 + 0.36 * wide * (0.6 + 0.8 * cd.z) : max(0.0016, depth * 0.0011));
	POSITION = max(v_col.r, max(v_col.g, v_col.b)) > 0.0015 ? PROJECTION_MATRIX * vc : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = v_col * (v_smoke > 0.5 ? wisp(UV, v_seed, now) : 1.0 - smoothstep(0.4, 1.0, d));
}
