shader_type spatial;
// Rain on a window pane, one instance per dot. Three kinds of them (INSTANCE_CUSTOM.w):
//  -1  a bead: it hits the glass (a tiny splash, a tick you can hear) and stays where it hit;
//   0  a heavy drop: it hangs, then slips straight down in short jumps, stopping in between;
//  1.. what a heavy drop leaves behind it: small beads that stay where they are and dry up.
// Nothing on the glass wriggles: water runs straight down or it stands still.
// `level` is how loud the rain is to you: when it goes quiet, the window goes black.
// INSTANCE_CUSTOM: x phase, y place, z size, w kind.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec2 pane = vec2(2.0, 1.1);
uniform float level = 0.0;

varying float v_light;
varying float v_splash;

float hash(float n) { return fract(sin(n * 91.17) * 43758.5453); }

// How far a heavy drop has come `age` seconds after it hit (m): five short slips.
float slid(float age, float seed) {
	float y = 0.0;
	for (int k = 0; k < 5; k++) {
		float from = 0.7 + float(k) * 0.62 + 0.4 * hash(seed + float(k) * 3.1);
		y += (0.03 + 0.2 * hash(seed * 1.3 + float(k) * 7.7)) * smoothstep(from, from + 0.2, age);
	}
	return y;
}

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	bool bead = cd.w < -0.5;
	bool heavy = cd.w > -0.5 && cd.w < 0.5;
	float life = bead ? 3.5 + 8.0 * hash(cd.x * 7.3) : 4.6 + 1.6 * hash(cd.x * 5.1);
	float t = TIME / life + cd.x * 13.0;
	float age = fract(t) * life;
	float seed = floor(t) * 1.7 + cd.x * 57.0;                // another place each time
	float x = (hash(seed + cd.y * 31.0) - 0.5) * (pane.x - 0.03);
	float top = bead ? (hash(seed * 1.9 + cd.y * 11.0) - 0.5) * (pane.y - 0.03)
			: pane.y * (0.48 - 0.6 * pow(hash(seed * 2.3 + 5.0), 2.0));
	float dry = 1.0 - smoothstep(life - 0.9, life, age);
	float splash = exp(-age * 11.0);
	float y = top;
	float stretch = 1.0;
	float size = 0.0019 + 0.0024 * cd.z * cd.z;
	float light = 0.3 + 0.3 * cd.z + splash * 1.5;
	if (!bead) {
		float down = slid(age, seed);
		if (heavy) {
			y = top - down;
			stretch = 1.15 + min((down - slid(age - 0.03, seed)) * 28.0, 1.1); // longer while it slips
			size = 0.0042 + 0.0018 * cd.z;
			light = 0.85 + splash * 1.5;
		} else {
			float at = (cd.w - 0.3 + 0.6 * hash(seed + cd.w * 2.9)) * 0.062;
			y = top - at;
			x += (hash(seed + cd.w * 5.3) - 0.5) * 0.003;
			size = 0.0013 + 0.0012 * hash(seed + cd.w);
			light = 0.34 * step(at + 0.012, down);
			splash = 0.0;
		}
	}
	float on_glass = step(abs(y), pane.y * 0.5 - 0.006);
	v_splash = step(0.3, splash);
	v_light = level * light * dry * on_glass;
	vec4 vc = VIEW_MATRIX * MODEL_MATRIX * vec4(x, y, 0.0, 1.0);
	size = max(size, -vc.z * (heavy ? 0.0016 : 0.00105)) * (1.0 + 2.4 * v_splash * (1.3 - splash));
	vc.xy += VERTEX.xy * size * vec2(1.0, stretch);
	vc.z += 0.03;
	POSITION = v_light < 0.004 ? vec4(2.0, 2.0, 2.0, 1.0) : PROJECTION_MATRIX * vc;
}

void fragment() {
	vec2 p = UV - 0.5;
	float d = length(p) * 2.0;
	float edge = 1.0 - smoothstep(0.8, 1.0, d);
	// water on glass: dark in the middle, light gathered along its lower rim, a spark near the top
	float drop = edge * (0.42 + 0.9 * smoothstep(0.35, 0.95, d) * smoothstep(-0.25, 0.45, p.y))
			+ 0.8 * (1.0 - smoothstep(0.05, 0.16, distance(p, vec2(-0.13, -0.2))));
	float ring = smoothstep(0.62, 0.82, d) * edge;
	ALBEDO = vec3(0.74, 0.85, 1.0) * v_light * mix(drop, ring, v_splash);
}
