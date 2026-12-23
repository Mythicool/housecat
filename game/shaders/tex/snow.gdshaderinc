// Settled snow: soft lumps, grains, a few crystals (mask) that glitter in the snow shader.
#define TILE vec2(2.0, 2.0)
#define GAIN 1.0
Surf surface(vec2 uv) {
	float lump = fbm(uv, ivec2(7, 7), 5, 3);
	float grain = fbmg(uv, ivec2(210, 210), 2, 0.8, 5);
	Cell c = voronoi(uv, ivec2(300, 300), 1.0, 7);
	Surf s;
	s.h = 14.0 * lump + 0.8 * grain;
	s.col = vec3(0.945, 0.955, 0.975) * (1.0 + 0.012 * grain);
	s.rough = 0.80 + 0.10 * grain;
	s.ao = 1.0; s.mask = step(rnd(c.id, 8), 0.05) * (1.0 - smoothstep(0.1, 0.35, c.d1));
	return s;
}
