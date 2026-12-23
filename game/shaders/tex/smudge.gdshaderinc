// For polished things (chrome, brass, glass, porcelain): almost flat, wiped streaks and finger marks that only show in the shine.
#define TILE vec2(0.5, 0.5)
#define GAIN 12.0
Surf surface(vec2 uv) {
	float wipe = fbm(uv + 0.03 * vec2(gnoise(uv * 3.0, ivec2(3), 1), gnoise(uv * 3.0, ivec2(3), 2)), ivec2(3, 26), 4, 3);
	float cloud = fbm(uv, ivec2(4, 4), 5, 5);
	float hair = lines(uv, ivec2(22, 22), 2.6, 0.012, 0.0, 1.57, 0.5, 9);
	Cell c = voronoi(uv, ivec2(6, 6), 0.8, 15);
	float r = length(c.to * vec2(1.0, 0.75)) * 6.0;
	float finger = (1.0 - smoothstep(0.55, 0.95, r)) * step(rnd(c.id, 16), 0.28) * (0.5 + 0.5 * sin(r * 42.0 + 5.0 * gnoise(uv * 16.0, ivec2(16), 17)));
	Surf s;
	s.h = 0.0010 * cloud - 0.0015 * hair;
	s.col = vec3(0.97 + 0.03 * cloud);
	s.rough = sat(0.40 + 0.22 * wipe + 0.30 * cloud + 0.30 * finger + 0.35 * hair);      // the material scales it down
	s.ao = 1.0; s.mask = finger;
	return s;
}
