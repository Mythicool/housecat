// Towel cloth: small loops in rows.
#define TILE vec2(0.25, 0.25)
#define GAIN 0.8
Surf surface(vec2 uv) {
	vec2 w = uv + 0.002 * vec2(gnoise(uv * 30.0, ivec2(30), 1), gnoise(uv * 30.0, ivec2(30), 2));
	Cell c = voronoi(w, ivec2(110, 130), 0.75, 3);
	vec3 r = rnd3(c.id, 4);
	float loop_h = 1.0 - smoothstep(0.10, 0.60, abs(c.d1 - 0.22 - 0.05 * r.x));
	float fine = fbmg(uv, ivec2(200, 200), 2, 0.8, 7);
	Surf s;
	s.h = 1.1 * loop_h * (0.7 + 0.6 * r.y) + 0.15 * fine + 0.5 * fbm(uv, ivec2(3, 3), 3, 9);
	s.col = vec3(0.92, 0.915, 0.90) * (0.60 + 0.40 * loop_h) * (0.95 + 0.07 * r.z) * (1.0 + 0.05 * fine);
	s.rough = 0.96;
	s.ao = 0.55 + 0.45 * loop_h; s.mask = loop_h;
	return s;
}
