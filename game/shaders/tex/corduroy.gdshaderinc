// Corduroy with ribs of 4 mm that run along v.
#define TILE vec2(0.256, 0.256)
#define GAIN 1.0
Surf surface(vec2 uv) {
	float x = uv.x * 64.0 + 0.10 * gnoise(uv * vec2(6.0, 9.0), ivec2(6, 9), 2);
	int id = wrap(int(floor(x)), 64);
	float f = abs(fract(x) - 0.5) * 2.0;
	float rib = sqrt(max(1.0 - f * f, 0.0));
	float pile = fbmg(uv, ivec2(190, 120), 3, 0.75, 5);
	float worn = fbm(uv, ivec2(3, 2), 3, 9);
	Surf s;
	s.h = 0.95 * rib + 0.16 * pile;
	s.col = vec3(0.85) * (0.50 + 0.50 * smoothstep(0.0, 0.75, rib)) * (1.0 + 0.09 * pile + 0.05 * worn) * (0.97 + 0.06 * rnd1(id, 3));
	s.rough = 0.93;
	s.ao = 0.45 + 0.55 * smoothstep(0.0, 0.7, rib); s.mask = rib;
	return s;
}
