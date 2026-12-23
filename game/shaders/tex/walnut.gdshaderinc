// Dark walnut, oiled. The grain runs along u.
#define TILE vec2(1.6, 0.6)
#define PX ivec2(1024, 1024)
#define GAIN 5.0
Surf surface(vec2 uv) {
	int id = int(floor(uv.y * 4.0));
	Wood w = board(uv.x * TILE.x, (fract(uv.y * 4.0) - 0.5) * 0.15, TILE.x, id + 70, 4.2, vec2(0.38, 0.16), 0.2);
	float streak = fbm(vec2(uv.x, uv.y), ivec2(2, 22), 4, 31);
	vec3 c = mix(hex(0x7A5236), hex(0x4B2F1E), sat(w.ring * 0.9 + 0.35 * streak));
	c = mix(c, hex(0x8D6748), sat(-streak) * 0.4);
	c *= (0.9 + 0.2 * w.tone) * (1.0 + 0.12 * w.fibre);
	c = mix(c, hex(0x24140B), w.pore * 0.6);
	c = mix(c, hex(0x1E110A), w.knot * 0.8);
	Surf s;
	s.col = c;
	s.h = -0.06 * w.pore + 0.01 * w.fibre;
	s.rough = 0.40 + 0.14 * w.pore + 0.05 * w.fibre + 0.04 * fbm(uv, ivec2(6, 3), 3, 4);
	s.ao = 1.0; s.mask = w.ring;
	return s;
}
