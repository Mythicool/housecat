// Cow leather: soft pebbles with fine creases between them, larger folds, worn shiny places.
#define TILE vec2(0.36, 0.36)
#define GAIN 1.5
Surf surface(vec2 uv) {
	vec2 w = uv + 0.006 * vec2(gnoise(uv * 12.0, ivec2(12), 1), gnoise(uv * 12.0, ivec2(12), 2));
	Cell a = voronoi(w, ivec2(150, 170), 1.0, 3);
	Cell b = voronoi(w, ivec2(46, 40), 1.0, 4);
	float fold = pow(ridge(w, ivec2(4, 3), 3, 7), 9.0);
	float soft = fbm(uv, ivec2(5, 5), 4, 9);
	float peb = smoothstep(0.0, 0.30, a.edge);
	float big = smoothstep(0.0, 0.16, b.edge);
	float worn = smoothstep(0.05, 0.5, soft);
	Surf s;
	s.h = 0.085 * peb * (0.6 + 0.5 * rnd(a.id, 5)) + 0.06 * big - 0.30 * fold + 0.35 * soft;
	s.col = vec3(0.86) * (0.80 + 0.20 * peb) * (0.90 + 0.10 * big) * (1.0 - 0.25 * fold) * (1.0 + 0.08 * soft + 0.10 * worn);
	s.rough = 0.52 - 0.14 * worn + 0.15 * (1.0 - peb);
	s.ao = 0.75 + 0.25 * peb; s.mask = worn;
	return s;
}
