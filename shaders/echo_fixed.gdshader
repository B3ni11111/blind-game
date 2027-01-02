shader_type spatial;
// The fixed dots of the house (scripts/world_dots.gd). Every dot sits on a surface, always in
// the same place; an echo lights the ones it reached. Up to 4 scans are kept (they add up):
// for each, the scanner gives the depth cube map of what the rays hit from where you stood,
// and a dot is lit if it was the nearest thing in its direction (a shadow-map test).
// It lights when the wave reaches it (one ring going out from you), at a brightness set by
// its distance from where you stood: near = bright, far = dim. Edges and corners are the
// brightest, so the structure of the house shows. Nothing flashes and then dims.
// NORMAL: outward. CUSTOM0: echo material (+0.5 = an edge dot). What is right in front of you is drawn as
// squares that lie on their surface (SQUARES; there INSTANCE_CUSTOM is both: xyz and w), the rest as points.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/dot.gdshaderinc"

uniform sampler2D scan0 : filter_nearest, repeat_disable;
uniform sampler2D scan1 : filter_nearest, repeat_disable;
uniform sampler2D scan2 : filter_nearest, repeat_disable;
uniform sampler2D scan3 : filter_nearest, repeat_disable;
uniform vec3 origin[4];
uniform vec3 basis_x[4];  // the scan's yaw basis (columns), inverse = transpose
uniform vec3 basis_z[4];
uniform float t0[4];       // when the wave left
uniform float fade[4];     // 1 = fresh, 0 = gone (fades while you walk)
uniform vec4 wet = vec4(0.0);  // whose click it was: 1 is his (slow, and wet: big soft dots, and the colour of his breath)
uniform int face_res = 60;
uniform float now = 0.0;
uniform float wave_speed = 16.0;
uniform float max_dist[4]; // how far each of them carries
uniform float loud = 0.0;  // a loud place: the noise in it is as good as light (0..1)
uniform float texel_angle = 0.026;
// Touch: places your body is on right now (xyz, w = strength 0..1) and how wide each patch
// is. 0 is your reaching hand; the rest are footfalls and things you bumped into, dying away.
uniform vec4 touches[12];
uniform float touch_r[12];
// Sound lights its surroundings: what is making noise right now throws a weak, soft light on
// the dots near it (xyz + how loud it is to you), only inside its own room (lo..hi). When the
// house goes quiet, this is what goes dark.
uniform vec4 amb[14];
uniform float amb_r[14];
uniform vec3 amb_lo[14];
uniform vec3 amb_hi[14];
uniform float tremble = 0.0;         // fear: the dots shake (0..1)
#include "res://shaders/mind.gdshaderinc"
// Rain on the garden: every drop that hits something is a tiny sound, just there. So the rain
// draws whatever faces the sky, as far out as `rain_reach` from you.
uniform float rain_out = 0.0;
uniform float rain_reach = 30.0;
uniform vec4 rain_quiet = vec4(0.0); // (x0, z0, x1, z1) a place where the ground is soft, and the rain makes no sound
// A room that lets go of itself (scripts/trip.gd): its walls come down like petals, with whatever
// stands against them, and the ceiling goes up like smoke.
uniform float trip = 0.0;            // how far (0..1)
uniform float trip_bare = 0.0;       // 1: it is not there at all
uniform float smoke = 0.0;           // how thick it is: it hides everything but echoes
uniform float whole = 0.0;           // you hear all of the house at once: its edges, through every wall
uniform float trip_on = 0.0;         // while it does, there is nothing else in the world
uniform float trip_beat = 0.0;       // how loud she sings
uniform vec3 trip_lo = vec3(0.0);
uniform vec3 trip_hi = vec3(1.0);
uniform vec3 hole_at = vec3(0.0);    // a hole in a floor (somebody took a board out): its middle
uniform vec2 hole = vec2(0.0);       // half as long as it is, half as wide
#include "res://shaders/song.gdshaderinc"
#include "res://shaders/fire_light.gdshaderinc" // (and cube.gdshaderinc with it)

