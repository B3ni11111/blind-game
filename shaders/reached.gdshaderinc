// Was this point the nearest thing in its direction when the scan was cast? (A shadow-map test
// against the scan's depth cube map; shared by echo_detail and figure_scan.)
uniform sampler2D scan_data : filter_nearest, repeat_disable;
uniform vec3 origin = vec3(0.0);
uniform vec3 basis_x = vec3(1.0, 0.0, 0.0);
uniform vec3 basis_z = vec3(0.0, 0.0, 1.0);
uniform int face_res = 60;
uniform float texel_angle = 0.026;
uniform float max_dist = 4.0;  // how far the echo reaches (scanner.MAX_RANGE)

const vec3 F_RIGHT[6] = vec3[](vec3(1, 0, 0), vec3(0, 0, 1), vec3(0, 0, -1), vec3(-1, 0, 0), vec3(1, 0, 0), vec3(1, 0, 0));
const vec3 F_UP[6] = vec3[](vec3(0, 1, 0), vec3(0, 1, 0), vec3(0, 1, 0), vec3(0, 1, 0), vec3(0, 0, 1), vec3(0, 0, -1));
const vec3 F_FWD[6] = vec3[](vec3(0, 0, -1), vec3(-1, 0, 0), vec3(1, 0, 0), vec3(0, 0, 1), vec3(0, 1, 0), vec3(0, -1, 0));

bool reached(vec3 wpos) {
	vec3 d = wpos - origin;
	float dist = length(d);
	vec3 dirw = d / max(dist, 1e-4);
	vec3 l = vec3(dot(dirw, basis_x), dirw.y, dot(dirw, basis_z));
	int f = 0;
	float m = -2.0;
	for (int i = 0; i < 6; i++) {
		float q = dot(l, F_FWD[i]);
		if (q > m) { m = q; f = i; }
	}
	float u = dot(l, F_RIGHT[f]) / m;
	float v = -dot(l, F_UP[f]) / m;
	int R = face_res;
	int ti = clamp(int((atan(u) / (PI / 4.0) * 0.5 + 0.5) * float(R)), 0, R - 1);
	int tj = clamp(int((atan(v) / (PI / 4.0) * 0.5 + 0.5) * float(R)), 0, R - 1);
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
