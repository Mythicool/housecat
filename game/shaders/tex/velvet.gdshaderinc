// Velvet: short dense pile that lies in different directions where somebody sat or stroked it. The cloth shader makes the bright edge.
#define TILE vec2(0.6, 0.6)
#define GAIN 1.5
Surf surface(vec2 uv) {
	float lay = fbmg(uv + 0.05 * vec2(gnoise(uv * 5.0, ivec2(5), 1), gnoise(uv * 5.0, ivec2(5), 2)), ivec2(3, 2), 3, 0.4, 3);
	float crush = smoothstep(-0.25, 0.55, lay);
	float pile = fbmg(uv, ivec2(330, 260), 2, 0.8, 5);
	float comb = gnoise(vec2(uv.x * 220.0, uv.y * 36.0), ivec2(220, 36), 9);
	Surf s;
	s.h = 0.10 * pile + 0.03 * comb + 1.1 * lay;
	s.col = vec3(0.84) * (0.86 + 0.14 * pile * 0.5) * mix(0.94, 1.07, crush);
	s.rough = 0.95;
	s.ao = 0.9 + 0.1 * pile; s.mask = crush;
	return s;
}
