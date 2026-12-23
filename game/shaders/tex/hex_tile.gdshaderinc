// Small unglazed porcelain hexagons for the bath floor, white with dark dots in a regular pattern. 5 cm from side to side.
#define TILE vec2(0.8, 0.692820)
#define PX ivec2(1024, 1024)
#define GAIN 3.0
Surf surface(vec2 uv) {
	const float W = 0.05, R = 0.0433013;      // width of a tile, height of a row
	vec2 p = uv * TILE;
	ivec2 best = ivec2(0); vec2 to = vec2(0.0); float bd = 9.0;
	int row = int(floor(p.y / R));
	for (int j = ZERO - 1; j <= 1; j++) for (int i = ZERO - 1; i <= 1; i++) {
		int y = row + j;
		float ox = (y & 1) == 0 ? 0.0 : 0.5;
		int x = int(floor(p.x / W - ox + 0.5)) + i;
		vec2 c = vec2((float(x) + ox) * W, (float(y) + 0.5) * R);
		float d = dot(p - c, p - c);
		if (d < bd) { bd = d; to = p - c; best = ivec2(wrap(x, 16), wrap(y, 16)); }
	}
	vec2 a = abs(to);
	float e = W * 0.5 - max(a.x, a.x * 0.5 + a.y * 0.8660254);
	vec3 r = rnd3(best, 3), q = rnd3(best, 4);
	bool dark = (best.y % 4 == 0 && best.x % 4 == 0) || (best.y % 4 == 2 && best.x % 4 == 2);
	e -= 0.0011 + 0.0002 * gnoise(uv * vec2(120.0, 104.0), ivec2(120, 104), 7);
	float body = smoothstep(0.0, 0.0016, e);
	float grout = fbm(uv, ivec2(200, 170), 2, 9);
	float speck = smoothstep(0.35, 0.6, gnoise(uv * vec2(420.0, 360.0), ivec2(420, 360), 11));
	vec3 clay = dark ? vec3(0.115, 0.12, 0.13) * (0.85 + 0.4 * r.x) : vec3(0.88, 0.865, 0.83) * (0.94 + 0.09 * r.x);
	clay *= 1.0 - 0.05 * speck;
	float dirt = 0.5 + 0.5 * fbm(uv, ivec2(4, 4), 4, 17);
	Surf s;
	s.h = body * (0.9 * (1.0 - pow(1.0 - sat(e / 0.003), 2.0)) + dot(q.xy - 0.5, to) * 20.0) + (1.0 - body) * 0.10 * grout;
	s.col = mix(vec3(0.46, 0.44, 0.41) * (0.85 + 0.25 * dirt) * (1.0 + 0.12 * grout), clay, body);
	s.rough = mix(0.92, 0.30 + 0.10 * q.z + 0.08 * dirt, body);
	s.ao = mix(0.8, 1.0, body);
	s.mask = body;
	return s;
}
