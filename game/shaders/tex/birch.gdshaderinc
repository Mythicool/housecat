// Pale birch, matt lacquer. The grain runs along u.
#define TILE vec2(1.6, 0.6)
#define PX ivec2(1024, 1024)
#define GAIN 6.0
Surf surface(vec2 uv) {
	int id = int(floor(uv.y * 4.0));
	Wood w = board(uv.x * TILE.x, (fract(uv.y * 4.0) - 0.5) * 0.15, TILE.x, id + 130, 5.0, vec2(0.05, 0.03), 0.3);
	float curl = fbm(vec2(uv.x + 0.02 * gnoise(uv * vec2(4.0, 20.0), ivec2(4, 20), 8), uv.y), ivec2(26, 4), 2, 12);
	vec3 c = mix(hex(0xE6CDA6), hex(0xCFAE80), w.ring * 0.7 + 0.12 * curl);
	c *= (0.97 + 0.06 * w.tone) * (1.0 + 0.05 * w.fibre);
	c = mix(c, hex(0x9A7447), w.pore * 0.5);
	c = mix(c, hex(0x6B4526), w.knot * 0.8);
	Surf s;
	s.col = c;
	s.h = -0.03 * w.pore + 0.008 * w.fibre;
	s.rough = 0.48 + 0.05 * w.fibre + 0.04 * fbm(uv, ivec2(6, 3), 3, 4);
	s.ao = 1.0; s.mask = w.ring;
	return s;
}
