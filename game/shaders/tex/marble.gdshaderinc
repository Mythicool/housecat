// White marble with gray veins, honed.
#define TILE vec2(1.4, 1.4)
#define GAIN 8.0
Surf surface(vec2 uv) {
	vec2 w = uv + 0.07 * vec2(fbm(uv, ivec2(2, 3), 5, 1), fbm(uv, ivec2(3, 2), 5, 2));
	float cloud = fbm(w, ivec2(3, 3), 6, 5);
	float v1 = pow(ridge(w, ivec2(2, 2), 5, 11), 13.0);
	float v2 = pow(ridge(w + 0.3, ivec2(5, 4), 4, 12), 16.0);
	Surf s;
	s.h = 0.003 * fbm(uv, ivec2(30, 30), 2, 31);
	s.col = vec3(0.90, 0.895, 0.88) * (1.0 + 0.035 * cloud) - vec3(0.42, 0.40, 0.37) * (v1 * 0.6 + v2 * 0.22) * (0.65 + 0.5 * cloud);
	s.rough = 0.20 + 0.06 * sat(fbm(uv, ivec2(5, 5), 5, 41) * 2.0) + 0.05 * v1;
	s.ao = 1.0; s.mask = v1;
	return s;
}
