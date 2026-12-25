shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The pictures on the walls, painted stroke by stroke. COLOR.r * 255 / 8: number of the picture, COLOR.g * 2.55, COLOR.b * 2.55: width and height in metres. UV: metres from the upper left corner.
// 0 winter field, 1 shapes, 2 portrait of a cat, 3 pressed fern, 4 sea with a sail, 5 robin on a branch
#include "res://shaders/house/gi.gdshaderinc"
varying flat int art;
varying flat vec2 size;

void vertex() {
	art = int(COLOR.r * 255.0 / 8.0 + 0.5);
	size = COLOR.gb * 2.55;
}

vec2 hash(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = p - i, u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i).x, hash(i + vec2(1, 0)).x, u.x), mix(hash(i + vec2(0, 1)).x, hash(i + vec2(1, 1)).x, u.x), u.y);
}
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.1 + 3.0) * 0.28 + noise(p * 4.3 + 7.0) * 0.17; }
float egg(vec2 p, vec2 c, vec2 r) { return (length((p - c) / r) - 1.0) * min(r.x, r.y); }
float line(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 d = b - a;
	float t = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0);
	return length(p - a - d * t) - mix(ra, rb, t);
}
float on(float d) { return smoothstep(0.004, -0.004, d); }

vec2 birch(float w, float f) {
	float x = w * (0.09 + 0.045 * f + 0.11 * step(3.0, f) + 0.30 * step(4.0, f));
	return vec2(x + 0.03 * sin(f * 9.0), 0.10 + 0.03 * f);
}

