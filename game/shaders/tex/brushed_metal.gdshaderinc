// Brushed steel: hair lines along u, a few deeper scratches, finger marks as clouds in the shine.
#define TILE vec2(0.8, 0.4)
#define GAIN 8.0
Surf surface(vec2 uv) {
	float hair = fbmg(uv, ivec2(5, 420), 2, 0.9, 3);
	float hair2 = gnoise(vec2(uv.x * 14.0, uv.y * 230.0), ivec2(14, 230), 8);
	float deep = lines(uv, ivec2(9, 24), 2.4, 0.03, 0.0, 0.07, 0.4, 13);
	float marks = fbm(uv, ivec2(5, 3), 5, 21);
	Surf s;
	s.h = 0.0022 * hair + 0.0015 * hair2 - 0.008 * deep;
	s.col = vec3(0.80, 0.795, 0.785) * (1.0 + 0.05 * hair + 0.02 * marks);
	s.rough = 0.30 + 0.07 * hair + 0.07 * marks + 0.06 * deep;
	s.ao = 1.0; s.mask = deep;
	return s;
}
