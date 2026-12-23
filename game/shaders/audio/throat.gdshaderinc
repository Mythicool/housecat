// Voices of cats, people, birds and hinges: a row of glottis pulses and breath under formants that move. One run makes a whole layer.
// head: [seed, samples, place / 64, keys, first key, glide of the pitch, glide of the mouth, jitter, shimmer, vibrato Hz, vibrato, drift, trill Hz, width 1..4, f5, w5, f6, w6,
//        nose Hz, nose hole Hz, whistle, breath from Hz, dark Hz, bright Hz, open time tense, open time soft, leak, rumble Hz]
// key: [time, pitch, voice, breath, tense, f1, f2, f3, f4, rough, hiss, hiss Hz, hiss width, nose, trill, wide, gain]
layout(local_size_x = 32) in;

vec3 pole(float f, float bw) {
	float r = exp(-PI * bw / SR);
	float b = 2.0 * r * cos(TAU * min(f, 20500.0) / SR), c = -r * r;
	return vec3(1.0 - b - c, b, c);
}
float res(inout vec2 z, vec3 c, float x) {
	float y = c.x * x + c.y * z.x + c.z * z.y;
	z = vec2(y, z.x);
	return y;
}
vec4 four(int k0, int k1, int o, float x) {
	return mix(vec4(d[k0 + o], d[k0 + o + 1], d[k0 + o + 2], d[k0 + o + 3]), vec4(d[k1 + o], d[k1 + o + 1], d[k1 + o + 2], d[k1 + o + 3]), x);
}

