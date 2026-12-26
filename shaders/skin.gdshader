shader_type spatial;
// Heat on your skin (scripts/warmth.gd). You feel which cheek is turned to it: the side of the picture
// that is nearest to the fire glows, more the nearer you are.
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/smoke.gdshaderinc"
uniform vec2 side = vec2(0.0, -1.0);   // where it comes from, in the picture (right, up). Short: from all round
uniform float heat = 0.0;
uniform float lip = 1.0;               // where the picture ends, above and below (black bars)
uniform float t = 0.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.5, 1.0);
}

void fragment() {
	vec2 p = (SCREEN_UV - 0.5) * vec2(2.0, -2.0);
	float edge = (1.0 - pow(pow(abs(p.x), 5.0) + pow(min(abs(p.y) / lip, 1.2), 5.0), 0.2)) * 1.25; // (a picture with round corners)
	float turned = dot(normalize(p + vec2(0.0001)), side);
	float wave = vnoise(vec2(p.x * 2.6, p.y * 1.4 - t * 0.9)) * 0.6 + vnoise(vec2(p.x * 6.0 + 9.0, p.y * 3.0 - t * 1.9)) * 0.4;
	float reach = mix(0.05, 0.54, heat) * (0.72 + 0.56 * wave);
	float k = exp(-max(edge, 0.0) / max(reach, 0.01) * 2.4) * smoothstep(-0.15, 0.95, turned + 1.0 - length(side)) * smoothstep(0.0, 0.25, heat);
	k *= 0.35 + 0.65 * heat;
	ALBEDO = vec3(k * 0.9, k * k * 0.42 + k * 0.03, k * k * k * 0.16) * 0.75;
}
