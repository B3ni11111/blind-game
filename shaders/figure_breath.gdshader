shader_type spatial;
// The breath of a mouth nobody looks after. Smell is colour, and this one is a sick green:
// every syllable pushes a puff out of the mouth, toward whoever is spoken to, where it slows
// down, spreads and sinks. `puff` is how hard they breathed out lately, slot by slot.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/mind.gdshaderinc"
#include "res://shaders/smoke.gdshaderinc"
uniform float now = 0.0;
uniform vec3 mouth = vec3(0.0);
uniform vec3 blow = vec3(0.0, 0.0, -1.0); // the way they face
uniform float puff[48];
uniform float puff_rate = 16.0;
uniform float smell = 0.0;       // how near you are (0..1)
uniform float reach = 1.0;       // how far a breath gets (m)
uniform vec3 tint = vec3(0.36, 0.86, 0.16);
varying vec3 v_col;
varying float v_smoke;
varying flat float v_seed;

const float LIFE = 2.7;

void vertex() {
	vec4 cd = INSTANCE_CUSTOM; // x when in its life, y and z random, w 1 = haze, 0 = dust
	float turn = now / LIFE + cd.x;
	float age = fract(turn) * LIFE;
	float seed = cd.y * 91.0 + floor(turn) * 0.737;
	vec3 h = h13(seed);
	float hard = puff[int(mod(floor((now - age) * puff_rate), 48.0))];
	float go = 1.0 - exp(-age * 1.7);
	vec3 side = (h - 0.5) * vec3(0.75, 0.6, 0.75);
	vec3 p = mouth + blow * 0.02 + (h13(seed + 3.3) - 0.5) * vec3(0.03, 0.012, 0.03);
	p += (blow + side * (0.35 + 0.65 * go)) * reach * go * (0.55 + 0.6 * h.x) * (0.55 + 0.45 * hard);
	p += drift(p * 1.3, now) * 0.11 * go * go + vec3(0.0, -0.035 * age * age, 0.0);
	vec4 vc = VIEW_MATRIX * vec4(p, 1.0);
	float depth = -vc.z;
	bool haze = cd.w > 0.5;
	float k = hard * smell * smoothstep(0.0, 0.12, age) * pow(1.0 - age / LIFE, 1.3) * smoothstep(0.12, haze ? 0.75 : 0.3, depth);
	v_smoke = haze ? 1.0 : 0.0;
	v_seed = fract(seed);
	// thin at the lips (you see them move), thickest an arm's length out
	v_col = tint * k * (haze ? 0.17 * (1.0 - 0.6 * go) * (0.3 + 0.7 * smoothstep(0.08, 0.34, distance(p, mouth))) : 0.75 * (0.35 + 0.65 * h.z));
	vc.xy += mind_move(p, TIME) + VERTEX.xy * (haze ? 0.02 + 0.13 * go : max(0.0015, depth * 0.0011));
	POSITION = k > 0.004 ? PROJECTION_MATRIX * vc : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = v_col * (v_smoke > 0.5 ? wisp(UV, v_seed, now) : 1.0 - smoothstep(0.4, 1.0, d));
}
