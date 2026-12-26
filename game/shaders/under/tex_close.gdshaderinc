// GLSL for TexBaker, see close.gd. What an old thing carries that has grown ten times: nobody has wiped it for forty years.
// red = lint and dust, green = clouds of grime, blue = hairline scratches, alpha = fine grain. Only numbers, no colours. The relief holds the lint.
#define TILE vec2(0.55, 0.55)
#define PX ivec2(1024, 1024)
#define GAIN 3.0
#define SAMPLES 2
Surf surface(vec2 uv) {
	vec2 bend = 0.05 * vec2(fbm(uv, ivec2(5), 3, 61), fbm(uv + 0.4, ivec2(5), 3, 62));
	float hair = lines(uv + bend, ivec2(9), 2.6, 0.017, 0.4, 3.14, 0.55, 3);
	hair = max(hair, 0.75 * lines(uv - bend, ivec2(21), 2.2, 0.026, 1.0, 3.14, 0.70, 7));
	hair = max(hair, 0.55 * lines(uv + bend * 1.7, ivec2(44), 2.0, 0.045, 2.0, 3.14, 0.75, 11));
	float flock = fbm(uv + bend, ivec2(26), 4, 15) * 0.5 + 0.5;
	Cell crumb = voronoi(uv, ivec2(48), 1.0, 19);
	float bit = (1.0 - smoothstep(0.10, 0.26, crumb.d1)) * step(rnd(crumb.id, 20), 0.22);
	float lint = sat(0.62 * flock + 0.55 * hair + 0.35 * bit);
	float grime = sat(0.5 + 0.55 * fbm(uv, ivec2(3), 6, 31) + 0.18 * fbm(uv, ivec2(2, 11), 4, 33));
	float cut = lines(uv, ivec2(8), 2.6, 0.0065, 0.3, 0.8, 0.55, 41);
	cut = max(cut, 0.8 * lines(uv + 0.3, ivec2(19), 2.4, 0.013, 0.9, 3.14, 0.55, 43));
	cut = max(cut, 0.55 * lines(uv + 0.7, ivec2(47), 2.2, 0.026, 0.5, 3.14, 0.65, 47));
	Surf s;
	s.h = 0.55 * flock + 0.50 * hair + 0.45 * bit;
	s.col = vec3(lint, grime, cut);
	s.rough = 1.0;
	s.ao = sat(0.72 + 0.5 * flock);
	s.mask = sat(0.5 + 0.5 * fbm(uv, ivec2(150), 3, 53));
	return s;
}
