// GLSL for TexBaker, see steel.gd. Power-floated concrete of a hall floor: clouds of cement, arcs of the machine that smoothed it, small stones that show, pinholes and hair cracks.
#define TILE vec2(2.4, 2.4)
#define PX ivec2(2048, 2048)
#define GAIN 3.0
#define SAMPLES 2
Surf surface(vec2 uv) {
	vec2 bend = 0.02 * vec2(fbm(uv, ivec2(5), 3, 11), fbm(uv + 0.3, ivec2(5), 3, 12));
	float cloud = fbm(uv + bend, ivec2(3), 6, 21), mottle = fbm(uv, ivec2(17), 4, 23);
	float arcs = lines(uv + bend, ivec2(5), 2.8, 0.020, 0.6, 3.14, 0.75, 31);
	float grain = fbmg(uv, ivec2(300), 3, 0.7, 41);
	Cell s1 = voronoi(uv, ivec2(110), 1.0, 51);
	float stone = (1.0 - smoothstep(0.16, 0.40, s1.d1)) * step(rnd(s1.id, 52), 0.30) * smoothstep(-0.1, 0.4, mottle + cloud);
	Cell h = voronoi(uv, ivec2(75), 1.0, 61);
	float hole = (1.0 - smoothstep(0.05, 0.11, h.d1)) * step(rnd(h.id, 62), 0.05);
	Cell c = voronoi(uv + 0.6 * bend + 0.004 * vec2(gnoise(uv * 60.0, ivec2(60), 63), gnoise(uv * 60.0, ivec2(60), 64)), ivec2(3), 0.95, 65);
	float crack = (1.0 - smoothstep(0.0, 0.0016, c.edge)) * smoothstep(0.05, 0.35, fbm(uv + 0.5, ivec2(4), 3, 66));
	Surf s;
	s.h = 0.06 * grain + 0.10 * stone + 0.35 * mottle + 0.8 * cloud - 0.55 * hole - 0.40 * crack + 0.05 * arcs;
	s.col = vec3(0.455, 0.445, 0.425) * (1.0 + 0.20 * cloud + 0.10 * mottle + 0.06 * grain + 0.05 * arcs);
	s.col = mix(s.col, s.col * mix(vec3(0.70, 0.66, 0.62), vec3(1.22, 1.20, 1.16), rnd(s1.id, 53)), stone * 0.6);
	s.col *= (1.0 - 0.30 * hole) * (1.0 - 0.50 * crack);
	s.rough = sat(0.56 + 0.16 * cloud + 0.10 * mottle + 0.05 * grain + 0.25 * hole + 0.2 * crack - 0.06 * arcs);
	s.ao = 1.0 - 0.5 * hole - 0.4 * crack;
	s.mask = sat(0.5 + 0.5 * cloud);
	return s;
}