// p: 0..1 in the height, x runs to the width over the height, y goes up
vec3 scene(vec2 p, float w) {
	if (art == 0) {
		vec3 c = mix(vec3(0.93, 0.72, 0.52), vec3(0.50, 0.60, 0.70), smoothstep(0.42, 1.0, p.y + 0.10 * fbm(p * 3.0)));
		c = mix(c, vec3(0.97, 0.88, 0.70), smoothstep(0.20, 0.0, length((p - vec2(w * 0.68, 0.50)) * vec2(0.7, 1.0))));
		float h = 0.45 + 0.05 * noise(vec2(p.x * 3.0, 1.0)) + 0.03 * noise(vec2(p.x * 22.0, 4.0));
		c = mix(c, vec3(0.42, 0.45, 0.52), step(p.y, h));
		h = 0.38 + 0.05 * sin(p.x * 3.1 + 0.6);
		c = mix(c, mix(vec3(0.80, 0.82, 0.88), vec3(0.95, 0.85, 0.76), noise(p * vec2(4.0, 14.0))), step(p.y, h));
		h = 0.20 + 0.08 * sin(p.x * 2.0 + 2.0);
		c = mix(c, mix(vec3(0.62, 0.68, 0.80), vec3(0.93, 0.92, 0.93), noise(p * vec2(5.0, 18.0) + 9.0)), step(p.y, h));
		// Long blue shadows cross the drifts. Paint the trunks from back to
		// front so the branches of the nearest birch break the distant ones.
		if (p.y < 0.29) {
			for (int i = 5; i >= 0; i--) {
				vec2 foot = birch(w, float(i));
				float d = line(p, foot, foot + vec2((foot.x - w * 0.68) * 0.50, -0.32), 0.012, 0.037);
				c = mix(c, vec3(0.39, 0.45, 0.59), 0.49 * (1.0 - smoothstep(-0.006, 0.009, d)));
			}
		}
		for (int i = 5; i >= 0; i--) {
			float f = float(i);
			vec2 foot = birch(w, f), top = vec2(foot.x + 0.033 * sin(f * 3.0), 1.1);
			if (abs(p.x - foot.x) > 0.26) { continue; }
			vec2 fork = mix(foot, top, 0.44 + 0.22 * fract(f * 0.61));
			float side = (i % 2 == 0) ? -1.0 : 1.0;
			vec2 elbow = fork + vec2(side * 0.065, 0.087 + 0.04 * sin(f * 8.0));
			float arm = line(p, fork, elbow, 0.008, 0.004);
			arm = min(arm, line(p, elbow, elbow + vec2(side * 0.145, 0.106), 0.004, 0.0005));
			arm = min(arm, line(p, elbow, elbow + vec2(side * 0.036, 0.174), 0.003, 0.0006));
			c = mix(c, vec3(0.24, 0.21, 0.22), on(arm));
			float d = line(p, foot, top, 0.016 - 0.0012 * f, 0.009);
			vec3 bark = mix(vec3(0.92, 0.89, 0.84), vec3(0.16, 0.14, 0.15), step(0.70, noise(vec2(p.x * 40.0, p.y * 34.0 + f * 5.0))));
			float center = mix(foot.x, top.x, (p.y - foot.y) / (top.y - foot.y));
			c = mix(c, bark * mix(0.72, 1.05, smoothstep(-0.012, 0.012, p.x - center)), on(d));
		}
		return c;
	}
	if (art == 1) {
		vec3 c = vec3(0.90, 0.86, 0.77);
		c = mix(c, vec3(0.80, 0.55, 0.22), on(egg(p, vec2(w * 0.36, 0.62), vec2(0.27, 0.25))));
		c = mix(c, vec3(0.36, 0.44, 0.36), on(egg(p, vec2(w * 0.63, 0.40), vec2(0.20, 0.31))));
		c = mix(c, vec3(0.70, 0.31, 0.20), on(egg(p, vec2(w * 0.33, 0.27), vec2(0.17, 0.13))));
		c = mix(c, vec3(0.15, 0.17, 0.20), on(abs(egg(p, vec2(w * 0.55, 0.64), vec2(0.21, 0.23))) - 0.007));
		c = mix(c, vec3(0.15, 0.17, 0.20), on(line(p, vec2(w * 0.18, 0.12), vec2(w * 0.80, 0.86), 0.005, 0.005)));
		c = mix(c, vec3(0.92, 0.89, 0.82), on(egg(p, vec2(w * 0.68, 0.70), vec2(0.055, 0.055))));
		return c;
	}
	if (art == 2) {
		vec3 c = mix(vec3(0.24, 0.17, 0.11), vec3(0.50, 0.36, 0.17), smoothstep(0.75, 0.1, length(p - vec2(w * 0.5, 0.62))));
		vec2 q = p - vec2(w * 0.5, 0.0);
		vec3 fur = mix(vec3(0.38, 0.41, 0.46), vec3(0.62, 0.65, 0.69), smoothstep(-0.3, 0.25, -q.x + 0.3 * noise(p * 26.0) - 0.1));
		// Velvet, a pair of turned lapels and gold buttons under the ruff.
		vec2 coat = vec2(abs(q.x), q.y);
		vec3 red = mix(vec3(0.57, 0.14, 0.10), vec3(0.25, 0.04, 0.05), smoothstep(-0.21, 0.31, q.x));
		c = mix(c, red, on(egg(q, vec2(0.0, -0.02), vec2(0.36, 0.40))));
		float lapel = line(coat, vec2(0.175, 0.279), vec2(0.0, 0.036), 0.025, 0.006);
		c = mix(c, red * 0.62, on(lapel));
		c = mix(c, vec3(0.88, 0.65, 0.30), on(abs(lapel) - 0.002));
		float button = length(vec2(coat.x - 0.149, mod(coat.y + 0.014, 0.082) - 0.041));
		c = mix(c, vec3(0.91, 0.72, 0.37) * (1.0 - 26.0 * button), on(button - 0.013) * step(q.y, 0.22));
		c = mix(c, vec3(0.90, 0.87, 0.80), on(egg(q, vec2(0.0, 0.34), vec2(0.185, 0.075))));
		for (int s = -1; s <= 1; s += 2) {
			vec2 e = vec2(q.x * float(s), q.y);
			c = mix(c, fur * 0.92, on(max(dot(e - vec2(0.11, 0.83), vec2(-0.80, 0.60)) - 0.075, max(dot(e - vec2(0.11, 0.83), vec2(0.97, 0.22)) - 0.075, -(e.y - 0.70)))));
			c = mix(c, vec3(0.72, 0.52, 0.49), on(max(dot(e - vec2(0.115, 0.81), vec2(-0.80, 0.60)) - 0.040, max(dot(e - vec2(0.115, 0.81), vec2(0.97, 0.22)) - 0.040, -(e.y - 0.74)))));
		}
		c = mix(c, fur, on(egg(q, vec2(0.0, 0.60), vec2(0.215, 0.195))));
		float stripes = line(coat, vec2(0.004, 0.779), vec2(0.002, 0.69), 0.014, 0.003);
		stripes = min(stripes, line(coat, vec2(0.072, 0.770), vec2(0.038, 0.702), 0.011, 0.002));
		stripes = min(stripes, line(coat, vec2(0.20, 0.58), vec2(0.145, 0.56), 0.010, 0.002));
		c = mix(c, fur * 0.68, on(stripes));
		c = mix(c, vec3(0.80, 0.80, 0.80), on(min(egg(vec2(abs(q.x), q.y), vec2(0.045, 0.515), vec2(0.062, 0.048)), egg(q, vec2(0.0, 0.48), vec2(0.05, 0.035)))));
		vec2 e = vec2(abs(q.x), q.y);
		c = mix(c, vec3(0.10, 0.09, 0.08), on(egg(e, vec2(0.092, 0.620), vec2(0.048, 0.044))));
		c = mix(c, vec3(0.74, 0.66, 0.22), on(egg(e, vec2(0.092, 0.618), vec2(0.040, 0.036))));
		c = mix(c, vec3(0.04), on(egg(e, vec2(0.092, 0.618), vec2(0.012, 0.031))));
		c = mix(c, vec3(1.0), on(egg(q - vec2(0.0), vec2(sign(q.x) * 0.092 + 0.013, 0.632), vec2(0.008, 0.008))));
		c = mix(c, vec3(0.72, 0.40, 0.38), on(egg(q, vec2(0.0, 0.550), vec2(0.024, 0.015))));
		float smile = line(e, vec2(0.0, 0.538), vec2(0.0, 0.506), 0.0028, 0.002);
		smile = min(smile, line(e, vec2(0.0, 0.506), vec2(0.027, 0.493), 0.002, 0.0007));
		c = mix(c, vec3(0.18, 0.13, 0.12), on(smile));
		for (int i = 0; i < 3; i++) c = mix(c, vec3(0.93), on(line(e, vec2(0.07, 0.520 - 0.013 * float(i)), vec2(0.27, 0.555 - 0.045 * float(i)), 0.0018, 0.0008)) * 0.8);
		return c;
	}
	if (art == 3) {
		vec3 c = vec3(0.93, 0.90, 0.82) * (0.96 + 0.06 * fbm(p * 7.0));
		vec2 q = p - vec2(w * 0.5 + 0.05 * sin(p.y * 3.0), 0.0);
		vec3 green = mix(vec3(0.17, 0.25, 0.13), vec3(0.34, 0.38, 0.20), noise(p * 30.0));
		float d = max(abs(q.x) - 0.005, abs(p.y - 0.48) - 0.40);
		float f = (p.y - 0.17) * 22.0;
		float n = clamp(floor(f + 0.5), 0.0, 15.0);
		float y = 0.17 + n / 22.0;
		float long_ = 0.25 * sin(3.1416 * pow(1.0 - n / 17.0, 0.8)) + 0.02;
		vec2 a = vec2(abs(q.x), p.y - y);
		float t = clamp(a.x / long_, 0.0, 1.0);
		float leaf = abs(a.y - 0.24 * a.x - 0.02 * t) - 0.019 * sqrt(max(1.0 - t, 0.0)) * smoothstep(0.0, 0.1, t + 0.05);
		d = min(d, max(leaf, a.x - long_));
		return mix(c, green, on(d) * 0.93);
	}
	if (art == 4) {
		vec3 c = mix(vec3(0.88, 0.84, 0.74), vec3(0.42, 0.56, 0.66), smoothstep(0.45, 1.0, p.y + 0.16 * fbm(p * vec2(3.0, 7.0))));
		float wave = noise(vec2(p.x * 9.0, p.y * 46.0)) * 0.6 + noise(vec2(p.x * 21.0, p.y * 90.0)) * 0.4;
		vec3 sea = mix(vec3(0.07, 0.21, 0.28), vec3(0.24, 0.45, 0.48), wave);
		sea = mix(sea, vec3(0.90, 0.88, 0.80), step(0.74, wave) * smoothstep(0.42, 0.0, p.y) * 0.8);
		c = mix(c, sea, step(p.y, 0.44));
		vec2 q = p - vec2(w * 0.63, 0.45);
		c = mix(c, vec3(0.93, 0.90, 0.82), on(max(dot(q, vec2(0.93, 0.36)) - 0.085, max(-q.x + 0.004, -q.y + 0.018))));
		c = mix(c, vec3(0.80, 0.42, 0.26), on(max(dot(q * vec2(-1.0, 1.0), vec2(0.90, 0.44)) - 0.070, max(q.x + 0.004, -q.y + 0.022))));
		c = mix(c, vec3(0.18, 0.11, 0.08), on(max(egg(q, vec2(0.0, 0.020), vec2(0.10, 0.032)), q.y - 0.012)));
		return c;
	}
	vec3 c = mix(vec3(0.78, 0.82, 0.80), vec3(0.93, 0.91, 0.85), p.y + 0.2 * fbm(p * 4.0));
	c = mix(c, vec3(0.27, 0.20, 0.16), on(line(p, vec2(-0.05, 0.26), vec2(w * 0.6, 0.32), 0.022, 0.016)));
	c = mix(c, vec3(0.27, 0.20, 0.16), on(line(p, vec2(w * 0.6, 0.32), vec2(w * 1.1, 0.46), 0.016, 0.008)));
	c = mix(c, vec3(0.96), on(egg(p, vec2(w * 0.3, 0.292), vec2(0.20, 0.016))));
	vec2 q = p - vec2(w * 0.52, 0.52);
	c = mix(c, vec3(0.36, 0.29, 0.22), on(min(egg(q, vec2(0.03, 0.0), vec2(0.20, 0.175)), line(q, vec2(0.14, -0.02), vec2(0.34, -0.12), 0.05, 0.022))));
	c = mix(c, vec3(0.90, 0.87, 0.80), on(egg(q, vec2(-0.02, -0.09), vec2(0.13, 0.085))));
	c = mix(c, vec3(0.80, 0.30, 0.10), on(egg(q, vec2(-0.075, 0.035), vec2(0.105, 0.120))));
	c = mix(c, vec3(0.33, 0.27, 0.21), on(egg(q, vec2(-0.03, 0.145), vec2(0.095, 0.060))));
	c = mix(c, vec3(0.05), on(egg(q, vec2(-0.080, 0.110), vec2(0.014, 0.014))));
	c = mix(c, vec3(0.15, 0.12, 0.10), on(line(q, vec2(-0.150, 0.085), vec2(-0.200, 0.075), 0.012, 0.002)));
	for (int i = 0; i < 2; i++) c = mix(c, vec3(0.25, 0.16, 0.10), on(line(q, vec2(0.0 + 0.05 * float(i), -0.16), vec2(-0.01 + 0.05 * float(i), -0.215), 0.005, 0.004)));
	return c;
}

