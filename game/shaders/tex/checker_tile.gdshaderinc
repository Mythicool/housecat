// Stone floor of the kitchen: honed cream limestone and gray slate squares of 20 cm, worn edges, narrow joints.
#define TILE vec2(1.6, 1.6)
#define PX ivec2(2048, 2048)
#define GAIN 3.0
Surf surface(vec2 uv) {
	vec2 g = uv * 8.0;
	ivec2 id = ivec2(floor(g));
	vec2 f = (fract(g) - 0.5) * 0.2;
	vec3 r = rnd3(id, 3), q = rnd3(id, 4);
	bool slate = ((id.x + id.y) & 1) == 1;
	vec2 d = 0.1 - abs(f);
	float corner = length(max(0.004 - d, 0.0));
	float e = min(min(d.x, d.y), 0.004 - corner) - 0.0011 - 0.0006 * max(gnoise(uv * 110.0, ivec2(110), 5), 0.0) - 0.0018 * smoothstep(0.45, 0.8, gnoise(uv * 46.0, ivec2(46), 6));
	float body = smoothstep(0.0, 0.0014, e);
	vec2 v = uv + r.xy;                                                    // every stone has its own piece of rock
	float cloud = fbm(v, ivec2(9, 9), 5, 21);
	float vein = pow(ridge(v + 0.03 * vec2(gnoise(v * 8.0, ivec2(8), 1), gnoise(v * 8.0, ivec2(8), 2)), ivec2(7, 7), 3, 25), 9.0);
	// Split slate has shallow shelves. Alternate the direction of the cleft
	// from tile to tile, keeping the joints independent of the stone pattern.
	vec2 cut = r.x < 0.5 ? v : v.yx;
	cut.y += (r.y - 0.5) * cut.x + 0.015 * cloud;
	float layers = fbm(cut, ivec2(12, 95), 3, 67);
	float ledge = smoothstep(0.16, 0.25, layers);
	float shell = 1.0 - smoothstep(0.02, 0.085, abs(cloud + 0.09 * layers - 0.31));
	float rim = 1.0 - smoothstep(0.001, 0.007, e);
	float grain = fbm(uv, ivec2(300, 300), 3, 27);
	Cell c = voronoi(uv, ivec2(190, 190), 1.0, 29);
	float pit = (1.0 - smoothstep(0.05, 0.22, c.d1)) * step(rnd(c.id, 30), 0.13) * step(0.0, cloud);
	vec3 lime = mix(vec3(0.80, 0.755, 0.665), vec3(0.72, 0.665, 0.565), 0.5 + 0.5 * cloud) * (0.95 + 0.09 * q.x);
	lime = mix(lime, vec3(0.62, 0.55, 0.45), vein * 0.47 + pit * 0.45);
	lime += vec3(0.058, 0.053, 0.044) * shell + 0.027 * layers;
	vec3 slt = mix(vec3(0.225, 0.235, 0.240), vec3(0.160, 0.170, 0.178), 0.5 + 0.5 * cloud) * (0.88 + 0.24 * q.x);
	slt = mix(slt, vec3(0.40, 0.41, 0.41), vein * 0.40);
	slt += 0.043 * layers + 0.015 * ledge + 0.022 * rim;
	float grout = fbm(uv, ivec2(420, 420), 2, 9);
	Surf s;
	float bump = slate ? 0.035 * grain + 0.10 * cloud + 0.065 * ledge : 0.018 * grain - 0.10 * pit + 0.05 * cloud;
	s.h = body * (0.7 * (1.0 - pow(1.0 - sat(e / 0.0035), 2.0)) + bump + dot(q.yz - 0.5, f) * 7.0) + (1.0 - body) * 0.12 * grout;
	s.col = mix(vec3(0.50, 0.465, 0.41) * (1.0 + 0.15 * grout), (slate ? slt : lime) * (1.0 + 0.05 * grain), body);
	s.rough = mix(0.95, (slate ? 0.38 + 0.07 * ledge : 0.34) + 0.10 * cloud + 0.25 * pit + 0.05 * q.y + 0.12 * rim, body);
	s.ao = mix(0.8, 1.0, body);
	s.mask = slate ? 1.0 : 0.0;
	return s;
}
