// What forty years have done to the jumper (pattern 6), counted in stitches from its middle: two moth holes, and a stitch that has run down as a ladder. Used by the wool and by the fluff on it.
const vec3 HOLES[3] = { vec3(-9.0, 17.0, 2.5), vec3(-5.6, 21.0, 1.2), vec3(13.0, 30.0, 1.5) };
const vec3 LADDER = vec3(6.0, 4.0, 29.0);          // column, first and last row

// Below 0 inside of a hole, small numbers are its frayed edge.
float wool_hole(vec2 g, float ragged) {
	float d = 99.0;
	for (int i = 0; i < 3; i++) {
		vec2 q = (g - HOLES[i].xy) * vec2(1.0, 0.8);
		float a = atan(q.y, q.x);
		d = min(d, length(q) - HOLES[i].z * (0.82 + 0.16 * sin(a * 3.0 + HOLES[i].x) + 0.10 * sin(a * 7.0)) + (ragged - 0.5) * 0.9);
	}
	return d;
}

bool wool_ladder(vec2 g) { return abs(g.x - LADDER.x - 0.5) < 0.5 && g.y > LADDER.y && g.y < LADDER.z; }
