// Brown corrugated board. The waves inside show through as faint stripes across u, 7 mm apart.
#define TILE vec2(0.56, 0.56)
#define GAIN 3.0
Surf surface(vec2 uv) {
	float flute = sin(uv.x * TAU * 80.0 + 0.4 * gnoise(uv * vec2(4.0, 7.0), ivec2(4, 7), 1));
	float fib = lines(uv, ivec2(80, 80), 2.2, 0.07, 1.2, 0.9, 0.8, 3);
	float dark = lines(uv + 0.4, ivec2(60, 60), 1.6, 0.05, 0.3, 1.57, 0.5, 23);
	float grain = fbmg(uv, ivec2(150, 210), 3, 0.7, 5);
	float cloud = fbm(uv, ivec2(4, 5), 5, 9);
	Surf s;
	s.h = 0.045 * flute + 0.012 * grain + 0.35 * cloud + 0.012 * fib;
	s.col = vec3(0.735, 0.565, 0.385) * (1.0 + 0.05 * cloud + 0.05 * grain + 0.018 * flute + 0.07 * fib - 0.13 * dark);
	s.rough = 0.90 + 0.04 * grain;
	s.ao = 1.0; s.mask = 0.5 + 0.5 * flute;
	return s;
}
