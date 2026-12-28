// GLSL for TexBaker, see close.gd. Stocking stitch so near that a cat could put its paw between two threads: 8 by 10 stitches, each half of a V is a yarn of three plies with its fibres.
// Red: undyed wool. Green and blue: direction back to the centre of the stitch that crosses on top. Alpha: height for parallax.
#define TILE vec2(0.64, 0.64)
#define PX ivec2(1024, 1024)
#define GAIN 1.4
#define SAMPLES 2
Surf surface(vec2 uv) {
	vec2 grid = uv * vec2(8.0, 10.0);
	vec2 g = grid + 0.095 * vec2(fbm(uv, ivec2(6), 3, 71), fbm(uv + 0.4, ivec2(6), 3, 72));
	vec2 owner = floor(g) + 0.5;
	float col = floor(g.x), best = -9.0, along = 0.0, across = 0.0, tone = 0.0;
	for (int k = ZERO; k < 2; k++) for (int c = ZERO - 1; c <= 1; c++) for (int j = ZERO - 1; j <= 1; j++) {
		float sgn = k == 0 ? -1.0 : 1.0;
		ivec2 id = wrap(ivec2(int(col) + c, int(floor(g.y)) + j), ivec2(8, 10));
		vec3 r = rnd3(id, 5 + k);
		vec2 center = floor(g) + vec2(c, j) + 0.5;
		vec2 q = g - center - vec2(sgn * 0.25, (r.x - 0.5) * 0.10);
		q.x += sgn * (q.y * 0.30 - 0.02 + 0.085 * q.y * q.y);
		vec2 e = vec2(q.x / (0.275 + 0.02 * r.y), q.y / 0.88);
		float d = dot(e, e);
		float h = sqrt(max(1.0 - d, 0.0)) * 2.3 - 0.55 * q.y;
		if (d < 1.0 && h > best) { best = h; along = q.y; across = sgn * q.x; tone = r.z; owner = center; }
	}
	bool yarn = best > -8.0;
	float twist = along * 1.9 + across * 2.9 + tone;
	float ply = abs(fract(twist) - 0.5) * 2.0;                                       // 1 = in the groove between two plies
	float fibre = fbmg(vec2(uv.x + uv.y * 0.25, uv.y * 0.6), ivec2(150, 60), 4, 0.75, 9);
	float hair = lines(uv, ivec2(12), 2.4, 0.010, 0.8, 3.14, 0.75, 13);
	hair = max(hair, 0.7 * lines(uv + 0.31, ivec2(29), 2.2, 0.020, 1.4, 3.14, 0.75, 17));
	float body = yarn ? best : -1.2;
	float up = smoothstep(-0.9, 1.9, body);
	Surf s;
	s.h = 6.0 * body - (yarn ? 3.2 * pow(ply, 3.0) : 0.0) + 1.1 * fibre + 1.6 * hair;
	float lum = mix(0.34, 0.94, up) * (yarn ? 1.0 - 0.24 * pow(ply, 3.0) : 0.8) * (0.93 + 0.12 * tone) * (1.0 + 0.20 * fibre);
	s.col = vec3(sat(lum + 0.16 * hair), 0.5 + 0.5 * (owner - grid));
	s.rough = 1.0;
	s.ao = 0.30 + 0.70 * up;
	s.mask = up;
	return s;
}