void fragment() {
	vec2 p = vec2(UV.x, size.y - UV.y) / size.y;
	float w = size.x / size.y;
	bool print = art == 3 || art == 1;
	// strokes: every short stroke has one colour, taken from the scene at its middle. Two layers, the second one is finer
	vec3 c = scene(p + (print ? 0.0015 : 0.004) * (vec2(noise(p * 90.0), noise(p * 90.0 + 40.0)) - 0.5), w);
	float relief = 0.0;
	float px = fwidth(p.y);
	if (!print && px < 0.02) {
		for (int l = 0; l < 2; l++) {
			float k = l == 0 ? 34.0 : 62.0;
			float turn = 0.5 + 1.1 * noise(p * 3.0 + float(l) * 5.0);
			mat2 r = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
			vec2 q = r * p * vec2(k * 0.42, k);
			vec2 i = floor(q);
			vec2 j = hash(i + float(l) * 17.0);
			vec2 f = q - i - 0.5 - (j - 0.5) * 0.3;
			float m = smoothstep(0.52, 0.40, abs(f.x)) * smoothstep(0.52, 0.36, abs(f.y));
			vec2 mid = transpose(r) * ((i + 0.5) / vec2(k * 0.42, k));
			vec3 s = scene(mid, w) * (0.90 + 0.20 * j.y);
			float near = 1.0 - smoothstep(0.08, 0.34, length(s - c));               // strokes do not smear over sharp borders
			c = mix(c, s, m * near * (l == 0 ? 0.85 : 0.6) * step(0.15, j.x));
			relief += m * near * (0.5 + 0.5 * sin(q.y * 40.0 + j.x * 9.0));
		}
	}
	c = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
	ALBEDO = c * 0.92;
	ROUGHNESS = print ? 0.85 : 0.42;
	SPECULAR = print ? 0.25 : 0.4;
	vec2 g = vec2(dFdx(relief), dFdy(relief)) * smoothstep(0.012, 0.002, px);
	NORMAL = normalize(NORMAL + (TANGENT * g.x - BINORMAL * g.y) * 0.25);
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec4 irr, rad;
		gi_all(wp, wn, wn, normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), ROUGHNESS, irr, rad);
		IRRADIANCE = irr;
		RADIANCE = rad;
	}
}
