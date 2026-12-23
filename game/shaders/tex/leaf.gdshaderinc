// Skin of a leaf: a net of fine veins, spots of lighter and darker green, waxy shine. White-green, so the tint can shift it.
#define TILE vec2(0.12, 0.12)
#define PX ivec2(512, 512)
#define GAIN 3.0
Surf surface(vec2 uv) {
	vec2 w = uv + 0.012 * vec2(gnoise(uv * 8.0, ivec2(8), 1), gnoise(uv * 8.0, ivec2(8), 2));
	Cell a = voronoi(w, ivec2(11, 9), 1.0, 3);
	Cell b = voronoi(w, ivec2(38, 34), 1.0, 4);
	float va = 1.0 - smoothstep(0.0, 0.07, a.edge), vb = 1.0 - smoothstep(0.0, 0.10, b.edge);
	float cloud = fbm(uv, ivec2(4, 4), 4, 7);
	Surf s;
	s.h = -0.10 * va - 0.04 * vb + 0.12 * cloud;
	s.col = mix(vec3(0.28, 0.42, 0.17), vec3(0.20, 0.33, 0.12), 0.5 + 0.5 * cloud);
	s.col = mix(s.col, vec3(0.45, 0.56, 0.30), va * 0.45 + vb * 0.15);
	s.rough = 0.42 + 0.08 * cloud + 0.10 * va;
	s.ao = 1.0; s.mask = va;
	return s;
}
