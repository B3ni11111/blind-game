#[compute]
#version 450
// What the eye keeps (scripts/trails.gd). The picture the camera has just drawn, folded in mirrors
// round its middle, over what is left of the pictures before it: those come towards you, turn,
// swim and go round the colours while they fade. Run twice: once to make the new picture, once
// (last = 1) to put it where the camera's was.
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform image2D picture;
layout(rgba16f, set = 0, binding = 1) uniform writeonly image2D stays;
layout(set = 0, binding = 2) uniform sampler2D stayed;
layout(push_constant, std430) uniform Push {
	vec2 size;
	float last;
	float folds;
	float fold_k;
	float fold_turn;
	float stay;
	float zoom;
	float turn;
	float hue;
	float warp;
	float time;
	float amount;
	float split;
	float vivid;
	float pad1;
} k;

vec3 seen(vec2 uv) { // the camera's picture, between its pixels
	vec2 p = clamp(uv, vec2(0.0), vec2(1.0)) * k.size - 0.5;
	ivec2 i = ivec2(floor(p));
	vec2 f = p - vec2(i);
	ivec2 top = ivec2(k.size) - 1;
	vec3 a = imageLoad(picture, clamp(i, ivec2(0), top)).rgb;
	vec3 b = imageLoad(picture, clamp(i + ivec2(1, 0), ivec2(0), top)).rgb;
	vec3 c = imageLoad(picture, clamp(i + ivec2(0, 1), ivec2(0), top)).rgb;
	vec3 d = imageLoad(picture, clamp(i + ivec2(1, 1), ivec2(0), top)).rgb;
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec3 hue_turn(vec3 c, float a) {
	const vec3 g = vec3(0.57735);
	return max(c * cos(a) + cross(g, c) * sin(a) + g * dot(g, c) * (1.0 - cos(a)), 0.0);
}

vec3 not_green(vec3 c) { // (shaders/song.gdshaderinc: the same)
	float g = max(c.g - max(c.r, c.b), 0.0);
	return c.r > c.b ? vec3(c.r + g, c.g - 0.3 * g, c.b) : vec3(c.r, c.g - 0.3 * g, c.b + g);
}

void main() {
	ivec2 at = ivec2(gl_GlobalInvocationID.xy);
	if (any(greaterThanEqual(at, ivec2(k.size)))) return;
	vec2 uv = (vec2(at) + 0.5) / k.size;
	if (k.last > 0.5) {
		vec4 was = imageLoad(picture, at);
		imageStore(picture, at, vec4(mix(was.rgb, texture(stayed, uv).rgb, k.amount), was.a));
		return;
	}
	vec2 wide = vec2(k.size.x / k.size.y, 1.0);
	vec2 q = (uv - 0.5) * wide;
	vec3 now = seen(uv);
	if (k.fold_k > 0.001 && k.folds > 1.5) {
		float part = 6.2831853 / k.folds;
		float a = atan(q.y, q.x) + k.fold_turn;
		a = abs(mod(a, part) - part * 0.5) + k.fold_turn * 0.37;
		vec2 m = abs(mod(length(q) * vec2(cos(a), sin(a)) / wide + 0.5, 2.0) - 1.0); // (over the edge it is mirrored too)
		now = mix(now, seen(1.0 - m), k.fold_k);
	}
	float peak = max(now.r, max(now.g, now.b)); // too bright is not white here: it stays a colour
	now = max(mix(vec3(dot(now, vec3(0.3, 0.5, 0.2))), now, 1.0 + k.vivid), 0.0);
	now = not_green(now);
	float after = max(now.r, max(now.g, now.b));
	now *= min(peak, 0.75 + 0.45 * (1.0 - exp(-max(peak - 0.75, 0.0) * 1.3))) / max(after, 1e-4);
	vec2 swim = vec2(sin(q.y * 6.3 + k.time * 0.8) + sin(q.y * 13.0 - k.time * 0.5) * 0.4, cos(q.x * 5.1 - k.time * 0.65) + cos(q.x * 11.0 + k.time * 0.7) * 0.4) * k.warp;
	float s = sin(k.turn);
	float c = cos(k.turn);
	vec2 h = mat2(c, s, -s, c) * q / k.zoom + swim;
	vec3 old;
	vec2 on = h / wide;
	old.r = texture(stayed, on * (1.0 - k.split) + 0.5).r;
	old.g = texture(stayed, on + 0.5).g;
	old.b = texture(stayed, on * (1.0 + k.split) + 0.5).b;
	if (any(greaterThan(abs(on), vec2(0.5)))) old = vec3(0.0);
	old = not_green(max(hue_turn(old, k.hue) * k.stay - 0.0012, 0.0));
	imageStore(stays, at, vec4(max(now, old), 1.0));
}
