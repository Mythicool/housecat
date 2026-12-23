// What years of feet, chairs and claws do to varnish. No colours, only numbers: red = clouds of dirt, green = clouds of dullness, blue = scratches. The relief holds scratches and small dents.
#define TILE vec2(1.075, 1.075)
#define PX ivec2(2048, 2048)
#define GAIN 6.0
#define SAMPLES 2
Surf surface(vec2 uv) {
	float fine = lines(uv, ivec2(56, 56), 2.0, 0.022, 0.15, 0.9, 0.55, 3);
	fine = max(fine, 0.8 * lines(uv + 0.37, ivec2(90, 90), 1.6, 0.022, 0.4, 1.57, 0.5, 8));
	float claws = lines(uv, ivec2(9, 9), 1.5, 0.0048, 0.1, 0.5, 0.35, 13);
	float drag = lines(uv, ivec2(4, 4), 2.0, 0.0030, 0.7, 1.2, 0.4, 19);
	Cell c = voronoi(uv, ivec2(22, 22), 1.0, 23);
	float dent = (1.0 - smoothstep(0.02, 0.075, c.d1)) * step(rnd(c.id, 24), 0.10);
	float haze = fbm(uv, ivec2(3, 4), 5, 31);
	float dirt = fbm(uv + 0.5, ivec2(2, 3), 4, 37);
	float swirl = fbm(uv, ivec2(60, 9), 3, 41);
	Surf s;
	s.h = -0.010 * fine - 0.035 * claws - 0.030 * drag - 0.12 * dent + 0.006 * fbm(uv, ivec2(90, 60), 2, 51);
	s.col = vec3(0.5 + 0.5 * dirt, 0.5 + 0.5 * haze, max(claws, drag) * 0.8 + fine * 0.3);
	s.rough = 0.40 + 0.10 * fine + 0.25 * claws + 0.25 * drag + 0.10 * haze + 0.03 * swirl;
	s.ao = 1.0;
	s.mask = 1.0;
	return s;
}
