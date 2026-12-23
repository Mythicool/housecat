// Plain fired clay tiles, 15 cm, matt, warm gray. The tint decides the colour.
#define TILE vec2(1.2, 1.2)
#define PX ivec2(1024, 1024)
#define GAIN 3.0
Surf surface(vec2 uv) {
	vec2 g = uv * 8.0;
	ivec2 id = ivec2(floor(g));
	vec2 f = (fract(g) - 0.5) * 0.15;
	vec3 r = rnd3(id, 3), q = rnd3(id, 4);
	vec2 d = 0.075 - abs(f);
	float e = min(d.x, d.y) - 0.0016 - 0.0004 * gnoise(uv * 90.0, ivec2(90), 5);
	float body = smoothstep(0.0, 0.0018, e);
	float cloud = fbm(uv + r.xy, ivec2(8, 8), 4, 21);
	float grain = fbm(uv, ivec2(240, 240), 2, 27);
	Surf s;
	s.h = body * (0.9 * (1.0 - pow(1.0 - sat(e / 0.004), 2.0)) + 0.03 * grain + 0.08 * cloud + dot(q.xy - 0.5, f) * 12.0) + (1.0 - body) * 0.1 * grain;
	s.col = mix(vec3(0.56, 0.54, 0.50) * (1.0 + 0.1 * grain), vec3(0.80, 0.785, 0.755) * (0.90 + 0.15 * r.z) * (1.0 + 0.05 * cloud + 0.03 * grain), body);
	s.rough = mix(0.95, 0.42 + 0.12 * cloud + 0.08 * q.z, body);
	s.ao = mix(0.8, 1.0, body);
	s.mask = body;
	return s;
}
