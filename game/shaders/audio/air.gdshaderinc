// Air, friction, grains and motors: noise, single grains or a row of pulses, through two filters and a small body that rings. One run makes one piece of a layer, sample after sample.
// Long layers are cut into pieces that are worked out side by side and melt into each other, everything that swells and glides follows the time of the whole layer.
// head: [seed, samples, place / 64, keys, first key, kind, burst, power, jitter, type a, damp a, type b, damp b, gust Hz, wobble, beat Hz, colour Hz, glide, tones, (Hz, fade, strength) x 8, click,
//        rumble Hz, start of this piece, run-up, fade in, fade out (samples)]
// key: [time, gain, filter a Hz, filter b Hz, rate, gust, beat, dry, body]
layout(local_size_x = 32) in;

vec3 mix_of(int type, float k) {
	if (type == 1) return vec3(0, 0, 1);          // lets the low part through
	if (type == 2) return vec3(0, k, 0);          // a band
	if (type == 3) return vec3(1, -k, -1);        // the high part
	if (type == 4) return vec3(1, -k, 0);         // all but a band
	return vec3(1, 0, 0);
}
vec3 svf(float f, float k) {
	float g = tan(PI * min(f, 20000.0) / SR);
	float a = 1.0 / (1.0 + g * (g + k));
	return vec3(a, g * a, g * g * a);
}
float run(inout vec2 z, vec3 c, vec3 m, float x) {
	float v3 = x - z.y;
	float v1 = c.x * z.x + c.y * v3;
	float v2 = z.y + c.y * z.x + c.z * v3;
	z = vec2(2.0 * v1 - z.x, 2.0 * v2 - z.y);
	return m.x * x + m.y * v1 + m.z * v2;
}

void tone(int p, out vec4 b1, out vec4 b2, out vec4 a) {
	vec4 f = vec4(d[p], d[p + 1], d[p + 2], d[p + 3]) * (TAU / SR);
	vec4 r = exp(-vec4(d[p + 8], d[p + 9], d[p + 10], d[p + 11]) / SR);
	b1 = 2.0 * r * cos(f);
	b2 = -r * r;
	a = vec4(d[p + 16], d[p + 17], d[p + 18], d[p + 19]) * sin(f);
}

