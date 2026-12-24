shader_type spatial;
// Heard, therefore faintly seen. The shape of whatever makes the sound, in fine grains that
// tremble round its surface with the sound itself: you can tell what it is and where it is,
// and never quite where it ends. Visible through walls. Louder: brighter, more of it, and it
// shivers more.
// INSTANCE_CUSTOM: x spawn time (-1 = always), y own strength, z random, w how far it trembles (m).
// Flashes (footsteps, doors) carry their tint in the instance colour.
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform float now = 0.0;
uniform float level = 0.0;        // continuous sources: how strong it is right now (0..1)
uniform bool transient = false;   // flashes: each grain fades on its own, tint per instance
uniform float flash_life = 0.7;
uniform float seed = 0.0;
uniform vec3 tint = vec3(0.85, 0.9, 1.0);
uniform float brightness = 0.62;

varying float v_light;
varying vec3 v_tint;

vec3 rnd(float a) { // -1..1, the same for the same grain
	return fract(sin(vec3(a * 127.1 + 1.7, a * 311.7 + 5.1, a * 74.7 + 9.2)) * 43758.5453) * 2.0 - 1.0;
}

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	vec3 wpos = MODEL_MATRIX[3].xyz;
	float r = cd.z;
	float lv;
	v_tint = tint;
	if (transient) {
		float age = now - cd.x;
		lv = cd.y * exp(-age * 5.0) * step(0.0, age) * step(age, flash_life * 3.0);
		v_tint = COLOR.rgb;
	} else {
		lv = level * cd.y;
	}
	// Louder: more of the shape fills in. Quiet: only scattered grains.
	float shows = step(fract(r * 7.31), 0.22 + lv * 1.1);
	// each grain has its own way off the surface, most of them short, and it shivers with the sound
	vec3 off = rnd(r + seed);
	off *= dot(off, off) * 0.6;
	vec3 shiver = rnd(r + floor(now * 24.0 + r * 9.0) * 0.137);
	vec3 drift = sin(vec3(now * 1.1, now * 0.9, now * 1.3) + r * vec3(31.0, 47.0, 59.0));
	wpos += (off + drift * 0.3 + shiver * (0.12 + 0.55 * lv)) * cd.w;
	vec4 vc = VIEW_MATRIX * vec4(wpos, 1.0);
	float cam_d = max(-vc.z, 0.05);
	float size = max(0.0042, cam_d * 0.0021) * (0.7 + 0.6 * fract(r * 3.7));
	// close up the grains lie far apart: each a little brighter; far off they melt together: dimmer
	v_light = lv * shows * brightness * (0.45 + 0.75 * fract(r * 13.9)) * mix(1.0, 0.55, smoothstep(1.0, 6.0, cam_d));
	vc.xy += VERTEX.xy * size;
	POSITION = v_light < 0.004 ? vec4(2.0, 2.0, 2.0, 1.0) : PROJECTION_MATRIX * vc;
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = v_tint * v_light * exp(-d * d * 2.6) * (1.0 - smoothstep(0.75, 1.0, d));
}
