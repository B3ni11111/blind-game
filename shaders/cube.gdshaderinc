#ifndef CUBE
#define CUBE
// Where in a depth cube map a direction lies (scanner.gd and fire.gd cast them: six faces side by side,
// R x R each, as many degrees from one texel to the next everywhere). `l` need not be of length 1.
ivec2 cube_texel(vec3 l, int R) {
	vec3 a = abs(l);
	int f;
	vec2 uv;
	if (a.y >= a.x && a.y >= a.z) {
		f = l.y > 0.0 ? 4 : 5;
		uv = vec2(l.x, l.y > 0.0 ? -l.z : l.z) / a.y;
	} else if (a.x > a.z) {
		f = l.x > 0.0 ? 2 : 1;
		uv = vec2(l.x > 0.0 ? -l.z : l.z, -l.y) / a.x;
	} else {
		f = l.z > 0.0 ? 3 : 0;
		uv = vec2(l.z > 0.0 ? -l.x : l.x, -l.y) / max(a.z, 1e-6);
	}
	ivec2 t = clamp(ivec2((atan(uv) / (PI / 4.0) * 0.5 + 0.5) * float(R)), ivec2(0), ivec2(R - 1));
	return ivec2(f * R + t.x, t.y);
}
#endif
