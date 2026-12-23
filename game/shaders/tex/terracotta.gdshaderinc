// Fired clay of flower pots, with fine pores and pale lime stains.
#define TILE vec2(0.5, 0.5)
#define GAIN 3.0
Surf surface(vec2 uv) {
	float cloud = fbm(uv, ivec2(4, 4), 5, 3);
	float grain = fbm(uv, ivec2(150, 150), 3, 5);
	float rings = gnoise(vec2(uv.x * 3.0, uv.y * 130.0), ivec2(3, 130), 8);
	float lime = smoothstep(0.15, 0.55, fbm(uv + 0.4, ivec2(5, 6), 4, 12));
	Surf s;
	s.h = 0.05 * grain + 0.07 * cloud + 0.03 * rings;
	s.col = mix(vec3(0.72, 0.45, 0.33) * (1.0 + 0.10 * cloud + 0.05 * grain), vec3(0.80, 0.66, 0.56), lime * 0.45);
	s.rough = 0.85 + 0.06 * grain;
	s.ao = 1.0; s.mask = lime;
	return s;
}
