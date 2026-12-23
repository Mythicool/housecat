// Dark polished soapstone for counters: nearly black, soft pale veins, tiny sparkling grains. Smooth as a mirror where nobody works.
#define TILE vec2(1.4, 1.4)
#define PX ivec2(2048, 2048)
#define GAIN 8.0
Surf surface(vec2 uv) {
	vec2 w = uv + 0.045 * vec2(fbm(uv, ivec2(3, 3), 4, 1), fbm(uv, ivec2(3, 3), 4, 2));
	float cloud = fbm(w, ivec2(4, 4), 6, 5);
	float v1 = pow(ridge(w, ivec2(2, 3), 4, 11), 16.0);
	float v2 = pow(ridge(w + 0.3, ivec2(6, 5), 3, 12), 22.0);
	Cell c = voronoi(uv, ivec2(420, 420), 1.0, 21);
	vec3 r = rnd3(c.id, 22);
	float speck = step(r.x, 0.30) * (1.0 - smoothstep(0.15, 0.45, c.d1));
	vec3 base = mix(vec3(0.135, 0.145, 0.150), vec3(0.205, 0.215, 0.215), 0.5 + 0.5 * cloud);
	base += vec3(0.33, 0.34, 0.33) * (v1 * 0.55 + v2 * 0.18) * (0.6 + 0.4 * cloud);
	base += speck * (r.y - 0.35) * 0.13;
	Surf s;
	s.h = 0.0025 * fbm(uv, ivec2(40, 40), 2, 31) - 0.004 * speck * r.z;
	s.col = base;
	s.rough = 0.13 + 0.05 * sat(fbm(uv, ivec2(5, 5), 5, 41) * 2.0) + 0.05 * v1 + 0.05 * speck * r.y;
	s.ao = 1.0; s.mask = v1;
	return s;
}
