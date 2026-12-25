// The light of a fire (scripts/fire.gd). Heat is a thing you see without a click: what faces it
// glows, and whoever stands in front of it throws a shadow. The flames are low, so it goes up the walls.
uniform sampler2D fire_map : filter_nearest, repeat_disable; // how far it is to the nearest thing, all round (a depth cube map)
uniform vec4 fire_at = vec4(0.0);    // where it is, and how strongly it burns
uniform vec4 fire_men[6];            // whoever is about: x, z, how wide, how high the shoulders are
uniform vec4 fire_heads[6];          // and their heads: where, how big
uniform vec4 fire_arm_a = vec4(0.0); // one raised arm: from here (w: how thick)
uniform vec3 fire_arm_b = vec3(0.0); // to here
uniform int fire_me = -1;            // which of them this is (nobody stands in his own light)
uniform float fire_fall = 0.13;      // how fast it falls off (a match: fast)
uniform float fire_free = 0.0;       // 1: too small for the map

const vec3 FIRE_RIGHT[6] = vec3[](vec3(1, 0, 0), vec3(0, 0, 1), vec3(0, 0, -1), vec3(-1, 0, 0), vec3(1, 0, 0), vec3(1, 0, 0));
const vec3 FIRE_UP[6] = vec3[](vec3(0, 1, 0), vec3(0, 1, 0), vec3(0, 1, 0), vec3(0, 1, 0), vec3(0, 0, 1), vec3(0, 0, -1));
const vec3 FIRE_FWD[6] = vec3[](vec3(0, 0, -1), vec3(-1, 0, 0), vec3(1, 0, 0), vec3(0, 0, 1), vec3(0, 1, 0), vec3(0, -1, 0));

// How warm it is at p, on a surface that faces n (round: how much light creeps round corners).
float fire_on(vec3 p, vec3 n, float round_it) {
	if (fire_at.w < 0.003) return 0.0;
	vec3 d = fire_at.xyz - p;
	float l = max(length(d), 0.05);
	return fire_at.w * mix(max(dot(n, d / l), 0.0), 1.0, round_it) / (1.0 + l * l * fire_fall) * smoothstep(10.5, 7.5, l);
}

vec3 fire_tint(vec3 p) {
	return mix(vec3(1.0, 0.66, 0.3), vec3(1.0, 0.4, 0.12), smoothstep(0.4, 5.0, distance(p, fire_at.xyz)));
}

// Does it get there past the house itself?
bool fire_reaches(vec3 p, float slack) {
	if (fire_free > 0.5) return true;
	vec3 d = p - fire_at.xyz;
	float l = length(d);
	vec3 w = d / max(l, 1e-4);
	int f = 0;
	float m = -2.0;
	for (int i = 0; i < 6; i++) {
		float q = dot(w, FIRE_FWD[i]);
		if (q > m) { m = q; f = i; }
	}
	int R = textureSize(fire_map, 0).y;
	int ti = clamp(int((atan(dot(w, FIRE_RIGHT[f]) / m) / (PI / 4.0) * 0.5 + 0.5) * float(R)), 0, R - 1);
	int tj = clamp(int((atan(-dot(w, FIRE_UP[f]) / m) / (PI / 4.0) * 0.5 + 0.5) * float(R)), 0, R - 1);
	return l <= texelFetch(fire_map, ivec2(f * R + ti, tj), 0).r + slack;
}

// And past the people in the room (1: all of it).
float fire_past_them(vec3 p) {
	vec3 o = fire_at.xyz;
	vec3 d = p - o;
	float dh = dot(d.xz, d.xz) + 1e-4;
	float dd = dot(d, d) + 1e-4;
	float s = 1.0;
	for (int i = 0; i < 6; i++) {
		if (i == fire_me || fire_men[i].z <= 0.0) continue;
		float t = dot(fire_men[i].xy - o.xz, d.xz) / dh;
		if (t > 0.03 && t < 0.98) {
			float off = length(o.xz + d.xz * t - fire_men[i].xy);
			float y = o.y + d.y * t;
			float r = fire_men[i].z * mix(0.6, 1.0, smoothstep(0.0, fire_men[i].w * 0.6, y)); // narrower at the legs
			s *= 1.0 - (1.0 - smoothstep(r * 0.72, r * 1.1, off)) * (1.0 - smoothstep(fire_men[i].w - 0.04, fire_men[i].w + 0.05, y));
		}
		vec3 h = fire_heads[i].xyz - o;
		float th = dot(h, d) / dd;
		if (th > 0.03 && th < 0.98) s *= smoothstep(fire_heads[i].w * 0.78, fire_heads[i].w * 1.15, length(h - d * th));
	}
	if (fire_arm_a.w > 0.0) { // how near the light passes to the arm (two segments)
		vec3 e = fire_arm_b - fire_arm_a.xyz;
		vec3 q = o - fire_arm_a.xyz;
		float ee = dot(e, e) + 1e-4;
		float b = dot(d, e);
		float c = dot(d, q);
		float g = dot(e, q);
		float ta = clamp((b * g - c * ee) / max(dd * ee - b * b, 1e-4), 0.0, 1.0);
		float tb = clamp((b * ta + g) / ee, 0.0, 1.0);
		ta = clamp((b * tb - c) / dd, 0.0, 1.0);
		if (ta < 0.98) s *= smoothstep(fire_arm_a.w * 0.8, fire_arm_a.w * 1.3, length(q + d * ta - e * tb));
	}
	return s;
}