void main() {
	int id = int(gl_GlobalInvocationID.x);
	if (id >= pc.count) return;
	int h = int(d[pc.jobs + id]);
	float s0 = d[h];
	seed_ = uint(s0) * 7919u + 17u;
	int n = int(d[h + 1]), at = int(d[h + 2]) * 64, keys = int(d[h + 3]), kp = int(d[h + 4]), kind = int(d[h + 5]);
	float burst = d[h + 6], power = d[h + 7], jitter = d[h + 8];
	float ka = d[h + 10], kb = d[h + 12], gust_hz = d[h + 13], wobble = d[h + 14], beat_hz = d[h + 15];
	vec3 ma = mix_of(int(d[h + 9]), ka), mb = mix_of(int(d[h + 11]), kb);
	float colour = d[h + 16] > 0.0 ? 1.0 - exp(-TAU * d[h + 16] / SR) : 1.0;
	float glide = 1.0 - exp(-float(BLOCK) / SR / max(d[h + 17], 0.0002));
	float fade = burst > 0.0 ? exp(-1.0 / (burst * SR)) : 0.0;
	bool has_body = d[h + 18] > 0.0;
	float click = d[h + 43];
	int start = int(d[h + 45]), before = int(d[h + 46]);
	float fade_in = d[h + 47], fade_out = d[h + 48];
	seed_ += uint(start) * 31u;
	float kr = tan(PI * d[h + 44] / SR), ar = 1.0 / (1.0 + kr * (kr + 1.4142));
	vec2 zr = vec2(0);
	vec4 p1a, p2a, p3a, p1b, p2b, p3b, y1a = vec4(0), y2a = vec4(0), y1b = vec4(0), y2b = vec4(0);
	tone(h + 19, p1a, p2a, p3a);
	tone(h + 23, p1b, p2b, p3b);
	vec2 za = vec2(0), zb = vec2(0);
	vec3 ca = vec3(0), cb = vec3(0), da, db;
	vec4 p0 = vec4(0), p1 = vec4(0);
	float low = 0.0, env = 0.0, ph = start == 0 ? 0.999 : rnd(), wait = 1.0, am = 1.0;
	int seg = 0;
	[[dont_unroll]] for (int b = -before; b < n; b += BLOCK) {
		float t = float(start + b + BLOCK) / SR;
		while (seg < keys - 2 && t > d[kp + (seg + 1) * 9]) seg++;
		int k0 = kp + seg * 9, k1 = keys > 1 ? k0 + 9 : k0;
		float x = clamp((t - d[k0]) / max(d[k1] - d[k0], 1e-5), 0.0, 1.0);
		vec4 q0 = mix(vec4(d[k0 + 1], d[k0 + 2], d[k0 + 3], d[k0 + 4]), vec4(d[k1 + 1], d[k1 + 2], d[k1 + 3], d[k1 + 4]), x);
		vec4 q1 = mix(vec4(d[k0 + 5], d[k0 + 6], d[k0 + 7], d[k0 + 8]), vec4(d[k1 + 5], d[k1 + 6], d[k1 + 7], d[k1 + 8]), x);
		float was = p0.x * am;
		if (b == -before) {
			p0 = q0;
			p1 = q1;
			if (start == 0) p0.x = d[kp + 1];
			was = p0.x;
		}
		p0 += (q0 - p0) * glide;
		p1 += (q1 - p1) * glide;
		float g = 0.5 + 0.5 * wander(t * gust_hz, s0 + 3.0);
		am = mix(1.0, g * g * 1.8, p1.x) * (1.0 - p1.y * (0.5 + 0.5 * cos(TAU * fract(beat_hz * t))));
		float now = p0.x * am;
		float o = exp2(wobble * wander(t * gust_hz * 1.37, s0 + 11.0));
		vec3 na = svf(max(p0.y * o, 10.0), ka), nb = svf(max(p0.z * o, 10.0), kb);
		if (b == -before) { ca = na; cb = nb; }
		da = (na - ca) / float(BLOCK);
		db = (nb - cb) / float(BLOCK);
		float step_ = p0.w / SR;
		int most = min(BLOCK, n - b);              // not a constant, else the driver unrolls the loop and needs seconds to translate it
		[[dont_unroll]] for (int i = 0; i < most; i++) {
			float src;
			if (kind == 0) src = rnd() * 2.0 - 1.0;
			else {
				bool go;
				if (kind == 1) go = rnd() < step_;
				else {
					ph += step_ * wait;
					go = ph >= 1.0;
					if (go) { ph -= 1.0; wait = 1.0 + jitter * (rnd() * 2.0 - 1.0); }
				}
				float hit = go ? pow(rnd(), power) : 0.0;
				if (kind == 2) hit = go ? 1.0 - power * rnd() : 0.0;
				if (burst > 0.0) {
					env = max(env * fade, hit);
					src = env * (rnd() * 2.0 - 1.0) + hit * click;
				} else src = hit * (kind == 2 || rnd() < 0.5 ? 1.0 : -1.0);
			}
			low += colour * (src * mix(was, now, float(i) / float(BLOCK)) - low);      // the push is shaped, not the answer: a struck body rings on
			ca += da;
			cb += db;
			float y = run(zb, cb, mb, run(za, ca, ma, low));
			float z = 0.0;
			if (has_body) {
				vec4 v = p1a * y1a + p2a * y2a + p3a * y;
				y2a = y1a; y1a = v; z += dot(v, vec4(1));
				v = p1b * y1b + p2b * y2b + p3b * y;
				y2b = y1b; y1b = v; z += dot(v, vec4(1));
			}
			y = y * p1.z + z * p1.w;
			float r3 = y - zr.y, r1 = ar * zr.x + kr * ar * r3, r2 = zr.y + kr * ar * zr.x + kr * kr * ar * r3;       // nothing below the rumble
			zr = vec2(2.0 * r1 - zr.x, 2.0 * r2 - zr.y);
			y -= 1.4142 * r1 + r2;
			int k = b + i;
			if (k < 0) continue;
			if (float(k) < fade_in) y *= sin(float(k) / fade_in * PI * 0.5);
			if (float(n - k) < fade_out) y *= sin(float(n - k) / fade_out * PI * 0.5);
			w[at + k] = y;
		}
	}
}
