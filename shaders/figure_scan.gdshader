shader_type spatial;
// A person as the echo caught them, sharp, lit by the click itself. The click leaves your
// mouth, so the light comes from in front and a little below, and every fold, eye socket and
// jowl throws its shadow upward. What the echo reached is decided once, in the pose it found
// them in (`caught`); the light then stays on their body, wherever it is now (`bones`), so
// there is never a second, frozen copy of anyone. When they move off, it slides off them
// (figure.gd).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/dot.gdshaderinc"
#include "res://shaders/figure.gdshaderinc"
#include "res://shaders/reached.gdshaderinc"
uniform vec4 caught[102];      // the bones at the moment of the click
uniform float now = 0.0;
uniform float t0 = 0.0;        // when the wave left you
uniform float wave_speed = 12.0;
uniform float fade = 0.0;
uniform bool depth_test = true;
uniform float gain = 1.0;
uniform float smell = 0.0;     // near enough to smell them: the dirt shows its colour
varying vec3 v_col;

void as_caught(inout vec3 p, inout vec3 n, vec3 idx, vec3 w) {
	vec3 rp = vec3(0.0);
	vec3 rn = vec3(0.0);
	for (int k = 0; k < 3; k++) {
		if (w[k] <= 0.001) continue;
		int b = int(idx[k] + 0.5) * 3;
		rp += w[k] * vec3(dot(caught[b], vec4(p, 1.0)), dot(caught[b + 1], vec4(p, 1.0)), dot(caught[b + 2], vec4(p, 1.0)));
		rn += w[k] * vec3(dot(caught[b].xyz, n), dot(caught[b + 1].xyz, n), dot(caught[b + 2].xyz, n));
	}
	p = rp;
	n = normalize(rn + vec3(1e-6));
}

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	vec3 at;                    // where the dot is now
	vec3 out_now;
	float sp;
	dot_of(MODEL_MATRIX, at, out_now, sp);
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	float cam_d = distance(cam, at);
	float nv = dot(out_now, (cam - at) / max(cam_d, 1e-3));
	// from further off the dots would melt together: fewer of them, further apart
	float want = cam_d * (cd.y < 0.5 || cd.y > 2.5 && cd.y < 3.5 ? 0.0024 : 0.0031); // (a face has more to tell than a coat)
	bool on = fade > 0.001 && nv >= -0.08 && cd.x < (sp * sp) / (want * want);
	v_col = vec3(0.0);
	if (on) { // (only now: where the echo found it, and whether it did)
		vec3 p = MODEL_MATRIX[3].xyz;
		vec3 n = MODEL_MATRIX[0].xyz;
		as_caught(p, n, MODEL_MATRIX[1].xyz, vec3(MODEL_MATRIX[2].xy, 1.0 - MODEL_MATRIX[2].x - MODEL_MATRIX[2].y));
		float dist = distance(origin, p);
		float age = now - (t0 + dist / wave_speed);
		on = age > 0.0 && dist < max_dist + 0.3 && (!depth_test || reached(p));
		if (on) {
			vec3 aside = normalize(vec3(origin.z - p.z, 0.0, p.x - origin.x) + vec3(1e-4));
			vec3 l = normalize(origin + vec3(0.0, -0.4, 0.0) + aside * 0.45 - p);
			float shade = 0.03 + 0.97 * pow(max(dot(n, l), 0.0), 1.5);
			shade = shade * mix(0.03, 1.6, cd.z) * shown(cd.y) + 0.28 * pow(1.0 - max(nv, 0.0), 4.0); // and a thin rim
			float near = (0.42 + 0.58 * exp(-dist / (max_dist * 0.45))) * smoothstep(max_dist + 0.3, max_dist * 0.8, dist);
			vec3 tint = vec3(0.92, 0.95, 1.0);
			if (cd.y > 3.5 && cd.y < 4.5) tint = vec3(1.0, 0.07, 0.04);
			else if (cd.y > 1.5 && cd.y < 2.5) shade *= 0.75;
			tint = mix(tint, vec3(0.62, 0.72, 0.16), clamp(cd.w * smell * 1.3, 0.0, 0.85));
			v_col = tint * shade * near * gain * 1.25 * fade * (1.0 + 0.8 * exp(-age * 14.0)) * through(cam_d);
		}
	}
	vec4 vc = VIEW_MATRIX * vec4(at, 1.0);
	float size = max(0.0021 * (0.45 + 0.55 * sp / 0.012), -vc.z * 0.00125);
	vc.xy += shake_of(cd.x) + mind_sway(at, TIME) + CORNER(size);
	vc.z += 0.004;
	DOT_SIZE(size, -vc.z)
	POSITION = (on && max(v_col.r, v_col.g) > 0.004) ? PROJECTION_MATRIX * vc : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	ALBEDO = v_col * (1.0 - smoothstep(0.6, 1.0, length(DOT_UV - 0.5) * 2.0));
}
