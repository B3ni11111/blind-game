// Smells that hang in the air (figure_breath, figure_stink): fine drifting dust, and a thin
// haze between it that is torn by noise, so it never looks like round blobs.
float h11(float n) { return fract(sin(n * 127.1) * 43758.5453); }
vec3 h13(float n) { return fract(sin(vec3(n * 127.1, n * 269.5, n * 419.2)) * 43758.5453); }

// A slow turning wind that carries neighbours the same way.
vec3 drift(vec3 p, float t) {
	return vec3(sin(p.y * 7.1 + t * 0.9) + sin(p.z * 11.3 - t * 0.7), 0.6 * sin(p.x * 8.3 + t * 0.8) + 0.4 * sin(p.z * 6.7 + t), sin(p.x * 9.7 - t * 0.8) + sin(p.y * 10.9 + t * 0.6)) * 0.5;
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract((i.x + i.y * 57.0 + vec4(0.0, 1.0, 57.0, 58.0)) * 0.1031); // its four corners at once, without a sine: this is asked for every point of every haze
	h *= h + 33.33;
	h = fract(h * (h + h));
	vec2 m = mix(h.xz, h.yw, f.x);
	return mix(m.x, m.y, f.y);
}

// How much smoke there is at `uv` of a puff (0..1 across), `seed` its own.
float wisp(vec2 uv, float seed, float t) {
	vec2 q = uv - 0.5;
	float d = length(q) * 2.0;
	if (d > 1.0) return 0.0;
	vec2 p = uv * 3.2 + vec2(seed * 31.0, seed * 17.0);
	float n = vnoise(p + vec2(t * 0.25, -t * 0.4)) * 0.62 + vnoise(p * 2.3 - vec2(t * 0.3, t * 0.2)) * 0.38;
	return smoothstep(0.32, 0.85, n) * exp(-d * d * 2.6) * (1.0 - smoothstep(0.7, 1.0, d));
}
