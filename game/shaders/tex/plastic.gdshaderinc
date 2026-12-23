// Moulded plastic with a fine matt skin.
#define TILE vec2(0.3, 0.3)
#define GAIN 6.0
Surf surface(vec2 uv) {
	float skin = fbmg(uv, ivec2(260, 260), 2, 0.6, 3);
	float hair = lines(uv, ivec2(14, 14), 2.0, 0.012, 0.0, 1.57, 0.4, 9);
	float cloud = fbm(uv, ivec2(4, 4), 4, 5);
	Surf s;
	s.h = 0.008 * skin - 0.004 * hair;
	s.col = vec3(0.90) * (1.0 + 0.015 * cloud);
	s.rough = 0.42 + 0.05 * skin + 0.05 * cloud + 0.10 * hair;
	s.ao = 1.0; s.mask = 0.0;
	return s;
}
