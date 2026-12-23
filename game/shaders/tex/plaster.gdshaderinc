// A painted plaster wall: small bumps of the paint roller, waves of the trowel, a few filled holes and hair cracks.
#define TILE vec2(1.8, 1.8)
#define PX ivec2(2048, 2048)
#define GAIN 3.0
#define SHADE 0.7
Surf surface(vec2 uv) {
	float roll = fbmg(uv, ivec2(420, 380), 3, 0.62, 3);
	float roll2 = fbmg(uv + 0.31, ivec2(170, 210), 2, 0.6, 8);
	float wave = fbm(uv, ivec2(4, 5), 3, 21);
	float trowel = ridge(uv + 0.02 * vec2(gnoise(uv * 6.0, ivec2(6), 5), gnoise(uv * 6.0, ivec2(6), 6)), ivec2(9, 14), 3, 33);
	Cell c = voronoi(uv + 0.012 * vec2(gnoise(uv * 40.0, ivec2(40), 41), gnoise(uv * 40.0, ivec2(40), 42)), ivec2(3, 3), 0.9, 44);
	float where_crack = smoothstep(0.35, 0.6, gnoise(uv * 5.0, ivec2(5), 45));
	float crack = (1.0 - smoothstep(0.0, 0.0022, c.edge)) * where_crack;
	float patches = smoothstep(0.62, 0.75, vnoise(uv * vec2(7.0, 8.0), ivec2(7, 8), 51));
	Surf s;
	s.h = 0.050 * roll * (1.0 - 0.75 * patches) + 0.035 * roll2 + 0.75 * wave + 0.10 * trowel - 0.10 * crack;
	s.col = vec3(0.925, 0.915, 0.895) * (1.0 + 0.012 * wave + 0.010 * roll2 - 0.02 * crack);
	s.rough = 0.86 + 0.05 * roll2 - 0.08 * patches;
	s.ao = 1.0 - 0.25 * crack;
	s.mask = 0.5 + 0.5 * wave;
	return s;
}
