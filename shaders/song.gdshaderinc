// Music is colour. Every note has its own (scripts/song.gd), and it travels: at any place you see
// the note that is passing there now. Slowly, like paint in water (the cloud, torn by noise), and
// over it, quicker and fainter, the rings of the singing itself. `song_far` is how far the colour
// is allowed to be: when the needle is lifted it is sucked back into it.
uniform sampler2D song_past : filter_linear, repeat_enable; // the last notes: colour, loudness
uniform vec4 song_src = vec4(0.0);  // where it comes from; w = where "now" is in song_past (0..1)
uniform float song_k = 0.0;         // how loud it is to you
uniform float song_far = 0.0;
uniform float song_many = 0.2;      // how many colours there are at once: the record's own (0) .. all of them (1)
uniform float song_span = 25.6;     // how many seconds song_past holds
const int SONG_ROOMS = 7;
uniform vec4 song_lo[SONG_ROOMS];    // the rooms it gets to: a corner, and how far it has come when it comes in (w)
uniform vec4 song_hi[SONG_ROOMS];    // the other corner
uniform vec4 song_in[SONG_ROOMS];    // where it comes in
uniform vec4 song_dark = vec4(0.0);  // where he walks the colour goes out (xyz, how far round him)

float sn3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 e = vec2(0.0, 1.0);
	vec4 a = vec4(dot(i, vec3(127.1, 311.7, 74.7)), dot(i + e.yxx, vec3(127.1, 311.7, 74.7)), dot(i + e.xyx, vec3(127.1, 311.7, 74.7)), dot(i + e.yyx, vec3(127.1, 311.7, 74.7)));
	vec4 lo = fract(sin(a) * 43758.5);
	vec4 hi = fract(sin(a + 74.7) * 43758.5);
	vec4 m = mix(lo, hi, f.z);
	return mix(mix(m.x, m.y, f.x), mix(m.z, m.w, f.x), f.y);
}

// How far the sound has come to get here, from room to room (-1: it doesn't get here).
float song_way(vec3 p) {
	for (int i = 0; i < SONG_ROOMS; i++) {
		if (all(greaterThan(p, song_lo[i].xyz)) && all(lessThan(p, song_hi[i].xyz)))
			return song_lo[i].w + distance(p, song_in[i].xyz);
	}
	return -1.0;
}

// Round the colour wheel by `a` radians.
vec3 hue_turn(vec3 c, float a) {
	const vec3 k = vec3(0.57735);
	return max(c * cos(a) + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - cos(a)), 0.0);
}

// (No green in it, whatever is mixed with whatever: scripts/song.gd, colour().)
vec3 not_green(vec3 c) {
	float g = max(c.g - max(c.r, c.b), 0.0);
	return c.r > c.b ? vec3(c.r + g, c.g - 0.3 * g, c.b) : vec3(c.r, c.g - 0.3 * g, c.b + g);
}

float song_left(vec3 p) {
	if (song_dark.w < 0.05) return 1.0;
	float d = distance(p.xz, song_dark.xz);
	return smoothstep(song_dark.w * 0.45, song_dark.w * 1.15, d);
}

// The colour at `p` (rgb, already as bright as it should be). `n` = the way the surface faces.
vec3 song_at(vec3 p, vec3 n, float t) {
	if (song_k < 0.003) return vec3(0.0);
	float d = song_way(p);
	if (d < 0.0) return vec3(0.0);
	float place = sn3(p * 1.15 + vec3(0.0, -t * 0.11, t * 0.07)) - 0.5;
	float torn = d + place * 2.4 + (sn3(p * 3.1 - t * 0.13) - 0.5) * 0.7;
	if (torn > song_far) return vec3(0.0);
	float edge = smoothstep(song_far, song_far - 1.1, torn);
	vec4 paint = texture(song_past, vec2(song_src.w - max(torn, 0.0) / 0.42 / song_span, 0.5));
	vec4 ring = texture(song_past, vec2(song_src.w - d / 3.4 / song_span, 0.5));
	float flow = 0.35 + 0.95 * smoothstep(0.25, 0.8, sn3(p * 1.7 + vec3(t * 0.16, -t * 0.21, 0.0)));
	float face = 0.45 + 0.55 * abs(dot(n, normalize(song_src.xyz - p)));
	float far = 1.0 / (1.0 + 0.09 * d * d);
	float turn = (place * 8.0 + 0.5 * p.y) * song_many;
	vec3 lit = hue_turn(paint.rgb, turn) * (0.3 + (1.2 + 0.7 * song_many) * paint.a) * flow;
	lit += hue_turn(ring.rgb, turn * 0.5 + 2.4 * song_many) * ring.a * ring.a * (1.1 + 0.9 * song_many);
	return not_green(lit) * edge * face * far * song_k * song_left(p);
}
