// Was this point the nearest thing in its direction when the scan was cast? (A shadow-map test
// against the scan's depth cube map; shared by echo_detail and figure_scan.)
#include "res://shaders/cube.gdshaderinc"
uniform sampler2D scan_data : filter_nearest, repeat_disable;
uniform vec3 origin = vec3(0.0);
uniform vec3 basis_x = vec3(1.0, 0.0, 0.0);
uniform vec3 basis_z = vec3(0.0, 0.0, 1.0);
uniform int face_res = 60;
uniform float texel_angle = 0.026;
uniform float max_dist = 4.0;  // how far the echo reaches (scanner.MAX_RANGE)

bool reached(vec3 wpos) {
	vec3 d = wpos - origin;
	float dist = length(d);
	vec3 dirw = d / max(dist, 1e-4);
	vec3 l = vec3(dot(dirw, basis_x), dirw.y, dot(dirw, basis_z));
	int R = face_res;
	ivec2 here = cube_texel(l, R);
	int f = here.x / R;
	int ti = here.x - f * R;
	int tj = here.y;
	// lenient: the nearest of this ray and its neighbours (small things fall between rays)
	float far = 0.0;
	bool any = false;
	for (int k = 0; k < 5; k++) {
		ivec2 o = k == 0 ? ivec2(0) : (k == 1 ? ivec2(1, 0) : (k == 2 ? ivec2(-1, 0) : (k == 3 ? ivec2(0, 1) : ivec2(0, -1))));
		ivec2 tc = ivec2(clamp(ti + o.x, 0, R - 1), clamp(tj + o.y, 0, R - 1));
		vec4 s = texelFetch(scan_data, ivec2(f * R + tc.x, tc.y), 0);
		if (s.a < 0.5) continue;
		any = true;
		far = max(far, s.r <= 0.0 ? 1.0e3 : s.r);
	}
	return any && dist <= far + 0.08 + dist * texel_angle;
}
