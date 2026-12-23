// Paper: fibres, soft dents, slightly cloudy when you look at it closely.
#define TILE vec2(0.3, 0.3)
#define GAIN 4.0
Surf surface(vec2 uv) {
	float fib = lines(uv, ivec2(70, 70), 1.7, 0.05, 0.0, 1.57, 0.8, 3);
	float grain = fbmg(uv, ivec2(200, 200), 3, 0.7, 5);
	float cloud = fbm(uv, ivec2(6, 6), 4, 9);
	Surf s;
	s.h = 0.008 * grain + 0.012 * fib + 0.10 * cloud;
	s.col = vec3(0.935, 0.925, 0.895) * (1.0 + 0.012 * cloud + 0.010 * grain - 0.02 * fib);
	s.rough = 0.88;
	s.ao = 1.0; s.mask = fib;
	return s;
}
