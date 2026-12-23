// Black powder coat on iron: fine orange skin.
#define TILE vec2(0.3, 0.3)
#define GAIN 5.0
Surf surface(vec2 uv) {
	float skin = fbmg(uv, ivec2(170, 170), 2, 0.6, 3);
	float cloud = fbm(uv, ivec2(4, 4), 4, 5);
	Surf s;
	s.h = 0.020 * skin;
	s.col = vec3(0.135, 0.135, 0.14) * (1.0 + 0.10 * cloud);
	s.rough = 0.46 + 0.05 * skin + 0.06 * cloud;
	s.ao = 1.0; s.mask = 0.0;
	return s;
}
