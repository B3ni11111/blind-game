shader_type spatial;
// What a dirty man smells of: thin threads of sour haze that come off the filth on him, curl
// upward and come apart. It says "he is near", and it does not care how quiet he is.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/figure.gdshaderinc"
#include "res://shaders/smoke.gdshaderinc"
uniform float now = 0.0;
uniform float smell = 0.0;
uniform vec3 tint = vec3(0.46, 0.74, 0.14);
varying vec3 v_col;
varying float v_smoke;
varying flat float v_seed;

void vertex() {
	vec4 cd = INSTANCE_CUSTOM; // x which thread, y how far along it, z random, w 1 = haze, 0 = dust
	vec3 p;
	vec3 n;
	float sp;
	dot_of(MODEL_MATRIX, p, n, sp);
	float ph = fract(now * 0.11 * (0.7 + 0.6 * cd.x) + cd.y);
	float s = cd.x * 60.0;
	float swing = 0.03 + 0.13 * ph;
	p += n * (0.015 + 0.1 * sqrt(ph)) + vec3(0.0, 0.62 * ph, 0.0);
	p += vec3(sin(now * 0.7 + s + ph * 7.0) + 0.5 * sin(now * 1.1 + s * 1.7 + ph * 15.0), 0.0, cos(now * 0.6 + s * 1.3 + ph * 6.0) + 0.5 * sin(now * 0.9 + s + ph * 13.0)) * swing * ph;
	p += (h13(cd.z * 77.0) - 0.5) * (0.008 + 0.09 * ph * ph); // the thread comes apart
	bool haze = cd.w > 0.5;
	v_smoke = haze ? 1.0 : 0.0;
	v_seed = cd.z;
	float k = smell * smoothstep(0.0, 0.08, ph) * pow(1.0 - ph, 1.2);
	v_col = tint * k * (haze ? 0.11 : 0.5 * (0.35 + 0.65 * fract(cd.z * 13.0)));
	vec4 vc = VIEW_MATRIX * vec4(p, 1.0);
	float depth = -vc.z;
	v_col *= smoothstep(0.12, 0.35, depth);
	vc.xy += mind_move(p, TIME) + VERTEX.xy * (haze ? 0.04 + 0.1 * ph : max(0.0014, depth * 0.001));
	POSITION = max(v_col.r, v_col.g) > 0.002 ? PROJECTION_MATRIX * vc : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = v_col * (v_smoke > 0.5 ? wisp(UV, v_seed, now) : 1.0 - smoothstep(0.4, 1.0, d));
}
