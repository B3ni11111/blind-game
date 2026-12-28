shader_type spatial;
// Flames (scripts/fire.gd): tongues made of glowing dots, with a soft glow between them, sparks,
// and the warm air that rolls out over the hearth. INSTANCE_CUSTOM: x seed, y what it is
// (0 a dot of flame, 1 glow, 2 a spark, 3 warm air), z where along the hearth (-1..1), w how deep in it.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/mind.gdshaderinc"
#include "res://shaders/smoke.gdshaderinc"
uniform float burn = 0.0;       // how strongly it burns (0 out .. 1 a good fire .. 2 a blaze)
uniform float flare = 0.0;      // something has just been thrown on it
uniform vec2 size = vec2(0.42, 0.5); // half as wide as the hearth, and as high as it gets
uniform float air = 1.0;        // how much warm air there is to see
varying vec4 v_col;
varying float v_seed;
varying flat float v_kind;

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	vec3 base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 out_ = normalize(MODEL_MATRIX[2].xyz);
	vec3 side = normalize(MODEL_MATRIX[0].xyz);
	float s1 = h11(cd.x * 71.0 + 3.0);
	float s2 = h11(cd.x * 131.0 + 7.0);
	float force = burn + flare;
	float t = fract(TIME * (0.75 + 0.8 * s1) + cd.x * 17.0);
	float round_ = floor(TIME * (0.75 + 0.8 * s1) + cd.x * 17.0);
	v_seed = cd.x;
	v_kind = cd.y;
	vec3 p = base;
	float r = 0.0;
	vec3 col = vec3(0.0);
	float a = 0.0;
	if (cd.y < 1.5) {
		// how high the flame stands here, just now
		float tongue = vnoise(vec2(cd.z * 2.4 + TIME * 0.5, TIME * 1.9)) * 0.75 + vnoise(vec2(cd.z * 6.0 - TIME * 0.8, TIME * 3.1 + 9.0)) * 0.45;
		float high = size.y * (0.35 + 0.95 * tongue) * (1.0 - 0.45 * cd.z * cd.z) * sqrt(max(force, 0.0)) * (0.65 + 0.35 * s2);
		float y = pow(t, 0.85) * high;
		float narrow = 1.0 - 0.72 * t;
		float sway = (vnoise(vec2(y * 5.0 - TIME * 3.2, cd.z * 2.0 + 4.0)) - 0.5) * 0.34 * t * size.y;
		p += side * (cd.z * size.x * mix(1.0, narrow, 0.55) + sway) + vec3(0.0, y, 0.0) + out_ * cd.w * 0.13 * narrow;
		col = mix(vec3(1.0, 0.78, 0.36), vec3(1.0, 0.42, 0.09), smoothstep(0.05, 0.42, t));
		col = mix(col, vec3(0.75, 0.1, 0.02), smoothstep(0.45, 0.95, t));
		a = smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.62, 1.0, t)) * min(force * 1.6, 1.0);
		if (cd.y < 0.5) {
			r = 0.0062 * (1.25 - 0.6 * t) * (0.6 + 0.9 * s1);
			a *= 0.95;
		} else {
			r = size.y * (0.2 + 0.16 * s2) * (1.1 - 0.55 * t);
			a *= 0.085;
		}
	} else if (cd.y < 2.5) { // sparks: a few, and a burst when something falls in
		float life = fract(TIME * (0.32 + 0.3 * s1) + cd.x * 9.0);
		float n = floor(TIME * (0.32 + 0.3 * s1) + cd.x * 9.0);
		float go = step(h11(n * 3.7 + cd.x * 57.0), 0.10 + 0.9 * min(flare, 1.0) + 0.12 * max(burn - 1.0, 0.0));
		vec3 v = side * (h11(n + cd.x * 11.0) - 0.5) * 0.9 + out_ * (0.15 + 0.75 * h11(n * 2.0 + cd.x * 23.0)) + vec3(0.0, 1.5 + 0.8 * s2, 0.0);
		float s = life * 1.5;
		p += side * cd.z * size.x * 0.7 + v * s + vec3(0.0, -1.05 * s * s, 0.0) + 0.03 * drift(p * 3.0 + s, TIME * 3.0);
		p.y = max(p.y, 0.012);
		col = mix(vec3(1.0, 0.7, 0.3), vec3(1.0, 0.25, 0.05), life);
		a = go * (1.0 - life) * step(0.02, burn) * (0.6 + 0.4 * sin(TIME * 40.0 + cd.x * 90.0));
		r = 0.004;
	} else { // the warm air, rolling out over the hearth and up
		float life = fract(TIME * (0.075 + 0.05 * s1) + cd.x * 5.0);
		p += side * (cd.z * size.x * (1.0 + 1.6 * life) + 0.25 * sin(TIME * 0.4 + cd.x * 40.0) * life) + out_ * (0.1 + 1.9 * life * (0.5 + s2)) + vec3(0.0, 0.05 + 0.5 * life + 0.9 * life * life * s1, 0.0);
		col = mix(vec3(1.0, 0.42, 0.12), vec3(0.8, 0.12, 0.03), life);
		a = 0.06 * air * min(force, 1.5) * smoothstep(0.0, 0.2, life) * (1.0 - smoothstep(0.45, 1.0, life));
		r = 0.24 + 0.5 * life;
	}
	v_col = vec4(col * a, a);
	vec4 vc = VIEW_MATRIX * vec4(p, 1.0);
	if (cd.y > 2.5) { // it is thin: from inside it there is nothing to see
		float near = smoothstep(0.35, 1.7, -vc.z - r * 0.5);
		v_col *= near;
		a *= near;
	}
	if (cd.y < 0.5 || cd.y > 1.5 && cd.y < 2.5) r = max(r, -vc.z * 0.0013);
	vc.xy += mind_move(p, TIME) + VERTEX.xy * r;
	vc.z += 0.02;
	POSITION = a > 0.003 ? PROJECTION_MATRIX * vc : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	if (v_kind > 2.5) {
		ALBEDO = v_col.rgb * wisp(UV, v_seed, TIME * 1.6) * 2.2;
	} else if (v_kind > 0.5 && v_kind < 1.5) {
		ALBEDO = v_col.rgb * exp(-d * d * 3.4) * (1.0 - smoothstep(0.75, 1.0, d)) * (0.55 + 0.9 * vnoise(UV * 5.0 + vec2(v_seed * 40.0, -TIME * 3.0)));
	} else {
		ALBEDO = v_col.rgb * (1.0 - smoothstep(0.45, 1.0, d));
	}
}
