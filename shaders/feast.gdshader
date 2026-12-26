shader_type spatial;
// The best thing you ever ate (scripts/feast.gd). Everything round you goes out, and out of your mouth,
// below the middle of the picture, comes half an orange, as big as a sun: rind, pith, and the pieces
// between their white skins, one after the other, every drop in them lit from behind. Then they burst.
render_mode unshaded, blend_premul_alpha, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/smoke.gdshaderinc"
const float PIECES = 11.0;
uniform float dark = 0.0;          // how much of everything else is gone
uniform float wide = 0.0;          // how big it is (1: half the height of the picture)
uniform float lit = 0.0;           // how many of the pieces there are (0..1), from the middle to both sides
uniform float burst = 0.0;         // 0..1: the drops go, one after another; the skins between them last
uniform float lip = -1.0;          // where your mouth is
uniform float t = 0.0;
uniform vec4 bite = vec4(9.0);     // how long ago you bit (s), the last four times

vec2 h22(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.5, 1.0);
}

void fragment() {
	vec2 p = (SCREEN_UV - 0.5) * vec2(2.0 * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, -2.0) - vec2(0.0, lip);
	vec3 sum = vec3(0.0);
	float l = length(p);
	float r = l / max(wide, 0.001);
	if (wide > 0.002 && r < 1.12) {
		float a = atan(p.x, p.y) / TAU + 0.004 * sin(t * 0.4) + 0.0035 * sin(r * 11.0 + t * 0.3) * r;
		float s = a * PIECES + 0.5;
		float id = floor(s);
		float u = fract(s) * 2.0 - 1.0;
		float here = smoothstep(abs(id) - 1.0, abs(id), lit * 5.0); // the middle one first
		float side = (1.0 - abs(u)) * PI / PIECES * r;              // how far it is to the skin beside it
		float px = 1.5 / (VIEWPORT_SIZE.y * 0.5 * wide);           // (one point of the picture)
		// every bite goes through all of it
		float pulse = 0.0;
		for (int i = 0; i < 4; i++) {
			float g = l - bite[i] * 1.5;
			pulse += exp(-g * g * 9.0 - bite[i] * 1.1);
		}
		float light = (0.55 + 0.45 / (0.35 + l * 0.75)) * (0.9 + 0.1 * sin(t * 1.7 + a * 9.0)) + 1.1 * pulse;
		// the drops
		float top = 0.862 - 0.05 * pow(abs(u), 6.0);
		float in_ = smoothstep(0.0, 0.016, side - 0.007) * smoothstep(0.0, 0.02, top - r) * smoothstep(0.0, 0.05, r - 0.085 - 0.04 * u * u);
		if (in_ > 0.001 && here > 0.001) {
			vec2 q = vec2(u * 3.3 * (0.55 + 0.45 * r) + id * 40.0, r * 6.4 + 0.5 * abs(u));
			q.x += 0.16 * sin(r * 13.0 + id * 5.0);
			vec2 i = floor(q);
			float f1 = 9.0;
			float f2 = 9.0;
			vec2 own = vec2(0.0);
			vec2 off = vec2(0.0);
			for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
				vec2 c = i + vec2(float(x), float(y));
				vec2 h = h22(c);
				vec2 d = c + 0.14 + 0.72 * h - q;
				float m = dot(d, d);
				if (m < f1) { f2 = f1; f1 = m; own = h; off = d; } else if (m < f2) f2 = m;
			}
			float edge = sqrt(f2) - sqrt(f1);
			float full = smoothstep(0.02, 0.32, edge);
			float gone = clamp((burst * 1.02 - own.x * 0.66) / 0.34, 0.0, 1.0);
			float breathes = 0.72 + 0.28 * sin(t * (0.6 + own.y) + own.x * 40.0);
			vec3 juice = mix(vec3(0.5, 0.045, 0.0), vec3(1.0, 0.2, 0.006), full);
			juice = mix(juice, vec3(1.0, 0.42, 0.045), pow(full, 2.5) * (0.15 + 0.75 * own.y));
			juice *= (0.14 + 0.86 * full) * breathes;
			juice += vec3(1.0, 0.68, 0.3) * exp(-dot(off - vec2(-0.12, 0.2), (off - vec2(-0.12, 0.2)) * vec2(1.0, 0.35)) * 70.0) * (0.35 + 0.6 * own.x); // (the light catches in it)
			// it lets go of its skin, and draws itself together: a drop, a lamp, a point
			vec2 real = off * vec2(PI / PIECES * r / (3.3 * (0.55 + 0.45 * r)), 1.0 / 6.4) * wide;
			float big = mix(0.12, 0.014, sqrt(gone));
			float bead = smoothstep(big, big * 0.62, length(real)) * (0.55 + 0.45 * smoothstep(big, 0.0, length(real - vec2(-0.3, 0.3) * big)));
			juice = mix(juice, mix(vec3(1.0, 0.2, 0.006), vec3(1.0, 0.5, 0.1), gone) * bead * (1.0 + 1.6 * gone), smoothstep(0.0, 0.3, gone));
			sum += juice * in_ * here * light * (1.0 - smoothstep(0.86, 1.0, gone));
		}
		// the skins between them, and the white in the middle
		float skin = exp(-side * side / (0.000007 + px * px * 1.4)) * smoothstep(0.03, 0.12, r) * smoothstep(0.9, 0.86, r);
		float next = smoothstep(abs(id + sign(u)) - 1.0, abs(id + sign(u)), lit * 5.0);
		sum += vec3(1.0, 0.66, 0.4) * skin * 0.6 * max(here, next) * light * (1.0 - smoothstep(0.0, 0.3, burst * 1.35 - 1.05 + l * 0.45));
		float whole = here * (1.0 - smoothstep(0.35, 0.8, burst));
		sum += vec3(1.0, 0.6, 0.32) * smoothstep(0.1, 0.03, r) * 0.45 * light * whole;
		// pith and rind
		float grain = vnoise(vec2(a * 260.0, r * 60.0)) * vnoise(vec2(a * 610.0 + 9.0, r * 140.0));
		float pith = smoothstep(top - 0.004, top + 0.018, r) * smoothstep(0.945, 0.915, r);
		sum += vec3(1.0, 0.58, 0.28) * pith * (0.12 + 0.5 * grain) * light * whole;
		float rind = smoothstep(0.925, 0.945, r) * smoothstep(1.0, 0.99, r);
		vec2 pore = vec2(a * 330.0, r * 52.0);
		vec2 pd = fract(pore) - 0.3 - 0.4 * h22(floor(pore));
		sum += vec3(1.0, 0.19, 0.004) * rind * (0.32 + 0.5 * smoothstep(0.98, 1.0, r) + 1.2 * exp(-dot(pd, pd) * 26.0)) * light * whole;
		sum += vec3(1.0, 0.2, 0.01) * 0.16 * exp(-(r - 1.0) * (r - 1.0) * 420.0) * step(1.0, r) * whole * light;
	}
	ALBEDO = sum;
	ALPHA = dark;
}
