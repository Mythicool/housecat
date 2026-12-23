// Hand made pottery with a thick glaze: soft waves, tiny iron speckles, pinholes.
#define TILE vec2(0.4, 0.4)
#define GAIN 6.0
Surf surface(vec2 uv) {
	float rings = gnoise(vec2(uv.x * 2.0, uv.y * 46.0), ivec2(2, 46), 2);
	float wave = fbm(uv, ivec2(9, 9), 3, 3);
	Cell c = voronoi(uv, ivec2(60, 60), 1.0, 5);
	vec3 r = rnd3(c.id, 6);
	float spot = (1.0 - smoothstep(0.03, 0.03 + 0.14 * r.y, c.d1)) * step(r.x, 0.16);
	float pool = fbm(uv + 0.5, ivec2(4, 4), 4, 9);
	Surf s;
	s.h = 0.035 * wave + 0.05 * rings - 0.02 * spot;
	s.col = vec3(0.905, 0.89, 0.855) * (1.0 + 0.04 * pool) * mix(vec3(1.0), vec3(0.48, 0.36, 0.27), spot * 0.8);
	s.rough = 0.10 + 0.06 * sat(pool * 2.0) + 0.08 * spot;
	s.ao = 1.0; s.mask = spot;
	return s;
}
