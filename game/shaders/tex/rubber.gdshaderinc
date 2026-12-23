// Matt rubber with a trace of dust.
#define TILE vec2(0.3, 0.3)
#define GAIN 5.0
Surf surface(vec2 uv) {
	float skin = fbmg(uv, ivec2(190, 190), 2, 0.7, 3);
	float dust = fbm(uv, ivec2(5, 5), 5, 5);
	Surf s;
	s.h = 0.014 * skin;
	s.col = vec3(0.86) * (1.0 + 0.05 * dust);
	s.rough = 0.78 + 0.07 * dust;
	s.ao = 1.0; s.mask = 0.0;
	return s;
}
