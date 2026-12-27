// GLSL for TexBaker, see close.gd. The ends of the pile of a velvet that has grown ten times, seen from above: single soft fibres that come out of the weave in tufts.
// red = tone of the fibre, green = clouds, blue = how round it is here, alpha = how high it stands. Only numbers, no colours.
#define TILE vec2(0.20, 0.20)
#define PX ivec2(1024, 1024)
#define GAIN 0.6
#define SAMPLES 2
Surf surface(vec2 uv) {
	vec2 w = uv + 0.0045 * vec2(gnoise(uv * 23.0, ivec2(23), 1), gnoise(uv * 23.0, ivec2(23), 2));
	Cell t = voronoi(w, ivec2(70), 0.9, 3);
	Cell f = voronoi(w + 0.0012 * vec2(gnoise(uv * 140.0, ivec2(140), 7), gnoise(uv * 140.0, ivec2(140), 8)), ivec2(210), 1.0, 9);
	vec3 r = rnd3(f.id, 4);
	float fibre = sat(1.0 - f.d1 * f.d1 * 1.9);
	float tuft = sat(1.0 - pow(t.d1 / 0.85, 2.4));
	float tall = (0.60 + 0.40 * r.x) * (0.55 + 0.45 * tuft) * (0.35 + 0.65 * fibre);
	Surf s;
	s.h = tall * 3.0;
	s.col = vec3(0.25 + 0.75 * r.y, sat(0.5 + 0.6 * fbm(uv, ivec2(5), 4, 21)), fibre);
	s.rough = 1.0;
	s.ao = 0.6 + 0.4 * tuft;
	s.mask = tall;
	return s;
}
