// Solid oak for furniture: four glued staves of 15 cm. The grain runs along u.
#define TILE vec2(1.6, 0.6)
#define PX ivec2(1024, 1024)
#define GAIN 5.0
Surf surface(vec2 uv) {
	int id = int(floor(uv.y * 4.0));
	Wood w = board(uv.x * TILE.x, (fract(uv.y * 4.0) - 0.5) * 0.15, TILE.x, id + 10, 2.8, vec2(0.7, 0.06), 0.25);
	vec3 c = mix(hex(0xC99C66), hex(0xA67641), w.ring * 0.8 + w.early * 0.15);
	c = mix(c, hex(0xDDB684), w.fleck * 0.4);
	c *= (0.94 + 0.12 * w.tone) * (1.0 + 0.10 * w.fibre);
	c = mix(c, hex(0x553216), w.pore * 0.6);
	c = mix(c, hex(0x3A2110), w.knot * 0.85);
	Surf s;
	s.col = c;
	s.h = -0.07 * w.pore - 0.015 * w.early + 0.01 * w.fibre;
	s.rough = 0.44 + 0.15 * w.pore + 0.05 * w.fibre + 0.04 * fbm(uv, ivec2(6, 3), 3, 4);
	s.ao = 1.0; s.mask = w.ring;
	return s;
}
