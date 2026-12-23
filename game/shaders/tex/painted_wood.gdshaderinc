// White gloss paint on wood: fine brush marks along u, dust under the paint, soft waves.
#define TILE vec2(1.2, 0.4)
#define PX ivec2(1024, 1024)
#define GAIN 6.0
Surf surface(vec2 uv) {
	float bend = 0.004 * gnoise(uv * vec2(5.0, 3.0), ivec2(5, 3), 2);
	float brush = fbmg(vec2(uv.x, uv.y + bend), ivec2(4, 260), 3, 0.65, 5);
	float wide = fbm(vec2(uv.x, uv.y + bend), ivec2(3, 40), 2, 9);
	Cell c = voronoi(uv, ivec2(48, 16), 1.0, 7);
	float grit = (1.0 - smoothstep(0.0, 0.03, c.d1)) * step(rnd(c.id, 8), 0.25);
	Surf s;
	s.h = 0.016 * brush + 0.02 * wide + 0.03 * grit;
	s.col = vec3(0.93, 0.92, 0.90) * (1.0 + 0.008 * brush);
	s.rough = 0.36 + 0.05 * brush + 0.06 * fbm(uv, ivec2(5, 2), 3, 14);
	s.ao = 1.0; s.mask = 0.5 + 0.5 * brush;
	return s;
}
