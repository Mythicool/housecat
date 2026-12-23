// Stocking stitch: columns of V shaped loops of twisted wool. One stitch is 1 cm wide. Ask for scale 2.5 for a chunky blanket, 0.4 for a sweater.
#define TILE vec2(0.16, 0.16)
#define GAIN 0.6
Surf surface(vec2 uv) {
	vec2 g = uv * vec2(16.0, 20.0);
	Surf s; s.h = -3.0; s.col = vec3(0.35); s.rough = 0.95; s.ao = 1.0; s.mask = 0.0;
	float col = floor(g.x);
	float best = -9.0, tw = 0.0, tone = 0.0, core = 0.0;
	for (int k = ZERO; k < 2; k++) for (int j = ZERO - 1; j <= 1; j++) {
		// each half of the V is a leaning drop of yarn
		float sgn = k == 0 ? -1.0 : 1.0;
		ivec2 id = wrap(ivec2(int(col), int(floor(g.y)) + j), ivec2(16, 20));
		vec3 r = rnd3(id, 5 + k);
		vec2 c = vec2(col + 0.5 + sgn * 0.25, floor(g.y) + float(j) + 0.5 + (r.x - 0.5) * 0.10);
		vec2 q = g - c;
		q.x += sgn * q.y * 0.30 - sgn * 0.02;
		vec2 e = vec2(q.x / (0.265 + 0.02 * r.y), q.y / 0.86);
		float d = dot(e, e);
		float h = sqrt(max(1.0 - d, 0.0)) * 2.3 - 0.55 * q.y * 1.0;
		if (d < 1.0 && h > best) { best = h; tw = (q.y * 1.7 + sgn * q.x * 2.2); tone = r.z; core = 1.0 - d; }
	}
	float ply = abs(fract(tw * 1.15) - 0.5) * 2.0;
	float fuzz = fbmg(uv, ivec2(120, 120), 3, 0.8, 9);
	float hair = lines(uv, ivec2(26, 26), 1.8, 0.03, 0.8, 1.6, 0.7, 13);
	if (best > -8.0) { s.h = best - 0.40 * pow(ply, 3.0) + 0.12 * fuzz; }
	s.h += 0.25 * hair;
	float up = best > -8.0 ? smoothstep(-0.8, 1.4, best) : 0.0;
	s.col = vec3(0.90, 0.88, 0.84) * (0.42 + 0.58 * up) * (0.94 + 0.08 * tone) * (1.0 - 0.13 * pow(ply, 3.0)) * (1.0 + 0.07 * fuzz) + 0.06 * hair;
	s.ao = 0.35 + 0.65 * up; s.mask = up;
	return s;
}
