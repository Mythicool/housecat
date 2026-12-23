// Pressed cork for boards and mats.
#define TILE vec2(0.3, 0.3)
#define GAIN 2.0
Surf surface(vec2 uv) {
	Cell a = voronoi(uv, ivec2(60, 60), 1.0, 1);
	vec3 r = rnd3(a.id, 2);
	float grain = fbmg(uv, ivec2(170, 170), 3, 0.7, 5);
	Surf s;
	s.h = 0.25 * smoothstep(0.0, 0.2, a.edge) * r.x + 0.05 * grain;
	s.col = mix(vec3(0.70, 0.51, 0.33), vec3(0.52, 0.34, 0.20), r.y) * (1.0 + 0.08 * grain) * (0.8 + 0.2 * smoothstep(0.0, 0.15, a.edge));
	s.col = mix(s.col, vec3(0.28, 0.17, 0.10), step(r.z, 0.08) * 0.7);
	s.rough = 0.9; s.ao = 1.0; s.mask = r.y;
	return s;
}
