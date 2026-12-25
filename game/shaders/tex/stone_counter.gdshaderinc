// Dark polished soapstone for counters: nearly black, soft pale veins, tiny sparkling grains. Smooth as a mirror where nobody works.
#define TILE vec2(1.4, 1.4)
#define PX ivec2(2048, 2048)
#define GAIN 8.0
Surf surface(vec2 uv) {
	vec2 w = uv + 0.045 * vec2(fbm(uv, ivec2(3, 3), 4, 1), fbm(uv, ivec2(3, 3), 4, 2));
	float cloud = fbm(w, ivec2(4, 4), 6, 5);
	// Mineral seams follow a common fold. Integer shears keep the slab seamless.
	vec2 fold = vec2(w.x, w.y - w.x);
	float strata = fbm(fold, ivec2(2, 5), 5, 11);
	float flecks = gnoise(uv * 185.0, ivec2(185), 36);
	float band = abs(strata - 0.17 + 0.008 * flecks);
	float quartz = 1.0 - smoothstep(0.003, 0.021, band);
	float halo = 1.0 - smoothstep(0.01, 0.09, band);
	float fork = abs(strata - 0.17 + 0.095 * cloud);
	float branch = (1.0 - smoothstep(0.001, 0.009, fork)) * smoothstep(-0.14, 0.2, cloud);
	float vein = (0.64 * quartz + 0.18 * halo + 0.38 * branch)
			* smoothstep(-0.37, 0.28, cloud + 0.12 * flecks);
	Cell c = voronoi(uv, ivec2(420, 420), 1.0, 21);
	vec3 r = rnd3(c.id, 22);
	float speck = step(r.x, 0.30) * (1.0 - smoothstep(0.15, 0.45, c.d1));
	vec3 base = mix(vec3(0.135, 0.145, 0.150), vec3(0.205, 0.215, 0.215), 0.5 + 0.5 * cloud);
	base += vec3(0.34, 0.33, 0.30) * vein;
	base += speck * (r.y - 0.35) * 0.16 + 0.018 * flecks;
	// Fine scuffs catch a reflection before they show up in the stone itself.
	float scuff = lines(uv, ivec2(28), 1.9, 0.019, 0.22, 1.25, 0.36, 55);
	float polish = fbm(uv, ivec2(5, 5), 5, 41);
	Surf s;
	s.h = 0.0025 * fbm(uv, ivec2(40, 40), 2, 31) - 0.004 * speck * r.z
			- 0.014 * scuff + 0.009 * vein;
	s.col = base;
	s.rough = 0.12 + 0.085 * smoothstep(-0.35, 0.52, polish) + 0.07 * vein
			+ 0.05 * speck * r.y + 0.22 * scuff;
	s.ao = 1.0; s.mask = vein;
	return s;
}
