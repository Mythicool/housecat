// The ends of thick wool yarn, seen from above, for the layers of the rug (living_rug.gdshader). The free mask (alpha) says how tall the wool is at this place, 0..1.
#define TILE vec2(0.18, 0.18)
#define PX ivec2(1024, 1024)
#define GAIN 0.5
Surf surface(vec2 uv) {
	vec2 w = uv + 0.010 * vec2(gnoise(uv * 13.0, ivec2(13), 1), gnoise(uv * 13.0, ivec2(13), 2)) + 0.0030 * vec2(gnoise(uv * 60.0, ivec2(60), 5), gnoise(uv * 60.0, ivec2(60), 6));
	Cell c = voronoi(w, ivec2(27, 27), 0.95, 3);                     // one tuft is 6 to 7 mm wide
	vec3 r = rnd3(c.id, 4);
	float twist = atan(c.to.y, c.to.x) + c.d1 * 5.0 + r.x * 6.0;     // the yarn opens like a small brush
	float ply = 0.5 + 0.5 * sin(twist * 3.0);
	Cell f = voronoi(uv + 0.0016 * vec2(gnoise(uv * 150.0, ivec2(150), 7), gnoise(uv * 150.0, ivec2(150), 8)), ivec2(190, 190), 1.0, 9);      // single fibres
	float fib = sat(1.0 - f.d1 * f.d1 * 1.7);
	float body = sat(1.0 - pow(c.d1 / 0.80, 2.6));
	float tall = (0.72 + 0.28 * r.y) * (0.50 + 0.50 * body) * (0.86 + 0.14 * ply) * (0.70 + 0.30 * fib);
	tall *= mix(0.72, 1.0, smoothstep(0.0, 0.16, c.edge));
	Surf s;
	s.h = tall * 9.0;
	s.col = vec3(0.90, 0.865, 0.79) * (0.90 + 0.13 * r.z) * (0.88 + 0.14 * fib) * (0.95 + 0.07 * ply);
	s.rough = 0.95;
	s.ao = 0.7 + 0.3 * body; s.mask = tall;
	return s;
}
