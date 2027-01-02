shader_type spatial;
// What rises out of the needle while a record plays: a cloud in the colours of the notes, like the
// smells but of every colour (scripts/song.gd). Each puff was born with one note and keeps its
// colour as it drifts out into the room. INSTANCE_CUSTOM: x when in the round it is born, y its
// own number, z 0 = a grain of dust, 1 = a wisp.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/mind.gdshaderinc"
#include "res://shaders/smoke.gdshaderinc"
#include "res://shaders/song.gdshaderinc"
const float LIFE = 15.0;
uniform sampler2D noise : filter_linear, repeat_enable;
varying vec4 v_c;
varying float v_wisp;
varying float v_seed;
varying vec3 v_at;

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float t = TIME;
	float round_t = t / LIFE + c.x;
	float age = fract(round_t) * LIFE;
	float one = fract(sin(dot(vec2(c.y * 97.1, floor(round_t)), vec2(12.9898, 78.233))) * 43758.5453);
	float a = one * 6.2832 + age * 0.22;
	float up = fract(one * 17.3);
	vec4 born = texture(song_past, vec2(song_src.w - age / song_span, 0.5));
	// a thread at first, turning as it rises; then it opens out over the room
	float open = smoothstep(0.4, 9.0, age);
	vec3 p = song_src.xyz + vec3(cos(a * 3.0), 0.0, sin(a * 3.0)) * 0.03 * min(age, 1.0);
	p.y += 0.55 * (1.0 - exp(-age * 0.5)) + open * (up - 0.45) * 1.5;
	p += vec3(cos(a), 0.0, abs(sin(a)) * 1.15 - 0.12) * open * (0.8 + 2.6 * fract(one * 7.7));
	p += drift(p * 0.35 + c.y * 2.0, t * 0.5) * (0.05 + 0.4 * open);
	bool wisp_ = c.z > 0.5;
	float size = wisp_ ? 0.05 + 0.13 * min(age, 3.0) + 0.6 * open : 0.002 + 0.004 * fract(one * 31.0) * fract(one * 13.0);
	vec4 vc = VIEW_MATRIX * vec4(p, 1.0);
	size = wisp_ ? size : max(size, -vc.z * 0.0011);
	float d = distance(p, song_src.xyz);
	float k = born.a * smoothstep(0.0, 0.5, age) * (1.0 - smoothstep(LIFE * 0.55, LIFE, age)) * smoothstep(song_far, song_far - 0.8, d) * min(song_k * 1.4, 1.0);
	k *= song_left(p) * (wisp_ ? 0.5 * smoothstep(0.25, 1.1, -vc.z) / (0.5 + 1.3 * open) : 1.0);
	vc.xy += mind_move(p, TIME) + VERTEX.xy * size;
	v_at = (INV_VIEW_MATRIX * vc).xyz;
	v_c = vec4(not_green(hue_turn(born.rgb, (fract(one * 5.3) - 0.5) * 6.0 * song_many)), k * (1.0 + 0.6 * song_many));
	v_wisp = wisp_ ? 1.0 : 0.0;
	v_seed = one;
	POSITION = k > 0.003 ? PROJECTION_MATRIX * vc : vec4(2.0, 2.0, 2.0, 1.0);
}

// Threads, like ink that has just met water: thin where the noise folds over, and torn.
float silk(vec2 uv, float seed, float t) {
	vec2 q = uv - 0.5;
	float d = length(q) * 2.0;
	vec2 p = uv * 0.16 + vec2(seed * 31.0, seed * 17.0);
	vec2 w = texture(noise, p + vec2(t * 0.004, t * 0.007)).rg - 0.5;
	float mist = texture(noise, p * 0.8 - w * 0.06).b;
	if (mist < 0.25) return 0.0;
	float n = texture(noise, p * 1.4 + w * 0.2).r;
	float m = texture(noise, p * 3.7 + w * 0.32 + vec2(t * 0.005, 0.0)).g;
	float threads = pow(1.0 - abs(2.0 * n - 1.0), 5.0) * 0.75 + pow(1.0 - abs(2.0 * m - 1.0), 7.0) * 0.45;
	return (threads * smoothstep(0.25, 0.7, mist) + 0.1 * smoothstep(0.4, 0.8, mist)) * exp(-d * d * 2.2) * (1.0 - smoothstep(0.65, 1.0, d));
}

void fragment() {
	vec3 inside = min(v_at - song_lo[0].xyz, song_hi[0].xyz - v_at); // (how far from the walls)
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.0);
	if (d < 0.93 && min(inside.x, min(inside.y, inside.z)) > 0.0) { // (nothing to see outside: and it is a lot of picture, when you stand in the middle of it)
		float s = v_wisp > 0.5 ? silk(UV, v_seed, TIME) : 1.0 - smoothstep(0.35, 1.0, d);
		vec3 room = smoothstep(vec3(0.0), vec3(0.5, 0.35, 0.5), inside);
		ALBEDO = v_c.rgb * v_c.a * s * room.x * room.y * room.z;
	}
}
