shader_type spatial;
// What a song looks like when nothing holds it any more (scripts/trip.gd): dots that are a record,
// a flower, a tunnel, ribbons, birds, an orange grove, and go from one to the other. All of it is
// drawn by the tune itself: `sung(ago)` is the note she sang then (or, before it comes, will sing).
// INSTANCE_CUSTOM: four random numbers.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/dot.gdshaderinc"
uniform sampler2D tune : filter_linear, repeat_disable; // the whole song: r = note (0 low .. 1 high), g = how loud
uniform float tune_len = 52.0;                          // how long it is (s)
uniform vec2 again = vec2(49.5, 17.64);                 // where it goes back
uniform float at = 0.0;                                 // where the needle is (s)
uniform float t = 0.0;
uniform float hue = 0.6;
uniform vec3 mid = vec3(0.0);                           // the middle of it all, on the floor
uniform vec3 needle = vec3(0.0);                        // (from there)
uniform int form_a = 0;                                 // what they were...
uniform int form_b = 0;                                 // ...and what they are now
uniform float age_a = 0.0;                              // for how long (s)
uniform float age_b = 0.0;
uniform float morph = 1.0;
uniform float level = 0.0;
uniform float fly = 0.0;                                // how far you have flown along the tune (m)
uniform vec4 kick[8];                                   // your clicks: where, and how long ago (w)...
uniform float kick_k[8];                                // ...and how strong
varying vec3 v_col;
varying float v_soft;

float h1(float n) { return fract(sin(n * 12.9898) * 43758.5453); }

vec2 sung(float ago) {
	float s = at - ago;
	if (s > again.x) s += again.y - again.x;
	return texture(tune, vec2(max(s, 0.0) / tune_len, 0.5)).rg;
}

