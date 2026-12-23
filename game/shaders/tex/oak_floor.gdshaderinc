// Eight different oak boards, each 15 cm wide, side by side. The floor shader (shaders/house/planks.gdshader) cuts its planks out of them at random places.
#define TILE vec2(1.6, 1.2)
#define PX ivec2(1024, 4096)
#define GAIN 6.0
#define SHADE 0.6
Surf surface(vec2 uv) {
	float across = uv.y * 8.0;
	int id = int(floor(across));
	float x = uv.x * TILE.x, y = (fract(across) - 0.5) * 0.15;
	Wood w = board(x, y, TILE.x, id + 40, mix(2.2, 3.6, rnd1(id, 5)), vec2(0.8, 0.07), 0.5);
	float cloud = fbm(vec2(uv.x, uv.y), ivec2(5, 24), 3, 9);
	vec3 c = mix(hex(0xD0A066), hex(0xAD7A42), w.ring * 0.75 + w.early * 0.18);
	c = mix(c, hex(0xE0B883), w.fleck * 0.45);
	c *= 1.0 + 0.10 * w.fibre + 0.05 * cloud;
	c = mix(c, hex(0x5A3517), w.pore * 0.62);
	vec3 knot = mix(hex(0x8A5A2E), hex(0x5B371A), smoothstep(-0.4, 0.6, w.fibre));
	c = mix(c, c * 0.82, w.halo);
	c = mix(c, knot, w.knot * 0.85);
	Surf s;
	s.col = c;
	s.h = -0.055 * w.pore - 0.012 * w.early + 0.006 * w.fibre - 0.02 * w.knot;
	s.rough = 0.30 + 0.16 * w.pore + 0.03 * w.fibre + 0.05 * w.knot;
	s.ao = 1.0;
	s.mask = w.ring;
	return s;
}
