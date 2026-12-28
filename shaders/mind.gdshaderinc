// What your state of mind does to what you "see": every dot of it. (scripts/fear.gd sets these.)
global uniform float mind_fear;  // 0..1: afraid. Each dot shakes by itself, fast and small
global uniform float mind_drift; // 0..1: somewhere else in your head. They sway together, slowly, like weed in water

// Both are moves in view space: add them to the dot's view-space xy. `p`: where the dot is, in the world.
vec2 mind_sway(vec3 p, float t) { // (only the slow one: for those that shake by their own `tremble`)
	if (mind_drift <= 0.001) {
		return vec2(0.0);
	}
	// (long waves: a face sways as one, the two ends of a room go their own ways)
	vec2 a = vec2(sin(t * 0.85 + p.y * 1.1 + p.x * 0.7 + p.z * 0.4), sin(t * 0.62 + p.x * 0.9 - p.z * 1.0 + p.y * 0.3));
	vec2 b = vec2(sin(t * 1.7 + p.z * 2.6 + p.y * 1.8), cos(t * 1.45 + p.x * 2.3 - p.y * 1.9)); // (and a smaller one on top)
	return (a * 0.032 + b * 0.007) * mind_drift;
}

vec2 mind_move(vec3 p, float t) { // (both)
	vec2 o = mind_sway(p, t);
	if (mind_fear > 0.001) {
		float k = floor(t * 22.0);
		vec2 h = fract(sin(vec2(dot(p.xy, vec2(12.9898, 78.233)) + k, dot(p.zy, vec2(39.346, 11.135)) - k)) * 43758.5453);
		o += (h - 0.5) * mind_fear * 0.045;
	}
	return o;
}
