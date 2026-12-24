shader_type spatial;
// Rain on a window pane. Every instance is one drop: it hits the glass (a small bright burst
// you hear as a tick), hangs there a moment, then runs down in a crooked line, leaving a
// broken trail. All of it lives in the shader; `level` is how loud the rain is to you, so
// when the rain goes quiet the window goes black.
// INSTANCE_CUSTOM: x phase, y place across (0..1), z size, w which dot of the trail (0 = the drop).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec2 pane = vec2(2.0, 1.1);
uniform float level = 0.0;

varying float v_light;
varying float v_ring;

float hash(float n) { return fract(sin(n * 91.17) * 43758.5453); }

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	float life = 2.6 + 3.0 * hash(cd.x * 7.3);
	float t = TIME / life + cd.x * 13.0;
	float n = floor(t);
	float ph = fract(t);
	float s0 = hash(n + cd.x * 57.0);
	float x = hash(n * 1.7 + cd.y * 31.0) - 0.5;
	float y0 = 0.5 - 0.75 * s0 * s0;                       // more drops hit near the top
	float run = max(ph - 0.22, 0.0) / 0.78;                 // hangs, then runs
	float back = cd.w * 0.045;                              // this trail dot is that far behind
	float fall = run * run * 1.25;
	float at = max(fall - back, 0.0);
	float y = y0 - at;
	x += 0.018 * sin(at * 17.0 + s0 * 40.0) + 0.01 * sin(at * 41.0 + cd.x * 9.0);
	float alive = step(-0.5, y) * step(abs(x), 0.49);
	float is_drop = 1.0 - step(0.5, cd.w);
	float hit = is_drop * exp(-ph * life * 9.0);            // the burst as it lands
	float trail = (1.0 - is_drop) * step(back, fall) * exp(-cd.w * 0.22) * 0.5;
	v_ring = step(0.25, hit);
	v_light = level * alive * (is_drop * 0.75 + trail + hit * 1.6) * (0.5 + 0.5 * cd.z) * (1.0 - smoothstep(0.9, 1.0, ph));
	vec3 lp = vec3(x * pane.x, y * pane.y, 0.0);
	vec4 vc = VIEW_MATRIX * MODEL_MATRIX * vec4(lp, 1.0);
	float size = (0.006 + 0.007 * cd.z) * (is_drop > 0.5 ? 1.0 + hit * 3.0 : 0.6);
	size = max(size, -vc.z * 0.0018);
	vc.xy += VERTEX.xy * size * vec2(1.0, is_drop > 0.5 ? 1.0 + run * 0.9 : 1.3);
	vc.z += 0.03;
	POSITION = PROJECTION_MATRIX * vc;
	if (v_light < 0.004) POSITION = vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float solid = 1.0 - smoothstep(0.5, 1.0, d);
	float ring = smoothstep(0.55, 0.8, d) * (1.0 - smoothstep(0.85, 1.0, d));
	ALBEDO = vec3(0.72, 0.84, 1.0) * v_light * mix(solid, ring, v_ring);
}
