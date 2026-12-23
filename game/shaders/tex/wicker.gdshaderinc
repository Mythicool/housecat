// Basket weave: willow rods of 5 mm go over and under upright sticks.
#define TILE vec2(0.24, 0.12)
#define PX ivec2(1024, 512)
#define GAIN 0.4
Surf surface(vec2 uv) {
	vec2 g = uv * vec2(12.0, 24.0);
	g.y += 0.10 * gnoise(uv * vec2(6.0, 8.0), ivec2(6, 8), 1);
	ivec2 id = wrap(ivec2(floor(g)), ivec2(12, 24));
	vec2 f = fract(g) - 0.5;
	float over = ((id.x + id.y) & 1) == 0 ? 1.0 : -1.0;
	float prof = sqrt(max(1.0 - pow(f.y / 0.49, 2.0), 0.0));
	float rod = prof * 1.4 + over * cos(f.x * PI) * 1.5;
	float stick = sqrt(max(1.0 - pow(f.x / 0.20, 2.0), 0.0)) * 1.2 - 0.2;
	float grain = fbmg(uv, ivec2(24, 260), 3, 0.7, 5);
	bool top = rod > stick;
	float tone = top ? rnd1(id.y, 3) : rnd1(id.x, 4);
	Surf s;
	s.h = max(rod, stick) + 0.08 * grain;
	s.col = mix(vec3(0.66, 0.48, 0.29), vec3(0.50, 0.33, 0.18), tone) * (1.0 + 0.10 * grain) * (0.45 + 0.55 * smoothstep(-0.8, 1.8, max(rod, stick)));
	s.rough = 0.55 + 0.08 * grain;
	s.ao = 0.35 + 0.65 * smoothstep(-0.8, 1.6, max(rod, stick)); s.mask = top ? 1.0 : 0.0;
	return s;
}
