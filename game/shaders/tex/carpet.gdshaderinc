// Thick wool carpet: tufts of about 7 mm, each a bundle of fibres.
#define TILE vec2(0.5, 0.5)
#define PX ivec2(1024, 1024)
#define GAIN 0.5
Surf surface(vec2 uv) {
	vec2 w = uv + 0.004 * vec2(gnoise(uv * 40.0, ivec2(40), 1), gnoise(uv * 40.0, ivec2(40), 2));
	Cell c = voronoi(w, ivec2(70, 70), 0.9, 3);
	vec3 r = rnd3(c.id, 4);
	float dome = sqrt(max(1.0 - c.d1 * c.d1 * 1.9, 0.0));
	float a = atan(c.to.y, c.to.x);
	float fib = sin(a * 7.0 + r.x * 20.0 + c.d1 * 9.0) * 0.5 + 0.5;
	float fine = fbmg(uv, ivec2(230, 230), 2, 0.8, 7);
	float lay = fbm(uv, ivec2(3, 3), 3, 11);
	float gap = smoothstep(0.0, 0.16, c.edge);
	Surf s;
	s.h = 3.6 * dome * (0.8 + 0.4 * r.y) + 0.35 * fib * dome + 0.35 * fine + 1.2 * lay;
	s.col = vec3(0.90, 0.875, 0.82) * (0.45 + 0.55 * gap * (0.6 + 0.4 * dome)) * (0.92 + 0.10 * r.z) * (1.0 + 0.08 * fine + 0.05 * fib);
	s.rough = 0.96;
	s.ao = 0.40 + 0.60 * gap; s.mask = dome;
	return s;
}
