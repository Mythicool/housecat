// GLSL for TexBaker. House dust that has lain for forty years: gray flock felted out of a million hairs, with crumbs, sand, and here and there a coloured thread.
#define TILE vec2(1.5, 1.5)
#define PX ivec2(2048, 2048)
#define GAIN 2.2
#define SAMPLES 2
Surf surface(vec2 uv) {
	vec2 bend = 0.035 * vec2(fbm(uv, ivec2(6), 3, 61), fbm(uv + 0.4, ivec2(6), 3, 62));
	float clump = fbm(uv + bend, ivec2(7), 6, 5);
	float flock = fbmg(uv + bend * 0.5, ivec2(40), 5, 0.72, 9);
	float h1 = lines(uv + bend, ivec2(16), 2.6, 0.010, 0.4, 3.14, 0.65, 13);
	float h2 = lines(uv - bend * 1.4, ivec2(38), 2.6, 0.020, 1.0, 3.14, 0.80, 17);
	float h3 = lines(uv + bend * 2.0, ivec2(90), 2.4, 0.045, 2.0, 3.14, 0.85, 19);
	float yarn = lines(uv + bend * 1.2 + 0.3, ivec2(5), 2.2, 0.0055, 0.9, 3.14, 0.30, 23);
	Cell c = voronoi(uv, ivec2(110), 1.0, 29);
	float grit = (1.0 - smoothstep(0.16, 0.34, c.d1)) * step(rnd(c.id, 30), 0.10);
	Cell d = voronoi(uv + 0.5, ivec2(19), 1.0, 33);
	float crumb = (1.0 - smoothstep(0.07, 0.15, d.d1 + 0.05 * gnoise(uv * 160.0, ivec2(160), 35))) * step(rnd(d.id, 34), 0.12);
	Surf s;
	s.h = 5.0 * clump + 1.5 * flock + 1.3 * h1 + 0.8 * h2 + 0.45 * h3 + 1.8 * yarn + 1.2 * grit + 4.0 * crumb;
	vec3 gray = mix(hex(0x6d6459), hex(0xa1968a), sat(0.5 + 0.55 * clump + 0.45 * flock));
	gray = mix(gray, hex(0xc9c0b4), 0.55 * h1 + 0.40 * h2 + 0.25 * h3);
	gray = mix(gray, hex(0x3d362f), 0.6 * lines(uv + bend * 0.8 + 0.6, ivec2(26), 2.6, 0.012, 0.2, 3.14, 0.35, 41));
	vec3 dye = rnd(ivec2(floor(uv * 5.0)), 24) < 0.5 ? hex(0x7c3a35) : hex(0x3f5a78);
	gray = mix(gray, dye, yarn * 0.85);
	gray = mix(gray, mix(hex(0x6b4c33), hex(0xb59467), rnd(c.id, 31)), grit * 0.8);
	gray = mix(gray, mix(hex(0x94683c), hex(0xc99f62), rnd(d.id, 36)), crumb);
	s.col = gray;
	s.rough = 0.98;
	s.ao = 1.0;
	s.mask = sat(0.5 + 0.35 * clump + 0.30 * flock + 0.25 * h2);
	return s;
}
