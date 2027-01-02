shader_type spatial;
// The orange tree that a slice of orange cake is (scripts/feast.gd; grown by tools/gen_tree.mjs). It comes
// out of your plate, and over you; and when you swallow it goes back to where it came from. What every
// dot is, it brings along in its matrix: where it is | the middle of what it belongs to | the way it
// faces | when it comes, what it is (0 wood, 1 a leaf, 2 an orange, 3 a flower, 4 a petal, falling),
// its own number. INSTANCE_CUSTOM: its colour (the oranges' light on it is in there), how big it is.
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/dot.gdshaderinc"
#include "res://shaders/mind.gdshaderinc"
#include "res://shaders/smoke.gdshaderinc"
uniform vec3 root = vec3(0.0);     // where it stands
uniform float turned = 0.0;        // which way
uniform float wood = 0.0;          // how far it has grown (0..1)...
uniform float fruit = 0.0;         // ...how many of the oranges there are
uniform float bloom = 0.0;
uniform float falling = 0.0;       // petals
uniform vec3 mouth = vec3(0.0);
uniform float gone = 0.0;          // you have swallowed: for so long (s)
uniform float level = 1.0;
uniform float t = 0.0;
uniform vec4 wave[4];              // every bite goes through it, from there; for so long (s) already
varying vec3 v_col;

float pops(float k) { // (a little too big at first)
	k = clamp(k, 0.0, 1.0);
	float q = k - 1.0;
	return 1.0 + 2.4 * q * q * q + 1.4 * q * q;
}

void vertex() {
	vec3 at = MODEL_MATRIX[0].xyz;
	vec3 mid = MODEL_MATRIX[1].xyz;
	vec3 face = MODEL_MATRIX[2].xyz;
	vec3 is = MODEL_MATRIX[3].xyz;
	vec4 c = INSTANCE_CUSTOM;
	float k = 1.0;
	float a = 1.0;
	vec3 p = at;
	bool round_ = false;
	if (is.y < 0.5) {
		float ahead = wood * 1.06 - is.x;
		a = smoothstep(0.0, 0.012, ahead) * (1.0 + 2.2 * exp(-ahead * ahead * 900.0)); // (where it is growing, it is brightest)
		round_ = true;
	} else if (is.y < 1.5) {
		k = pops((wood * 1.3 - is.x - 0.05 - 0.1 * h11(mid.x * 31.0 + mid.y * 17.0)) / 0.14);
		p = mid + (at - mid) * k;
		a = step(0.01, k);
	} else if (is.y < 2.5) {
		k = pops((fruit * 1.35 - 0.35 * is.x - 0.65 * h11(mid.x * 13.0 + mid.z * 7.0)) / 0.3);
		p = mid + vec3(0.0, 0.035 * (1.0 - k), 0.0) + (at - mid) * k;
		a = step(0.01, k);
		round_ = true;
	} else if (is.y < 3.5) {
		k = pops((bloom * 1.3 - h11(mid.x * 41.0 + mid.y * 23.0)) / 0.3);
		p = mid + (at - mid) * k;
		a = step(0.01, k) * (0.8 + 0.5 * exp(-(bloom * 1.3 - k) * 3.0));
	} else {
		float one = is.x * 170.0;
		float way = t * (0.045 + 0.035 * h11(one)) + mid.y;
		float down = fract(way);
		float spin = t * (0.7 + 1.1 * h11(one + 3.0)) + one;
		vec3 o = at - mid;
		o.xy = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * o.xy;
		o.yz = mat2(vec2(cos(spin * 0.7), sin(spin * 0.7)), vec2(-sin(spin * 0.7), cos(spin * 0.7))) * o.yz;
		p = vec3(mid.x + 0.09 * sin(way * 19.0 + one), 1.55 - 1.75 * down, mid.z + 0.09 * cos(way * 15.0 + one * 2.0)) + o;
		a = smoothstep(0.0, 0.08, down) * smoothstep(1.0, 0.85, down) * step(h11(one + 9.0), falling) * falling;
	}
	float high = max(p.y, 0.0);
	p.x += (0.02 * sin(t * 0.7 + p.y * 1.4) + 0.008 * sin(t * 1.9 + at.z * 5.0)) * high * high;
	p.z += (0.014 * sin(t * 0.53 + p.y * 1.1 + 2.0) + 0.006 * sin(t * 2.3 + at.x * 5.0)) * high * high;
	mat2 way = mat2(vec2(cos(turned), -sin(turned)), vec2(sin(turned), cos(turned)));
	p.xz = way * p.xz;
	face.xz = way * face.xz;
	p += root;
	float glow = 0.0;
	for (int i = 0; i < 4; i++) {
		if (wave[i].w > 3.0) continue;
		vec3 d = p - wave[i].xyz;
		float l = length(d);
		float g = l - wave[i].w * 1.25;
		float w = exp(-g * g * 42.0 - wave[i].w * 0.7);
		p += d / max(l, 0.05) * w * 0.035;
		glow += w;
	}
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 to = normalize(p - eye);
	vec3 col = c.rgb;
	if (is.y > 1.5 && is.y < 2.5) { // a lamp: lit from inside, and by the ones above it
		float edge = 1.0 - abs(dot(face, to));
		col *= 0.34 + 0.72 * max(0.0, dot(face, normalize(vec3(0.25, 0.75, 0.4)))) + 0.5 * edge * edge;
		col *= 0.86 + 0.14 * sin(t * 1.3 + mid.x * 9.0 + mid.y * 5.0);
	}
	if (round_ && dot(face, to) > 0.05) a = 0.0; // (its other side)
	col += (col * 1.6 + vec3(0.25, 0.1, 0.02)) * glow;
	if (gone > 0.0) { // down it goes: the nearest first
		float far = distance(p, mouth);
		float q = clamp((gone - far * 0.22) / 0.42, 0.0, 1.0);
		p = mix(p, mouth, q * q * (1.5 - 0.5 * q));
		a *= 1.0 - q * q * q;
		col *= 1.0 + 1.5 * q;
	}
	vec4 vc = VIEW_MATRIX * vec4(p, 1.0);
	a *= level * smoothstep(0.07, 0.22, -vc.z);
	float size = 0.0036 * c.a;
	float least = -vc.z * 0.00095;
	a *= min(1.0, size / least + 0.25);
	vc.xy += mind_move(p, TIME) + CORNER(max(size, least));
	DOT_SIZE(max(size, least), -vc.z)
	v_col = col * a;
	POSITION = a > 0.004 ? PROJECTION_MATRIX * vc : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	ALBEDO = v_col * (1.0 - smoothstep(0.35, 1.0, length(DOT_UV - 0.5) * 2.0));
}
