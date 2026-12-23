// Bark with long ridges along u and cracks between the plates.
#define TILE vec2(1.0, 0.5)
#define GAIN 0.5
Surf surface(vec2 uv) {
	vec2 w = uv + vec2(0.03, 0.02) * vec2(fbm(uv, ivec2(4, 4), 3, 1), fbm(uv, ivec2(4, 4), 3, 2));
	Cell a = voronoi(w, ivec2(5, 11), 1.0, 3);
	float plate = smoothstep(0.02, 0.34, a.edge);
	float rid = ridge(w, ivec2(5, 20), 4, 5);
	float grain = fbmg(uv, ivec2(60, 160), 3, 0.7, 7);
	float moss = smoothstep(0.25, 0.6, fbm(uv, ivec2(4, 3), 4, 11)) * plate;
	Surf s;
	s.h = 9.0 * plate * (0.6 + 0.4 * rnd(a.id, 4)) + 3.5 * rid + 0.7 * grain;
	s.col = mix(vec3(0.19, 0.145, 0.115), vec3(0.46, 0.385, 0.32), plate * (0.45 + 0.55 * rid)) * (1.0 + 0.16 * grain);
	s.col = mix(s.col, vec3(0.42, 0.44, 0.33), moss * 0.35);
	s.rough = 0.95;
	s.ao = 0.4 + 0.6 * plate; s.mask = moss;
	return s;
}
