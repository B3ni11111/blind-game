shader_type spatial;
// The detail dots: things you can interact with (a hammer, a mug, a door), and (dimmed, via
// `strength`) the dots that fill the shadows. Each lights when the echo's wave reaches it
// (one ring going out from you) and stays lit. (People: figure_scan.)
// With `depth_test`, a dot shows only if the wave reached it from where you stood: it must
// be the nearest thing in its direction in the scan's depth cube map (as echo_fixed does).
// INSTANCE_CUSTOM: x reveal time, y echo material, z random, w distance from the listener.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/dot.gdshaderinc"

uniform float now = 0.0;
uniform float fade = 0.0;      // 1 = fresh, 0 = gone (the scanner fades it while you walk)
uniform float dot_size = 0.0019;
uniform float strength = 1.0;  // < 1: dim, e.g. the faint dots that fill the shadows behind things
uniform float size_mul = 1.0;
uniform bool depth_test = false;
uniform float tremble = 0.0;   // fear: the dots shake (0..1)
#include "res://shaders/mind.gdshaderinc"
#include "res://shaders/reached.gdshaderinc"

varying float v_light;
varying vec3 v_tint;

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	vec3 wpos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float age = now - cd.x;
	float dist = cd.w;
	float ring = 1.0 + 0.7 * exp(-max(age, 0.0) * 18.0); // a little brighter as the wave passes
	float base = (0.35 + 0.65 * exp(-dist / (max_dist * 0.45))) * smoothstep(max_dist + 0.1, max_dist * 0.75, dist) * strength;
	v_tint = vec3(0.92, 0.95, 1.0);
	v_light = (age < 0.0) ? 0.0 : base * ring * fade;
	if (v_light > 0.004 && depth_test && !reached(wpos)) {
		v_light = 0.0;
	}
	vec4 vc = VIEW_MATRIX * vec4(wpos, 1.0);
	float cam_d = max(-vc.z, 0.05);
	float size = max(dot_size, cam_d * 0.0016) * size_mul; // fine and crisp, like the dots of a body
	float tk = floor(TIME * 22.0);
	vec2 shake = (fract(sin(vec2(dot(wpos.xy, vec2(12.9898, 78.233)) + tk, dot(wpos.zy, vec2(39.346, 11.135)) - tk)) * 43758.5453) - 0.5) * tremble * 0.035 + mind_sway(wpos, TIME);
	vc.xy += shake + CORNER(size);
	vc.z += 0.01; // just in front of the surface it is on (the occluders sit behind, main.gd)
	POSITION = PROJECTION_MATRIX * vc;
	DOT_SIZE(size, -vc.z)
	if (v_light < 0.004) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	}
}

void fragment() {
	float d = length(DOT_UV - 0.5) * 2.0;
	float dotv = 1.0 - smoothstep(0.65, 1.0, d);
	ALBEDO = v_tint * v_light * dotv;
}
