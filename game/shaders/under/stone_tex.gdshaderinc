// GLSL for TexBaker, see Close.texture(). The skin of a brick that has grown fourteen times: folds of the clay from the mould, pits where grit has fallen out, cracks from the fire, sand. Heights in millimetres.
// red = pits and cracks, green = clouds of the fire, blue = how firmly a coat of lime holds here (it comes off in plates), alpha = sand. Only numbers, no colours.
#define TILE vec2(6.4, 6.4)
#define PX ivec2(2048, 2048)
#define GAIN 1.0
#define SAMPLES 2
Surf surface(vec2 uv) {
	vec2 bend = 0.030 * vec2(fbm(uv, ivec2(4), 3, 11), fbm(uv + 0.37, ivec2(4), 3, 12));
	float wave = fbm(uv + bend, ivec2(5, 9), 5, 22), fold = ridge(uv + bend * 1.6, ivec2(4, 11), 3, 21);
	Cell pit = voronoi(uv + bend * 0.7, ivec2(44), 1.0, 23);
	float size = 0.08 + 0.40 * rnd(pit.id, 24) * rnd(pit.id, 25);
	float hole = (1.0 - smoothstep(size * 0.35, size, pit.d1)) * step(rnd(pit.id, 26), 0.36);
	Cell grit = voronoi(uv, ivec2(170), 1.0, 27);
	float speck = (1.0 - smoothstep(0.10, 0.34, grit.d1)) * step(rnd(grit.id, 28), 0.34);
	float crack = lines(uv + bend * 2.2, ivec2(5), 3.0, 0.008, 0.25, 1.0, 0.42, 31);
	crack = max(crack, 0.85 * lines(uv + bend * 1.5 + 0.3, ivec2(11), 2.6, 0.011, 1.3, 3.14, 0.36, 33));
	float sand = fbm(uv, ivec2(230), 3, 35);
	float cloud = sat(0.5 + 0.50 * fbm(uv + bend, ivec2(3, 4), 6, 41) + 0.16 * fbm(uv, ivec2(21), 3, 42));
	Cell plate = voronoi(uv + bend * 1.2, ivec2(26), 1.0, 43);
	Cell chip = voronoi(uv + bend * 0.6, ivec2(83), 1.0, 44);
	Surf s;
	s.h = 17.0 * wave + 13.0 * pow(fold, 3.0) - 19.0 * hole - 5.0 * speck - 15.0 * crack + 1.3 * sand;
	s.col = vec3(sat(max(hole, crack) + 0.35 * speck), cloud, sat(0.46 * rnd(plate.id, 45) + 0.24 * rnd(chip.id, 46) + 0.30 * (0.5 + 0.5 * fbm(uv, ivec2(9), 4, 47))));
	s.rough = 0.92;
	s.ao = 1.0 - 0.55 * hole - 0.35 * crack;
	s.mask = sat(0.5 + 0.55 * sand);
	return s;
}
