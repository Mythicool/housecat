// Plain weave of uneven linen yarn, 1.2 mm apart. White, so the tint is the colour of the cloth.
#define TILE vec2(0.36, 0.36)
#define PX ivec2(1024, 1024)
#define GAIN 1.0
Surf surface(vec2 uv) {
	vec2 w = uv + 0.0016 * vec2(gnoise(uv * vec2(6.0, 14.0), ivec2(6, 14), 1), gnoise(uv * vec2(14.0, 6.0), ivec2(14, 6), 2));
	vec2 g = w * 300.0;
	ivec2 id = wrap(ivec2(floor(g)), ivec2(300));
	vec2 f = fract(g) - 0.5;
	// every yarn has thick and thin places
	float ta = 0.30 + 0.13 * vnoise(vec2(uv.x * 26.0, float(id.y)), ivec2(26, 300), 11) + 0.10 * step(rnd1(id.y, 5), 0.10);
	float tb = 0.30 + 0.13 * vnoise(vec2(float(id.x), uv.y * 26.0), ivec2(300, 26), 12) + 0.10 * step(rnd1(id.x, 6), 0.10);
	float over = ((id.x + id.y) & 1) == 0 ? 1.0 : -1.0;
	float ha = sqrt(max(1.0 - pow(f.y / ta * 0.8, 2.0), 0.0)) + over * 0.55 * cos(f.x * PI);
	float hb = sqrt(max(1.0 - pow(f.x / tb * 0.8, 2.0), 0.0)) - over * 0.55 * cos(f.y * PI);
	bool a = ha > hb;
	float top = max(ha, hb);
	float fib = a ? gnoise(vec2(uv.x * 260.0, uv.y * 2400.0 + uv.x * 300.0), ivec2(260, 2400), 21) : gnoise(vec2(uv.x * 2400.0 + uv.y * 300.0, uv.y * 260.0), ivec2(2400, 260), 22);
	float tone = a ? rnd1(id.y, 31) : rnd1(id.x, 32);
	float cover = smoothstep(0.0, 0.35, top);
	Surf s;
	s.h = 0.16 * max(top, 0.0) + 0.02 * fib;
	s.col = vec3(0.90, 0.885, 0.855) * (0.86 + 0.14 * tone) * (0.55 + 0.45 * cover) * (1.0 + 0.10 * fib);
	s.rough = 0.88;
	s.ao = 0.55 + 0.45 * cover; s.mask = cover;
	return s;
}