varying float v_light;
varying vec3 v_tint;
varying float v_edge;
varying float v_soft;
varying flat float v_grain;   // right in front of you a dot is a pinch of fine grains
varying flat float v_seed;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec4 fetch(int k, ivec2 tc) {
	if (k == 0) return texelFetch(scan0, tc, 0);
	if (k == 1) return texelFetch(scan1, tc, 0);
	if (k == 2) return texelFetch(scan2, tc, 0);
	return texelFetch(scan3, tc, 0);
}

vec3 let_go(vec3 p, float h, float h2, out float there) {
	vec3 mid = vec3((trip_lo.x + trip_hi.x) * 0.5, trip_lo.y, (trip_lo.z + trip_hi.z) * 0.5);
	vec3 far = vec3(trip_hi - trip_lo) * vec3(0.5, 1.0, 0.5);
	vec3 q = p - mid;
	there = 1.0 - trip_bare;
	if (any(greaterThan(abs(q - vec3(0.0, far.y * 0.5, 0.0)), far * vec3(1.0, 0.5, 1.0) + 0.09))) {
		there = 0.0;
		return p;
	}
	if (q.y > far.y - 0.1) {
		float k = smoothstep(0.0, 1.0, trip * 1.5 - h * 0.5);
		float a = k * (1.2 + 2.2 * h2) + 0.1 * k * TIME;
		q.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q.xz * (1.0 + 1.7 * k * h);
		q.y += k * (0.6 + 4.0 * h2);
		there *= 1.0 - 0.6 * k;
	} else {
		vec2 in_ = far.xz - abs(q.xz);
		bool x = in_.x < in_.y;
		float d = max(x ? in_.x : in_.y, 0.0);
		float s = x ? sign(q.x) : sign(q.z);
		float w = smoothstep(1.15, 0.45, d) * smoothstep(0.0, 0.06, q.y);
		float e = trip * trip * (3.0 - 2.0 * trip);
		float a = w * (e * 1.62 + 0.05 * trip * sin(TIME * 1.1 + (x ? q.z : q.x) * 1.5) + 0.12 * trip_beat * smoothstep(0.0, 0.1, trip) * (0.3 + q.y * 0.4));
		float from = x ? far.x : far.z;
		float o = from - d * cos(a) + q.y * sin(a);
		q.y = q.y * cos(a) + d * sin(a);
		if (x) q.x = s * o; else q.z = s * o;
	}
	return mid + q;
}

void vertex() {
#ifdef SQUARES
	vec3 wpos = MODEL_MATRIX[3].xyz;
	vec4 cd = INSTANCE_CUSTOM;
#else
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 cd = vec4(NORMAL, CUSTOM0.x);
#endif
	vec3 nrm = cd.xyz;
	float mat = floor(cd.w + 0.01);
	bool edge = cd.w - mat > 0.25;
	vec3 to_cam = INV_VIEW_MATRIX[3].xyz - wpos;
	// Most of the dots cannot be seen: what they lie on faces away from you (the far side of a wall), or they
	// are out of the picture. Done with them, before anything about them is worked out.
	bool away = !edge && dot(nrm, to_cam) < 0.0 && trip < 0.02 && whole <= 0.0;
	float h = hash(wpos.xz * 3.1 + wpos.y * 7.7);
	float h2 = hash(wpos.xy * 5.3 + wpos.z * 2.9);
	vec3 goes = wpos; // where it is now, when the room lets go of it
	float there = 1.0;
	if (trip_on > 0.5) goes = let_go(wpos, h, h2, there);
	vec3 seen = (VIEW_MATRIX * vec4(goes, 1.0)).xyz;
	vec2 open_ = max(-seen.z, 0.0) / abs(vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1])) + 0.25; // (and a little: they move about)
#ifdef SQUARES
	bool others = edge || seen.z < -2.2;
#else
	bool others = !edge && seen.z > -2.1;
