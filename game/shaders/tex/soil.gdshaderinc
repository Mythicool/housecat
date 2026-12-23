// Potting soil: dark crumbs, fibres and white perlite grains.
#define TILE vec2(0.3, 0.3)
#define GAIN 0.6
Surf surface(vec2 uv) {
	Cell a = voronoi(uv, ivec2(26, 26), 1.0, 1);
	Cell b = voronoi(uv, ivec2(70, 70), 1.0, 2);
	float big = sqrt(max(1.0 - a.d1 * a.d1 * 1.6, 0.0)) * (0.3 + 0.7 * rnd(a.id, 3));
	float small = sqrt(max(1.0 - b.d1 * b.d1 * 1.8, 0.0)) * (0.3 + 0.7 * rnd(b.id, 4));
	float grain = fbmg(uv, ivec2(160, 160), 3, 0.75, 5);
	float fib = lines(uv, ivec2(22, 22), 2.2, 0.03, 0.0, 1.57, 0.6, 13);
	float perl = step(rnd(b.id, 9), 0.035) * smoothstep(0.55, 0.35, b.d1);
	float hgt = big * 0.65 + small * 0.45;
	Surf s;
	s.h = 4.5 * hgt + 0.5 * grain + 0.5 * fib + 1.0 * perl;
	s.col = mix(vec3(0.115, 0.078, 0.055), vec3(0.27, 0.19, 0.135), sat(hgt * 0.8 + 0.15 * grain)) * (0.8 + 0.4 * rnd(b.id, 6));
	s.col = mix(s.col, vec3(0.42, 0.30, 0.20), fib * 0.6);
	s.col = mix(s.col, vec3(0.86, 0.85, 0.82), perl);
	s.rough = 0.97;
	s.ao = 0.45 + 0.55 * smoothstep(0.1, 0.7, hgt); s.mask = perl;
	return s;
}