void main() {
	int id = int(gl_GlobalInvocationID.x);
	if (id >= pc.count) return;
	int h = int(d[pc.jobs + id]);
	float s0 = d[h];
	seed_ = uint(s0) * 7919u + 29u;
	int n = int(d[h + 1]), at = int(d[h + 2]) * 64, keys = int(d[h + 3]), kp = int(d[h + 4]);
	float block = float(BLOCK) / SR;
	float g_pitch = 1.0 - exp(-block / max(d[h + 5], 0.0004)), g_mouth = 1.0 - exp(-block / max(d[h + 6], 0.0004)), g_amp = 1.0 - exp(-block / 0.0022);
	float jitter = d[h + 7], shimmer = d[h + 8], vib_hz = d[h + 9], vib = d[h + 10], drift = d[h + 11], trill_hz = d[h + 12];
	vec4 bw = vec4(d[h + 13], d[h + 14], d[h + 15], d[h + 16]);
	vec3 c5 = pole(d[h + 17], d[h + 18]), c6 = pole(d[h + 19], d[h + 20]);
	float nose = d[h + 21], hole = d[h + 22], whistle = d[h + 23];
	float hp = 1.0 - exp(-TAU * d[h + 24] / SR);
	float dark = d[h + 25], bright = d[h + 26], oq_tense = d[h + 27], oq_soft = d[h + 28], leak = d[h + 29];
	vec3 cn = pole(nose, 110.0);
	float kr = tan(PI * d[h + 30] / SR), ar = 1.0 / (1.0 + kr * (kr + 1.4142));
	vec2 zr = vec2(0);
	vec4 a = vec4(0), m = vec4(0), r = vec4(0), q = vec4(0);         // pitch voice breath tense | mouth | rough hiss hissHz hissWidth | nose trill wide gain
	vec3 c1, c2, c3, c4, n1, n2, n3, n4, cz = vec3(1, 0, 0), nz;
	vec2 z1 = vec2(0), z2 = vec2(0), z3 = vec2(0), z4 = vec2(0), z5 = vec2(0), z6 = vec2(0), zn = vec2(0), zz = vec2(0), zh = vec2(0);
	float ph = 0.0, cyc = 1.0, loud = 1.0, odd = 0.0, t1 = 0.0, t2 = 0.0, low = 0.0, drag = 0.0, open = 1.0, tph = 0.5, deep = 1.0;
	int seg = 0;
	[[dont_unroll]] for (int b = 0; b < n; b += BLOCK) {
		float t = float(b + BLOCK) / SR;
		while (seg < keys - 2 && t > d[kp + (seg + 1) * 17]) seg++;
		int k0 = kp + seg * 17, k1 = keys > 1 ? k0 + 17 : k0;
		float x = clamp((t - d[k0]) / max(d[k1] - d[k0], 1e-5), 0.0, 1.0);
		vec4 a1 = four(k0, k1, 1, x), m1 = four(k0, k1, 5, x), r1 = four(k0, k1, 9, x), q1 = four(k0, k1, 13, x);
		vec4 a0 = a, r0 = r, q0 = q;
		if (b == 0) {
			a = a1; m = m1; r = r1; q = q1;
			a.yz = vec2(0);
			r.y = 0.0;
			a0 = a; r0 = r; q0 = q;
		}
		a += (a1 - a) * vec4(g_pitch, g_amp, g_amp, g_mouth);
		m += (m1 - m) * g_mouth;
		r += (r1 - r) * vec4(g_mouth, g_amp, g_mouth, g_mouth);
		q += (q1 - q) * vec4(g_mouth, g_mouth, g_mouth, g_amp);
		// a living throat never holds still
		float sway = 1.0 + drift * (wander(t * 5.3, s0 + 1.0) + 0.6 * wander(t * 14.0, s0 + 2.0) + 0.45 * wander(t * 43.0, s0 + 3.0)) + vib * sin(TAU * fract(vib_hz * t + 0.13));
		float fit = clamp(0.62 + 0.75 * wander(t * 7.7, s0 + 4.0), 0.0, 1.3);          // roughness comes and goes in fits
		float turn = trill_hz * (1.0 + 0.16 * wander(t * 4.1, s0 + 12.0)) / SR;
		vec4 f = m * (1.0 + drift * 0.8 * vec4(wander(t * 6.1, s0 + 5.0), wander(t * 7.3, s0 + 6.0), wander(t * 5.7, s0 + 7.0), wander(t * 6.7, s0 + 8.0)));
		n1 = pole(f.x, bw.x * q.z); n2 = pole(f.y, bw.y * q.z); n3 = pole(f.z, bw.z * q.z); n4 = pole(f.w, bw.w * q.z);
		nz = pole(mix(nose, hole, q.x), 110.0);
		if (b == 0) { c1 = n1; c2 = n2; c3 = n3; c4 = n4; cz = nz; }
		float tilt = dark * pow(bright / dark, clamp(a.w, 0.0, 1.0));
		float e1 = 1.0 - exp(-TAU * tilt / SR), e2 = 1.0 - exp(-TAU * min(tilt * 2.6, 20000.0) / SR);
		float oq = mix(oq_soft, oq_tense, clamp(a.w, 0.0, 1.0));
		float gh = tan(PI * clamp(r.z, 60.0, 19000.0) / SR), kh = clamp(r.w / max(r.z, 60.0), 0.03, 2.0);
		float ah = 1.0 / (1.0 + gh * (gh + kh));
		int most = min(BLOCK, n - b);
		[[dont_unroll]] for (int i = 0; i < most; i++) {
			float k = float(i + 1) / float(BLOCK);
			float inc = mix(a0.x, a.x, k) * sway * cyc / SR;
			float rough = mix(r0.x, r.x, k) * fit;
			ph += inc;
			if (ph >= 1.0) {
				ph -= 1.0;
				odd = 1.0 - odd;
				float u = rnd() * 2.0 - 1.0, v = rnd() * 2.0 - 1.0;
				drag = 0.6 * drag + 0.4 * v;
				cyc = 1.0 + (jitter + rough * 0.05) * (0.6 * u + drag) + rough * 0.05 * (odd * 2.0 - 1.0);
				loud = 1.0 - (shimmer + rough * 0.3) * rnd() - rough * 0.42 * odd;
				open = 1.0 + 0.10 * (rnd() - 0.5) + rough * 0.25 * (rnd() - 0.5);
			}
			float noise = rnd() * 2.0 - 1.0;
			float oqn = min(oq * open, 0.97);
			float o = ph / oqn;
			float g = o < 1.0 ? o * (2.0 - 3.0 * o) : 0.0;                  // slope of the flow through the glottis, closes with a snap at o = 1
			float flow = o < 1.0 ? 6.75 * o * o * (1.0 - o) : 0.0;
			float e = (ph - oqn) / max(inc, 1e-6);
			if (abs(e) < 1.0) g += e >= 0.0 ? -0.5 * (1.0 - e) * (1.0 - e) : 0.5 * (1.0 + e) * (1.0 + e);   // rounds the snap, so nothing folds back from above the hearing range
			t1 += e1 * (g * loud - t1);
			t2 += e2 * (t1 - t2);
			low += hp * (noise - low);
			float src = t2 * mix(a0.y, a.y, k) + (noise - low) * 0.45 * mix(a0.z, a.z, k) * (0.3 + 0.7 * flow);
			c1 += (n1 - c1) / float(BLOCK - i); c2 += (n2 - c2) / float(BLOCK - i); c3 += (n3 - c3) / float(BLOCK - i); c4 += (n4 - c4) / float(BLOCK - i);
			cz += (nz - cz) / float(BLOCK - i);
			// the nose: one tone more and one tone less. They cancel while the nose is closed
			float y = res(zn, cn, src);
			float hollow = (y - cz.y * zz.x - cz.z * zz.y) / cz.x;
			zz = vec2(y, zz.x);
			y = res(z1, c1, hollow);
			z1 *= 1.0 - leak * flow;                                        // while the glottis is open, the lowest tone loses its strength into the lungs
			y = res(z2, c2, y);
			y = res(z3, c3, y);
			y = res(z4, c4, y);
			y = res(z5, c5, y);
			y = res(z6, c6, y);
			// hiss between tongue and teeth
			float v3 = noise - zh.y, v1 = ah * zh.x + gh * ah * v3, v2 = zh.y + gh * ah * zh.x + gh * gh * ah * v3;
			zh = vec2(2.0 * v1 - zh.x, 2.0 * v2 - zh.y);
			y += mix(r0.y, r.y, k) * v1 * kh * (0.8 + 0.4 * flow);
			if (whistle > 0.0) y = mix(y, sin(TAU * ph) * mix(a0.y, a.y, k) * loud, whistle);
			tph += turn;
			if (tph >= 1.0) { tph -= 1.0; deep = 1.0 - 0.3 * rnd(); }
			float tr = 1.0 - mix(q0.y, q.y, k) * deep * (0.5 + 0.5 * cos(TAU * tph));
			y *= tr * mix(q0.w, q.w, k);
			float r3 = y - zr.y, r1 = ar * zr.x + kr * ar * r3, r2 = zr.y + kr * ar * zr.x + kr * kr * ar * r3;       // nothing below the rumble
			zr = vec2(2.0 * r1 - zr.x, 2.0 * r2 - zr.y);
			w[at + b + i] = y - 1.4142 * r1 - r2;
		}
	}
}