vec3 ink(float n, float turn) { // (scripts/song.gd, colour(): the same)
	float q = fract(hue + 0.46 * n + turn);
	if (q > 0.13 && q < 0.5) q = q < 0.32 ? 0.13 + (q - 0.13) * 0.21 : 0.5 - (0.5 - q) * 0.22;
	vec3 h = clamp(abs(fract(q + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
	return pow(mix(vec3(1.0), h, 0.86), vec3(1.7));
}

vec2 path(float s) { // where the tunnel runs (scripts/trip.gd: the same)
	return vec2(1.5 + 0.9 * sin(s * 0.23), 1.2 * sin(s * 0.17 + 1.0));
}

vec3 bird_way(float id, float q) {
	float a = q * 0.5 + id * 0.75;
	float r = 2.3 + 1.2 * sin(q * 0.31 + id * 1.7);
	return vec3(cos(a) * r, 1.7 + 1.2 * sin(q * 0.43 + id * 2.3), sin(a) * r);
}

void form(int f, vec4 r, float age, out vec3 p, out vec3 c, out float a, out float s) {
	p = vec3(0.0);
	c = vec3(1.0);
	a = 0.0;
	s = 1.0;
	float ang = r.x * TAU;
	if (f == 0) { // dust, far and wide
		float z = r.y * 2.0 - 1.0;
		vec3 d = vec3(sqrt(1.0 - z * z) * cos(ang + t * 0.03), z, sqrt(1.0 - z * z) * sin(ang + t * 0.03));
		p = d * (3.0 + 9.0 * r.z) + vec3(0.0, 1.0, 0.0);
		vec2 m = sung(r.z * 5.0);
		c = ink(m.x, r.w * 0.2);
		a = (0.05 + 0.3 * m.y) * r.w * r.w;
		s = 0.7;
	} else if (f == 1) { // a record, and in its grooves what she sang
		float g = floor(r.y * 25.0);
		float rad = 0.52 + g * 0.135;
		float th = ang + t * 0.62;
		vec2 m = sung(g * 0.24 + r.x * 0.24);
		float up = abs(sin(r.x * PI * (24.0 + 3.0 * g)));
		float k = smoothstep(g * 0.05, g * 0.05 + 0.6, age);
		p = vec3(cos(th) * rad * k, 0.02 + (0.02 + 0.85 * m.y * m.y) * up * (0.15 + 0.85 * r.z), sin(th) * rad * k);
		c = ink(m.x, g * 0.012);
		a = (0.14 + 1.5 * m.y * (0.3 + 0.7 * up)) * k;
	} else if (f == 2) { // a flower: six rounds of petals, opening
		float lay = floor(r.y * 6.0);
		float n = 5.0 + 2.0 * lay;
		float pet = floor(r.x * n);
		float v = pow(r.w, 0.6);
		float u = r.z * 2.0 - 1.0;
		u = sign(u) * pow(abs(u), 0.42);
		float open = smoothstep(0.35 * lay, 0.35 * lay + 3.4, age);
		vec2 m = sung(lay * 0.45 + v * 0.9);
		float lift = mix(1.52, 1.3 - 0.21 * lay, open) + 0.2 * m.y;
		float len = (0.95 + 0.62 * lay) * (0.3 + 0.7 * open);
		float bend = lift * (1.0 - 0.6 * v * open);
		float az = (pet + 0.5 * mod(lay, 2.0)) / n * TAU + t * (mod(lay, 2.0) < 0.5 ? 0.13 : -0.1);
		vec3 o = vec3(cos(az), 0.0, sin(az));
		float w = sin(PI * pow(v, 0.72)) * len * 1.35 / n;
		p = o * (0.42 + len * v * cos(bend)) + vec3(-o.z, 0.0, o.x) * u * w + vec3(0.0, 0.03 + len * v * sin(bend) + 0.06 * u * u, 0.0);
		c = ink(m.x, lay * 0.07 + v * 0.2);
		a = (0.16 + 0.95 * m.y) * mix(0.45, 1.5, smoothstep(0.72, 0.98, abs(u)));
	} else if (f == 3) { // a tunnel, and you fly through the tune as she sings it
		float n = 104.0;
		float base = floor(fly / 0.42) - 6.0;
		float k = floor(r.y * n);
		k += n * ceil((base - k) / n);
		float sp = k * 0.42;
		vec2 m = sung((fly - sp) / 3.2);
		float lobes = 3.0 + mod(floor(k / 13.0), 4.0);
		float rad = 1.5 + 0.85 * m.y + 0.3 * sin(lobes * ang + sp * 0.55 + t * 0.9);
		vec2 q = path(sp);
		p = vec3(sp, q.x + cos(ang) * rad, q.y + sin(ang) * rad);
		c = ink(m.x, 0.3 * sin(2.0 * ang + sp * 0.3) + sp * 0.02);
		a = (0.22 + 2.6 * m.y * (0.35 + 0.65 * smoothstep(-0.3, 1.0, sin(lobes * ang + sp * 0.55 + t * 0.9)))) * smoothstep(40.0, 20.0, sp - fly);
		s = 1.25;
	} else if (f == 4) { // ribbons, one for each voice: the tune, written in the air
		float id = floor(r.x * 7.0);
		float al = r.y;
		float back = mod(id, 2.0) < 0.5 ? 1.0 : -1.0;
		float th = id / 7.0 * TAU + back * (al * 5.2 - t * 0.55);
		float rad = 1.75 + 0.8 * sin(al * 5.0 + id * 1.9 + t * 0.2) + 0.12 * id;
		vec2 m = sung(al * 3.2 + id * 0.12);
		float up = 1.25 + (m.x - 0.45) * 1.7 + 0.35 * sin(id * 2.1 + al * 4.0 + t * 0.5);
		float tw = al * 9.0 + t * 1.1 + id;
		float b = (r.z - 0.5) * (0.1 + 0.3 * m.y + 0.08 * sin(al * 9.0));
		p = vec3(cos(th) * (rad + b * sin(tw)), up + b * cos(tw), sin(th) * (rad + b * sin(tw)));
		c = ink(m.x, id * 0.09);
		a = (0.12 + 1.25 * m.y) * smoothstep(1.0, 0.55, al) * smoothstep(0.0, 0.05, al) * mix(0.55, 1.4, smoothstep(0.38, 0.5, abs(r.z - 0.5)));
		a *= smoothstep(al * 2.5, al * 2.5 + 0.6, age);
	} else if (f == 5) { // birds
		float id = floor(r.x * 46.0);
		float one = fract(r.x * 46.0);
		float q = t * (0.9 + 0.3 * h1(id)) + id;
		vec3 o = bird_way(id, q);
		vec3 ahead = normalize(bird_way(id, q + 0.08) - o);
		vec3 side = normalize(cross(ahead, vec3(0.0, 1.0, 0.0)));
		vec3 top = cross(side, ahead);
		float big = 0.62 + 0.5 * h1(id + 7.0);
		float beat = sin(t * (7.0 + 3.0 * h1(id + 3.0)) + id * 2.0);
		if (r.y < 0.16) {
			float z = r.z - 0.5;
			p = o + big * (ahead * z * 0.42 + (side * cos(one * TAU) + top * sin(one * TAU)) * 0.028 * cos(z * PI));
		} else {
			float l = one < 0.5 ? -1.0 : 1.0;
			float sp = sqrt(r.w);
			float back = (r.z - 0.35) * 0.24 * (1.0 - 0.75 * sp) + 0.1 * sp * sp;
			p = o + big * (side * l * sp * 0.5 * (1.0 - 0.18 * abs(beat)) - ahead * back + top * (beat * 0.34 * sp * sp + 0.05 * sp));
		}
		vec2 m = sung(h1(id + 1.0) * 1.6);
		c = ink(m.x, h1(id) * 0.5);
		a = (0.4 + 1.0 * m.y) * smoothstep(h1(id + 5.0) * 2.0, h1(id + 5.0) * 2.0 + 0.7, age);
		s = 0.85;
	} else if (f == 6) { // she smelled of oranges
		float n = floor(r.w * 6.0);
		float own = fract(r.w * 6.0);
		float az0 = (n + 0.5) / 6.0 * TAU;
		vec3 pos = vec3(cos(az0), 0.0, sin(az0)) * (2.7 + 0.5 * h1(n + 2.0));
		vec3 dir = normalize(vec3(0.1 * sin(n * 5.0), 1.0, 0.1 * cos(n * 3.0)));
		float len = 0.66 + 0.16 * h1(n + 9.0);
		float id = n * 7.0 + 1.0;
		float q = r.x;
		float lvl = floor(6.0 * pow(r.y, 0.5));
		for (int i = 0; i < 6; i++) {
			if (float(i) >= lvl) break;
			pos += dir * len;
			q *= 3.0;
			float ch = floor(q);
			q -= ch;
			id = mod(id * 3.0 + ch + 1.0, 7919.0);
			vec3 e1 = normalize(cross(dir, abs(dir.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
			vec3 e2 = cross(dir, e1);
			float az = (ch + 0.7 * h1(id)) * TAU / 3.0;
			float tilt = 0.4 + 0.4 * h1(id + 0.4);
			dir = normalize(dir * cos(tilt) + (e1 * cos(az) + e2 * sin(az)) * sin(tilt) + vec3(0.0, 0.1, 0.0));
			len *= 0.77;
		}
		float z = r.z * 2.0 - 1.0;
		vec3 ball = vec3(sqrt(1.0 - z * z) * cos(own * 97.0 * TAU), z, sqrt(1.0 - z * z) * sin(own * 97.0 * TAU));
		float grown = smoothstep(lvl * 0.5, lvl * 0.5 + 0.8, age - 0.4 * r.z);
		vec2 m = sung(lvl * 0.3 + 0.4);
		if (lvl > 4.5 && h1(id * 1.7) < 0.42) {
			p = pos + dir * len + vec3(0.0, -0.1, 0.0) + ball * 0.125 * grown;
			c = vec3(1.0, 0.27, 0.015);
			a = (1.3 + 1.2 * m.y) * (0.55 + 0.45 * ball.y) * grown;
			s = 1.15;
		} else {
			p = pos + dir * len * r.z * grown + ball * (0.05 * pow(0.55, lvl) + (lvl > 4.5 ? 0.07 : 0.0));
			c = lvl > 4.5 ? mix(vec3(0.75, 0.8, 1.0), ink(m.x, 0.1), 0.5) : mix( // (no green leaves: green is something else)
				vec3(0.9, 0.85, 1.0), ink(m.x, lvl * 0.09), 0.82);
			a = (0.2 + 0.55 * m.y) * grown;
		}
		p.x += 0.05 * sin(t * 0.8 + p.y * 1.3 + n) * p.y;
	} else if (f == 7) { // back into the needle
		p = needle + 0.01 * (r.xyz - 0.5);
		vec2 m = sung(0.1);
		c = ink(m.x, r.w * 0.3);
		a = 0.02;
	}
}

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	vec3 pa, pb, ca, cb;
	float aa, ab, sa, sb;
	form(form_b, r, age_b, pb, cb, ab, sb);
	vec3 p = pb;
	vec3 c = cb;
	float a = ab;
	float s = sb;
	if (morph < 1.0) { // each in its own time, and none of them in a straight line
		form(form_a, r, age_a, pa, ca, aa, sa);
		float own = fract(r.x * 7.7 + r.y * 3.3);
		float k = smoothstep(own * 0.5, own * 0.5 + 0.5, morph);
		p = mix(pa, pb, k);
		c = mix(ca, cb, k);
		a = mix(aa, ab, k) + 0.12 * k * (1.0 - k);
		s = mix(sa, sb, k);
		float w = 4.0 * k * (1.0 - k);
		float sw = w * (0.5 + 0.7 * r.w);
		p.xz = mat2(vec2(cos(sw), sin(sw)), vec2(-sin(sw), cos(sw))) * p.xz;
		p.y += w * 0.7 * (r.z - 0.2);
	}
	p += mid;
	for (int i = 0; i < 8; i++) { // your clicks go through it all, a ring each
		if (kick[i].w > 4.0) continue;
		vec3 d = p - kick[i].xyz;
		float l = length(d);
		float g = l - kick[i].w * 5.0;
		float w = kick_k[i] * exp(-g * g * 2.2 - kick[i].w * 0.9);
		p += d / max(l, 0.05) * w * 0.3;
		a += w * 1.1 * (0.3 + 0.7 * r.w);
	}
	vec4 vc = VIEW_MATRIX * vec4(p, 1.0);
	a *= level * smoothstep(0.12, 0.6, -vc.z);
	float size = max(0.0042, -vc.z * 0.0012) * s * (0.7 + 0.7 * r.w * r.w);
	v_soft = smoothstep(0.5, 1.0, r.z) * 0.6 + 0.2;
	v_col = c * a;
	vc.xy += CORNER(size);
	DOT_SIZE(size, -vc.z)
	POSITION = a > 0.004 ? PROJECTION_MATRIX * vc : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	ALBEDO = v_col * (1.0 - smoothstep(1.0 - v_soft, 1.0, length(DOT_UV - 0.5) * 2.0));
}
