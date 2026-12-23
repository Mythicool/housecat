// Old red bricks, 21 x 6.5 cm, with rough lime mortar.
#define TILE vec2(0.88, 0.90)
#define PX ivec2(1024, 1024)
#define GAIN 1.5
Surf surface(vec2 uv) {
	vec2 g = uv * vec2(4.0, 12.0);
	float row = floor(g.y);
	g.x += mod(row, 2.0) * 0.5;
	ivec2 id = wrap(ivec2(floor(g)), ivec2(4, 12));
	vec2 f = (fract(g) - 0.5) * vec2(0.22, 0.075);
	vec3 r = rnd3(id, 3), q = rnd3(id, 4);
	float rag = 0.0022 * fbm(uv, ivec2(40, 40), 3, 5) + 0.0015 * gnoise(uv * 13.0, ivec2(13), 6);
	vec2 d = vec2(0.105, 0.0325) + (q.xy - 0.5) * 0.003 - abs(f);
	float e = min(min(d.x, d.y), 0.006 - length(max(0.006 - d, 0.0))) + rag;
	float body = smoothstep(-0.0008, 0.0016, e);
	float grain = fbm(uv, ivec2(110, 110), 4, 9), cloud = fbm(uv + r.xy, ivec2(6, 6), 4, 11);
	Cell c = voronoi(uv, ivec2(80, 80), 1.0, 15);
	float hole = (1.0 - smoothstep(0.08, 0.28, c.d1)) * step(rnd(c.id, 16), 0.16);
	vec3 clay = mix(vec3(0.60, 0.29, 0.20), vec3(0.44, 0.19, 0.14), r.z) * (0.85 + 0.35 * q.z);
	clay = mix(clay, vec3(0.25, 0.14, 0.12), smoothstep(0.55, 0.95, r.x) * 0.55);
	clay *= 1.0 + 0.16 * cloud + 0.10 * grain;
	Surf s;
	s.h = mix(-6.5 + 0.7 * grain + 0.5 * cloud, 0.35 * grain + 0.6 * cloud - 1.0 * hole - 2.2 * pow(1.0 - sat(e / 0.007), 2.0) + (r.y - 0.5) * 2.0, body);
	s.col = mix(vec3(0.71, 0.68, 0.62) * (1.0 + 0.12 * grain), clay * (1.0 - 0.45 * hole), body);
	s.rough = 0.92 + 0.05 * grain;
	s.ao = 1.0; s.mask = body;
	return s;
}
