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
	float cloud = fbm(uv, ivec2(5, 24), 3, 9);
	// The lighter sapwood streaks follow the length of the board. Vary the cut
	// across the eight boards so adjacent pieces needn't have the same figure.
	vec2 cut = uv + vec2(0.0, 0.003 * cloud);
	float streak = fbm(cut, ivec2(3, 97), 3, 16);
	float sap = smoothstep(0.15, 0.65, streak + 0.28 * cloud);
	vec3 light = mix(hex(0xC68E52), hex(0xD7AF78), w.tone);
	vec3 c = mix(light, hex(0x996033), w.ring * 0.82 + w.early * 0.21);
	c = mix(c, hex(0xE7C698), 0.34 * sap + w.fleck * 0.56);
	c *= 1.0 + 0.11 * w.fibre + 0.06 * cloud + 0.06 * streak;
	c = mix(c, hex(0x5A3517), w.pore * 0.68);
	vec3 knot = mix(hex(0x8A5A2E), hex(0x5B371A), smoothstep(-0.4, 0.6, w.fibre));
	c = mix(c, c * 0.82, w.halo);
	c = mix(c, knot, w.knot * 0.85);
	Surf s;
	s.col = c;
	// Open spring growth absorbs finish. Denser latewood and the rays catch
	// a cleaner glint, even where the grain runs through a broad reflection.
	s.h = -0.068 * w.pore - 0.016 * w.early + 0.009 * w.fibre - 0.04 * w.knot + 0.035 * streak;
	s.rough = 0.315 + 0.17 * w.pore + 0.035 * w.fibre + 0.07 * w.knot
			+ 0.035 * w.early - 0.035 * w.ring - 0.025 * w.fleck + 0.032 * streak;
	s.ao = 1.0;
	s.mask = w.ring;
	return s;
}