#endif
	if (away || others || there < 0.01 || seen.z > 0.15 || any(greaterThan(abs(seen.xy), open_))) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	} else {
	float best = 0.0;
	float his = 0.0;
	int R = face_res;
	for (int k = 0; k < 4; k++) {
		if (fade[k] <= 0.001) continue;
		vec3 d = wpos - origin[k];
		float dist = length(d);
		float far = max_dist[k];
		if (dist > far || dist < 0.05) continue;
		float age = now - (t0[k] + dist / wave_speed);
		if (age < 0.0) continue; // the wave isn't there yet
		vec3 dirw = d / dist;
		vec3 by = vec3(0.0, 1.0, 0.0);
		vec3 l = vec3(dot(dirw, basis_x[k]), dot(dirw, by), dot(dirw, basis_z[k])); // scan space
		vec4 s = fetch(k, cube_texel(l, R));
		if (s.a < 0.5 || s.r <= 0.0) continue; // not cast yet, or nothing came back
		float facing = abs(dot(nrm, -dirw));
		float tol = 0.05 + dist * texel_angle * (edge ? 1.5 : 1.0) / max(facing, 0.15);
		if (dist > s.r + tol) continue; // something nearer was in the way
		// brightness: distance from where you stood, how squarely the surface faced you
		// near = bright, dimming toward the edge of the echo's reach (gone at max_dist)
		float near = exp(-dist / (far * 0.45)) * smoothstep(far, far * 0.75, dist);
		float b;
		if (edge) {
			b = (0.18 + 1.1 * near) * smoothstep(far, far * 0.75, dist);
		} else {
			b = (0.05 + 0.75 * near) * (0.35 + 0.65 * facing);
		}
		if (mat > 1.5 && mat < 2.5) b *= 0.7 + 0.3 * sin(TIME * 2.6 + dist * 1.5); // hollow: breathing
		if (mat > 2.5 && mat < 3.5) {
			if (!edge && h < 0.5) b = 0.0;                                  // glass: patchy
			b *= mix(0.4, 1.2, step(0.45, hash(wpos.xy + floor(TIME * 22.0)))); // and shimmering
		}
		if (!edge && nrm.y < -0.5) b *= 0.16; // the ceiling: barely there, it says nothing about where you are
		b *= 1.0 + 0.7 * exp(-age * 18.0); // the ring: a little brighter as the wave passes
		if (wet[k] > 0.0) b = (b * 1.1 + 0.16 * smoothstep(far, far * 0.6, dist) * (0.4 + 0.6 * facing)) * (edge ? 0.7 : 1.0);
		his = b * fade[k] > best ? wet[k] : his;
		best = max(best, b * fade[k]);
	}
	// Touch: the patch of surface under your hand shows, whether or not an echo reached it.
	for (int k = 0; k < 12; k++) {
		if (touches[k].w <= 0.001) continue;
		float td = distance(wpos, touches[k].xyz);
		best = max(best, touches[k].w * smoothstep(touch_r[k], touch_r[k] * 0.1, td) * (edge ? 1.3 : 0.85));
	}
	// Background noise: a dim, low-resolution light round whatever makes it (fewer, softer dots).
	float heard = 0.0;
	if (edge || h < 0.62 + loud) {
		for (int k = 0; k < 14; k++) {
			if (amb[k].w <= 0.004) continue;
			vec3 av = amb[k].xyz - wpos;
			float ad = length(av);
			if (ad > amb_r[k] || any(lessThan(wpos, amb_lo[k])) || any(greaterThan(wpos, amb_hi[k]))) continue;
			float fall = 1.0 - ad / amb_r[k];
			float fc = edge ? 1.0 : (0.2 + 0.8 * max(dot(nrm, av / max(ad, 0.01)), 0.0));
			heard += amb[k].w * fall * fall * fc * (edge ? 1.0 : 0.62);
		}
		heard = min(heard, 0.5 + 1.2 * loud) * (0.6 + 0.4 * sin(TIME * (1.2 + h * 2.6) + h * 50.0));
		if (nrm.y < -0.5) heard *= 0.2 + 0.25 * loud;
	}
	// (dry: under the porch, and indoors. The upper floor stands east of x 4.2, up to z 5.1)
	bool sky = wpos.z > 5.42 ? (wpos.x < 4.75 || wpos.y > 2.62 || wpos.z > 13.3) : (wpos.y > 2.62 && (wpos.x < 4.24 || wpos.z > 5.1 || wpos.y > 5.28));
	vec2 soft = wpos.xz + (h - 0.5) * 0.14;
	bool quiet = wpos.y < 0.1 && all(greaterThan(soft, rain_quiet.xy)) && all(lessThan(soft, rain_quiet.zw));
	if (rain_out > 0.003 && sky && !quiet) {
		float dc = length(to_cam);
		float open = max(max(nrm.y, 0.0), 0.1 + 0.25 * max(nrm.z, 0.0)); // the wind blows it at the front of the house
		float drum = mat > 1.5 && mat < 2.5 ? 1.6 : 1.0;
		float turn = TIME * (0.9 + h * 1.2) + h * 71.0;
		float hit = step(1.0 - min((edge ? 0.8 : 0.34) * open * drum, 0.95), hash(vec2(floor(turn), h * 977.0))) * exp(-fract(turn) * 2.6);
		float drops = (hit * (edge ? 0.75 : 0.95) + (edge ? 0.10 : 0.02) * open) * drum * exp(-dc * 0.12);
		heard = max(heard, rain_out * drops * smoothstep(rain_reach, rain_reach - 2.0, dc));
	}
	if (whole > 0.0) best = max(best, whole * (edge ? 0.12 + 0.2 * h : (nrm.y > 0.5 ? 0.07 * h : 0.0)));
	float is_heard = heard / max(heard + best * 1.5, 1e-4);
	v_light = max(best, heard);
	v_edge = edge ? 1.0 : 0.0;
	v_tint = mix(vec3(0.92, 0.95, 1.0), mix(vec3(0.5, 0.66, 1.0), vec3(0.95, 0.95, 0.9), loud), is_heard); // heard, not echoed: colder
	v_tint = mix(v_tint, vec3(0.8, 0.95, 0.6), his * 0.8 * (1.0 - is_heard));
	if (song_k > 0.003) { // music: its colours lie over everything
		vec3 sum = v_tint * v_light + song_at(wpos, nrm, TIME) * (edge ? 0.8 : 0.62);
		float top = max(sum.r, max(sum.g, sum.b));
		is_heard = max(is_heard, 1.6 * (1.0 - v_light / max(top, 1e-4))); // (wet paint: softer, and wider)
		v_light = top;
		v_tint = sum / max(top, 1e-4);
	}
	if (fire_at.w > 0.003) { // a fire: it needs no click
		float warm = fire_on(wpos, nrm, edge ? 0.6 : 0.0);
		if (warm > 0.004 && fire_reaches(wpos, edge ? 0.09 : 0.05)) {
			warm *= fire_past_them(wpos) * (edge ? 0.8 : 1.0);
			vec3 sum = v_tint * v_light + fire_tint(wpos) * warm;
			float top = max(sum.r, max(sum.g, sum.b));
			is_heard = max(is_heard, 0.55 * (1.0 - v_light / max(top, 1e-4)));
			v_light = top;
			v_tint = sum / max(top, 1e-4);
		}
	}
	if (smoke > 0.001) {
		float keep = exp(-length(to_cam) * smoke * (0.5 + 0.9 * smoothstep(0.5, 2.2, wpos.y)));
		v_light *= mix(keep, 1.0, clamp(best / max(v_light, 1e-4), 0.0, 1.0));
	}
	if (hole.x > 0.0 && all(lessThan(abs(wpos - hole_at), vec3(hole.x, 0.03, hole.y)))) v_light = 0.0;
	v_light *= there;
	wpos = goes;
	vec4 vc = vec4(seen, 1.0);
	float cam_d = max(-vc.z, 0.05);
	// Not a grid of equal dots: every dot has its own size (a few are much bigger and
	// softer), drifts a little around its place, and breathes in brightness.
	float ph = h * 6.2832;
	float big = step(0.985, h2);
	float size_k = edge ? (0.75 + 0.6 * h2) : (0.55 + 0.7 * h2 * h2 + big * 0.9);
	v_soft = max(edge ? 0.0 : clamp(h2 * 0.5 + big * 0.5, 0.0, 1.0), min(is_heard, 1.0) * 0.9);
	size_k *= (1.0 + 0.5 * is_heard) * (1.0 + (edge ? 0.5 : 1.5) * his);
	v_soft = max(v_soft, 0.8 * his);
	v_light *= (0.78 + 0.22 * sin(TIME * (0.8 + h2) + ph * 3.0)) * (1.0 - big * 0.35);
	vec2 drift = vec2(sin(TIME * 0.7 + ph), cos(TIME * 0.55 + ph * 1.7)) * (edge ? 0.004 : 0.014);
	float size = max(edge ? 0.0046 : 0.0095, cam_d * 0.00185) * size_k;
	size = min(size, cam_d * (0.007 + big * 0.005)); // right in front of your face they don't balloon
	v_grain = edge ? 0.0 : 1.0 - smoothstep(1.1, 2.2, cam_d);
	v_seed = h;
	float tk = floor(TIME * 22.0);
	vec2 shake = (vec2(hash(wpos.xy + tk), hash(wpos.zy - tk)) - 0.5) * tremble * 0.05 + mind_sway(wpos, TIME);
#ifdef SQUARES // the grains lie on the surface itself, seen at its own slant
	{
		if (v_grain <= 0.01) v_light = 0.0;
		vec3 tu = normalize(cross(nrm, abs(nrm.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
		vec3 tv = cross(nrm, tu);
		vc = VIEW_MATRIX * vec4(wpos + (tu * VERTEX.x + tv * VERTEX.y) * mix(size, 0.052, v_grain), 1.0);
		vc.xy += shake;
	}
#else
	if (v_grain > 0.01) v_light = 0.0;
	vc.xy += drift + shake;
#endif
	vc.z += 0.01; // just in front of the surface it is on (the occluders sit behind, main.gd)
	POSITION = PROJECTION_MATRIX * vc;
	DOT_SIZE(size, -vc.z)
	if (v_light < 0.004) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0); // off screen
	}
	}
}

