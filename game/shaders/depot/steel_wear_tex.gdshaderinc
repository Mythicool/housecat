// GLSL for TexBaker, see steel.gd. What use leaves on every surface of the hall. Only numbers, no colours:
// red = where a hard thing has knocked (chips begin at the highest places), green = clouds of grime, blue = scratches, alpha = fine grain. The relief holds soft dents.
#define TILE vec2(1.4, 1.4)
#define PX ivec2(1024, 1024)
#define GAIN 3.0
#define SAMPLES 2
Surf surface(vec2 uv) {
	vec2 bend = 0.03 * vec2(fbm(uv, ivec2(6), 3, 71), fbm(uv + 0.4, ivec2(6), 3, 72));
	float chip = sat(0.5 + 0.42 * fbm(uv + bend, ivec2(9), 5, 15) + 0.24 * fbmg(uv, ivec2(70), 3, 0.6, 17));
	float grime = sat(0.5 + 0.55 * fbm(uv, ivec2(3), 6, 31) + 0.18 * fbm(uv, ivec2(13, 2), 4, 33));
	float cut = lines(uv + bend * 0.4, ivec2(7), 2.6, 0.0050, 0.3, 0.9, 0.55, 41);
	cut = max(cut, 0.75 * lines(uv + 0.3, ivec2(17), 2.4, 0.010, 1.1, 3.14, 0.50, 43));
	cut = max(cut, 0.45 * lines(uv + 0.7, ivec2(43), 2.2, 0.020, 0.5, 3.14, 0.60, 47));
	Surf s;
	s.h = 1.6 * fbm(uv, ivec2(7), 3, 81) + 0.05 * fbmg(uv, ivec2(120), 2, 0.6, 83) - 0.10 * cut;
	s.col = vec3(chip, grime, cut);
	s.rough = 1.0;
	s.ao = 1.0;
	s.mask = sat(0.5 + 0.5 * fbm(uv, ivec2(170), 3, 53));
	return s;
}
