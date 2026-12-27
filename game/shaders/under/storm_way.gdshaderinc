// The same way of the nozzle as src/under/storm/way.gd.
const int KNOTS = 9;
const float WAY_LONG = 25.0;
const float WAY_LAG = 0.9;
uniform vec3 knots[9];                   // x, z, second

vec2 way_at(float t) {
	t = clamp(t, knots[0].z, WAY_LONG);
	vec2 p = knots[0].xy;
	for (int i = 0; i < KNOTS - 1; i++) {
		if (t <= knots[i].z) break;
		p = mix(knots[i].xy, knots[i + 1].xy, clamp((t - knots[i].z) / (knots[i + 1].z - knots[i].z), 0.0, 1.0));
	}
	return p;
}

vec2 way_lean(float t, float y) { return way_at(t - WAY_LAG * (1.0 - clamp(y / 24.0, 0.0, 1.0))); }

// under the boards, and lower where a beam crosses
float way_top(float x) {
	float off = abs(mod(x - 18.0, 6.0) - 3.0);
	return mix(20.9, 23.3, smoothstep(0.7, 1.5, off));
}

float number(float n) { return fract(sin(n * 91.345) * 47453.5453); }
