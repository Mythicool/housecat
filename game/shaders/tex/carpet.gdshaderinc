// Thick wool carpet: tufts of about 5 mm, each a loose bundle of fibres that leans a little and covers its neighbours.
#define TILE vec2(0.5, 0.5)
#define PX ivec2(1024, 1024)
#define GAIN 0.6
Surf surface(vec2 uv) {
	vec2 w = uv + 0.0045 * vec2(gnoise(uv * 46.0, ivec2(46), 1), gnoise(uv * 46.0, ivec2(46), 2)) + 0.0016 * vec2(gnoise(uv * 150.0, ivec2(150), 5), gnoise(uv * 150.0, ivec2(150), 6));
	Cell c = voronoi(w, ivec2(96, 96), 1.0, 3);
	vec3 r = rnd3(c.id, 4);
	float dome = sqrt(max(1.0 - c.d1 * c.d1 * 1.5, 0.0));
	float a = atan(c.to.y, c.to.x);
	float fib = sin(a * 6.0 + r.x * 20.0 + c.d1 * 8.0) * 0.5 + 0.5;
	float fine = fbmg(uv, ivec2(240, 240), 2, 0.8, 7);
	float hair = lines(uv, ivec2(60, 60), 2.0, 0.06, 0.6, 3.1, 0.8, 13);
	float lay = fbm(uv, ivec2(3, 3), 3, 11);
	float gap = smoothstep(0.0, 0.30, c.edge);
	Surf s;
	s.h = 2.4 * dome * (0.75 + 0.5 * r.y) + 0.30 * fib * dome + 0.45 * fine + 0.5 * hair + 1.2 * lay;
	s.col = vec3(0.92, 0.895, 0.84) * (0.72 + 0.28 * gap * (0.5 + 0.5 * dome)) * (0.92 + 0.10 * r.z) * (1.0 + 0.10 * fine + 0.04 * fib + 0.05 * lay) + 0.05 * hair;
	s.rough = 0.96;
	s.ao = 0.62 + 0.38 * gap; s.mask = dome;
	return s;
}
