// Fine smooth cotton for sheets, shirts and curtains, with soft creases.
#define TILE vec2(0.5, 0.5)
#define GAIN 2.0
Surf surface(vec2 uv) {
	float weave = sin(uv.x * TAU * 512.0) * sin(uv.y * TAU * 512.0);
	float soft = fbm(uv, ivec2(5, 7), 4, 3);
	float crease = pow(ridge(uv + 0.02 * soft, ivec2(3, 4), 3, 9), 8.0);
	float fib = fbm(uv, ivec2(170, 170), 2, 5);
	Surf s;
	s.h = 0.02 * weave + 0.7 * soft + 0.35 * crease;
	s.col = vec3(0.92, 0.915, 0.90) * (1.0 + 0.02 * fib + 0.02 * weave);
	s.rough = 0.85;
	s.ao = 1.0; s.mask = crease;
	return s;
}