void fragment() {
#ifdef SQUARES
	{
		vec2 q = (DOT_UV - 0.5) * 2.0;
		float px = max(fwidth(DOT_UV.x), fwidth(DOT_UV.y)) * 2.0; // one pixel, on the surface
		float sum = 0.0;
		for (int i = 0; i < 9; i++) {
			vec2 at = vec2(hash(vec2(v_seed * 91.7, float(i) * 1.37)), hash(vec2(float(i) * 2.11, v_seed * 53.3))) * 1.7 - 0.85;
			at += 0.05 * vec2(sin(TIME * 0.7 + float(i) * 2.0), cos(TIME * 0.6 + float(i) * 3.0));
			float r = max(0.03 + 0.045 * hash(vec2(float(i), v_seed)), px * 0.9);
			sum += (1.0 - smoothstep(r * 0.4, r, length(q - at))) * (0.35 + 0.65 * hash(vec2(v_seed, float(i) + 0.5))) * min(1.0, 0.055 / r);
		}
		ALBEDO = v_tint * v_light * mix(1.0 - smoothstep(0.5, 1.0, length(q)), sum * 1.15, v_grain);
	}
#else
	float dd = length(DOT_UV - 0.5) * 2.0;
	float dotv = 1.0 - smoothstep(mix(0.55, 0.1, v_soft), 1.0, dd);
	ALBEDO = v_tint * v_light * dotv;
#endif
}
