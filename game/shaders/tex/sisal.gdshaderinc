// Sisal rope wound around a post: rope of 7 mm, the windings run along u.
#define TILE vec2(0.224, 0.112)
#define PX ivec2(1024, 512)
#define GAIN 0.5
Surf surface(vec2 uv) {
	float y = uv.y * 16.0;
	int id = wrap(int(floor(y)), 16);
	float f = (fract(y) - 0.5) * 2.0;
	float prof = sqrt(max(1.0 - f * f, 0.0));
	float tw = fract(uv.x * 28.0 + f * 0.42 + rnd1(id, 3));
	float strand = sqrt(max(1.0 - pow((tw - 0.5) * 2.0, 2.0), 0.0));
	float fib = gnoise(vec2(uv.x * 60.0 + f * 2.0, uv.y * 420.0 - uv.x * 224.0), ivec2(60, 420), 5);
	float loose = lines(uv, ivec2(22, 11), 2.4, 0.02, 0.2, 0.9, 0.7, 9);
	Surf s;
	s.h = 2.8 * prof + 0.9 * strand * prof + 0.18 * fib + 0.5 * loose;
	s.col = vec3(0.79, 0.68, 0.49) * (0.42 + 0.58 * smoothstep(0.0, 0.8, prof * (0.6 + 0.4 * strand))) * (1.0 + 0.13 * fib) + 0.10 * loose;
	s.rough = 0.93;
	s.ao = 0.35 + 0.65 * smoothstep(0.0, 0.7, prof); s.mask = prof;
	return s;
}
