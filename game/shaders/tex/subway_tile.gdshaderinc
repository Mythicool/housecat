// Glazed wall tiles, 15 x 7.5 cm, half offset, 2 mm joints. The glaze is thick and a little wavy, every tile sits a hair crooked.
#define TILE vec2(1.2, 0.6)
#define PX ivec2(2048, 1024)
#define GAIN 3.0
Surf surface(vec2 uv) {
	vec2 g = vec2(8.0, 8.0) * uv;
	float row = floor(g.y);
	g.x += mod(row, 2.0) * 0.5;
	ivec2 id = wrap(ivec2(floor(g)), ivec2(8));
	vec2 f = (fract(g) - 0.5) * vec2(0.15, 0.075);
	vec3 r = rnd3(id, 3), q = rnd3(id, 4);
	vec2 d = vec2(0.075, 0.0375) - abs(f);
	vec2 corner = max(0.005 - d, vec2(0.0));
	float e = min(min(d.x, d.y), 0.005 - length(corner)) - 0.001
			- 0.0003 * gnoise(uv * vec2(160.0, 80.0), ivec2(160, 80), 5);
	float body = smoothstep(0.0, 0.0022, e);
	float round_edge = 1.0 - pow(1.0 - sat(e / 0.0045), 3.0);
	float grout = fbm(uv, ivec2(300, 150), 2, 9);
	// A soft crown bends the strip of light from the window. Glaze pools
	// in a narrow, slightly cooler line just inside the shoulder.
	vec2 arch = 1.0 - pow(abs(f) / vec2(0.075, 0.0375), vec2(3.0));
	float crown = arch.x * arch.y * (0.24 + 0.32 * q.x);
	float pool = smoothstep(0.001, 0.004, e) * (1.0 - smoothstep(0.004, 0.010, e));
	float flow = fbm(uv + q.xy, ivec2(22, 11), 3, int(r.x * 50.0));
	Surf s;
	s.h = body * (1.45 * round_edge + crown - 0.07 * pool + 0.17 * flow
			+ dot(r.xy - 0.5, f) * 12.0) + (1.0 - body) * 0.12 * grout;
	vec3 glaze = mix(vec3(0.898, 0.911, 0.886), vec3(0.956, 0.923, 0.855), q.y);
	glaze *= (0.965 + 0.065 * r.z + 0.025 * flow) * (0.94 + 0.06 * round_edge);
	glaze -= vec3(0.048, 0.026, 0.014) * pool;
	s.col = mix(vec3(0.70, 0.68, 0.64) * (1.0 + 0.10 * grout), glaze, body);
	s.rough = mix(0.92, 0.09 + 0.05 * q.z + 0.05 * sat(fbm(uv, ivec2(12, 6), 4, 15)), body);
	s.ao = mix(0.75, 1.0, body);
	s.mask = body;
	return s;
}
