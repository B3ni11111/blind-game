shader_type spatial;
// Food you can smell: its shape in fine grains of its own colour, and threads of warm haze that
// rise off it and come apart (the same smoke as a bad breath: smoke.gdshaderinc). It hides
// behind whatever is in front of it, like anything else in the room.
// Instance: column 0 = outward normal, column 3 = place. INSTANCE_CUSTOM: x random, y how far
// along its thread, z which thread, w what it is (0 a grain on the food, 1 dust, 2 haze).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/smoke.gdshaderinc"
#include "res://shaders/mind.gdshaderinc"
uniform float now = 0.0;
uniform float level = 0.0;       // how well you smell it from here (0..1)
uniform vec3 tint = vec3(1.0, 0.6, 0.2);
varying vec3 v_col;
varying float v_smoke;
varying flat float v_seed;

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	vec3 p = MODEL_MATRIX[3].xyz;
	vec3 n = MODEL_MATRIX[0].xyz;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	float size;
	v_smoke = 0.0;
	v_seed = cd.x;
	if (cd.w < 0.5) {
		vec3 to_cam = normalize(cam - p);
		float lit = 0.1 + 0.9 * pow(max(dot(n, normalize(vec3(0.25, 1.0, 0.2) + to_cam * 0.6)), 0.0), 1.4);
		v_col = tint * level * lit * (0.45 + 0.55 * h11(cd.x * 9.1)) * 0.62 * step(-0.05, dot(n, to_cam));
		size = max(0.0019, distance(cam, p) * 0.00115);
	} else {
		float ph = fract(now * 0.13 * (0.7 + 0.6 * h11(cd.z * 3.7)) + cd.y);
		float s = cd.z * 60.0;
		p.y += 0.36 * ph;
		p.xz += (vec2(sin(now * 0.8 + s + ph * 8.0) + 0.5 * sin(now * 1.3 + s * 1.7 + ph * 17.0),
			cos(now * 0.7 + s * 1.3 + ph * 7.0) + 0.5 * sin(now + s + ph * 14.0))) * (0.012 + 0.06 * ph) * ph;
		p += (h13(cd.x * 77.0) - 0.5) * (0.006 + 0.05 * ph * ph);
		float k = level * smoothstep(0.0, 0.1, ph) * pow(1.0 - ph, 1.5);
		v_smoke = step(1.5, cd.w);
		v_col = tint * k * mix(0.4 * (0.3 + 0.7 * h11(cd.x * 5.3)), 0.034, v_smoke);
		size = v_smoke > 0.5 ? 0.02 + 0.055 * ph : max(0.0012, distance(cam, p) * 0.0009);
	}
	vec4 vc = VIEW_MATRIX * vec4(p, 1.0);
	v_col *= smoothstep(0.1, 0.3 + 0.7 * v_smoke, -vc.z);
	vc.xy += mind_move(p, TIME) + VERTEX.xy * size;
	vc.z += 0.004;
	POSITION = max(v_col.r, max(v_col.g, v_col.b)) > 0.002 ? PROJECTION_MATRIX * vc : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = v_col * (v_smoke > 0.5 ? wisp(UV, v_seed, now) : 1.0 - smoothstep(0.45, 1.0, d));
}
