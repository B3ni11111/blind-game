shader_type spatial;
// What flies up from a fire, past your face (scripts/warmth.gd). Flat on the picture.
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/smoke.gdshaderinc"
uniform float t = 0.0;
uniform float much = 0.0;
varying float v_k;

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float life = 2.4 + 3.2 * c.y;
	float age = t / life + c.z;
	float n = floor(age);
	float a = age - n;
	vec3 r = h13(c.x * 31.0 + n * 0.73);
	vec2 at = vec2((r.x * 2.0 - 1.0) * 0.95, -0.56 + a * (0.5 + 0.9 * r.y));
	at.x += 0.05 * sin(a * 7.0 + r.z * 40.0) * (0.3 + a) + 0.03 * sin(t * 1.7 + r.z * 20.0);
	float size = 0.0014 + 0.0026 * r.z * r.z;
	v_k = step(c.w, much) * smoothstep(0.0, 0.08, a) * pow(1.0 - a, 1.4) * (0.55 + 0.45 * sin(t * (9.0 + 9.0 * r.x) + r.y * 60.0));
	at = (at + VERTEX.xy * size) * 2.0;
	at.x *= abs(PROJECTION_MATRIX[0][0] / PROJECTION_MATRIX[1][1]);
	at.y *= sign(PROJECTION_MATRIX[1][1]);
	POSITION = v_k > 0.001 ? vec4(at, 0.5, 1.0) : vec4(0.0, 0.0, 0.0, -1.0);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(1.0, 0.42, 0.1) * exp(-d * d * 4.0) * (1.0 - smoothstep(0.8, 1.0, d)) * v_k * 2.4;
}
