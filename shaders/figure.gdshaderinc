// People (scripts/figure.gd). A body is some 30,000 dots spread over a sculpted surface
// (models/*.body). Every dot is moved here, on the graphics card, by up to three bones.
// The instance transform carries no transform but the dot itself:
//   column 0: normal, column 1: bone numbers, column 2: weight 1, weight 2, spacing / 12 mm,
//   column 3: position.  INSTANCE_CUSTOM: its number (0..1: what is left of them when those above
//   some number are left out lies evenly; hair: random), kind, how open it is (1 = not in a fold), dirt.
// Kinds: 0 skin, 1 cloth, 2 hair, 3 eye, 4 the wooden leg, 5 trim, 6 shoe, 7 teeth.
uniform vec4 bones[102];       // 34 bones at most, three rows each: from the sculpture to the world
uniform float tremble = 0.0;   // fear: the dots shake (0..1)
#include "res://shaders/mind.gdshaderinc"
uniform float jaw = 0.0;       // how far the mouth is open (radians): teeth show only then
uniform float veil = 0.0;      // smoke between you and them (story/smoke.gd): the further, the less of them

float through(float d) {
	return exp(-veil * max(d - 0.8, 0.0));
}

void skin(inout vec3 p, inout vec3 n, vec3 idx, vec3 w) {
	vec3 rp = vec3(0.0);
	vec3 rn = vec3(0.0);
	for (int k = 0; k < 3; k++) {
		if (w[k] <= 0.001) continue;
		int b = int(idx[k] + 0.5) * 3;
		rp += w[k] * vec3(dot(bones[b], vec4(p, 1.0)), dot(bones[b + 1], vec4(p, 1.0)), dot(bones[b + 2], vec4(p, 1.0)));
		rn += w[k] * vec3(dot(bones[b].xyz, n), dot(bones[b + 1].xyz, n), dot(bones[b + 2].xyz, n));
	}
	p = rp;
	n = normalize(rn + vec3(1e-6));
}

void dot_of(mat4 m, out vec3 p, out vec3 n, out float spacing) {
	p = m[3].xyz;
	n = m[0].xyz;
	skin(p, n, m[1].xyz, vec3(m[2].xy, 1.0 - m[2].x - m[2].y));
	spacing = m[2].z * 0.012;
}

// Teeth are there only when the mouth is open.
float shown(float kind) {
	return kind > 6.5 ? smoothstep(0.05, 0.17, jaw) : 1.0;
}

vec2 shake_of(float r) {
	float tk = floor(TIME * 22.0);
	return (fract(sin(vec2(r * 78.233 + tk, r * 39.346 - tk)) * 43758.5453) - 0.5) * tremble * 0.035;
}
