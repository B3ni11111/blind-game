// Music is colour. Every note has its own (scripts/song.gd), and it travels: at any place you see
// the note that is passing there now. Slowly, like paint in water (the cloud, torn by noise), and
// over it, quicker and fainter, the rings of the singing itself. `song_far` is how far the colour
// is allowed to be: when the needle is lifted it is sucked back into it.
uniform sampler2D song_past : filter_linear, repeat_enable; // the last notes: colour, loudness
uniform vec4 song_src = vec4(0.0);  // where it comes from; w = where "now" is in song_past (0..1)
uniform float song_k = 0.0;         // how loud it is to you
uniform float song_far = 0.0;
uniform float song_span = 25.6;     // how many seconds song_past holds
uniform vec3 song_door = vec3(4.1, 1.0, 0.0); // the way out of the room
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

// How far the sound has come to get here (round the corner into the hallway).
float song_way(vec3 p) {
	if (p.x > 4.1) return distance(p, song_door) + distance(song_door, song_src.xyz);
	return distance(p, song_src.xyz);
}

float song_left(vec3 p) {
	if (song_dark.w < 0.05) return 1.0;
	float d = distance(p.xz, song_dark.xz);
	return smoothstep(song_dark.w * 0.45, song_dark.w * 1.15, d);
}

// The colour at `p` (rgb, already as bright as it should be). `n` = the way the surface faces.
vec3 song_at(vec3 p, vec3 n, float t) {
	if (song_k < 0.003 || p.z > 3.05 || p.y > 2.75 || p.z < -3.05 || (p.x > 4.1 && abs(p.z) > 0.75)) return vec3(0.0);
	float d = song_way(p);
	float torn = d + (sn3(p * 1.15 + vec3(0.0, -t * 0.11, t * 0.07)) - 0.5) * 2.4 + (sn3(p * 3.1 - t * 0.13) - 0.5) * 0.7;
	if (torn > song_far) return vec3(0.0);
	float edge = smoothstep(song_far, song_far - 1.1, torn);
	vec4 paint = texture(song_past, vec2(song_src.w - max(torn, 0.0) / 0.42 / song_span, 0.5));
	vec4 ring = texture(song_past, vec2(song_src.w - d / 3.4 / song_span, 0.5));
	float flow = 0.35 + 0.95 * smoothstep(0.25, 0.8, sn3(p * 1.7 + vec3(t * 0.16, -t * 0.21, 0.0)));
	float face = 0.45 + 0.55 * abs(dot(n, normalize(song_src.xyz - p)));
	float far = 1.0 / (1.0 + 0.09 * d * d);
	return (paint.rgb * (0.2 + 1.15 * paint.a) * flow + ring.rgb * ring.a * ring.a * 1.1) * edge * face * far * song_k * song_left(p);
}
