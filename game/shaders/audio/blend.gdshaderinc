// Puts the layers of one take together, takes the deepest rumble away, adds a few reflections of near walls, and measures the result. One run per take.
// job: [samples, dry place / 64, wet place / 64, first ref, refs, rumble Hz, drive, room, seed, 0]   ref: [layer, gain, start, average?]
// layers: see level. info: [loudness, peak] per take at pc.spare
layout(set = 0, binding = 2, std430) buffer B2 { float info[]; };
layout(local_size_x = 32) in;

void main() {
	int id = int(gl_GlobalInvocationID.x);
	if (id >= pc.count) return;
	int j = pc.jobs + id * 10;
	int n = int(d[j]), dry = int(d[j + 1]) * 64, wet = int(d[j + 2]) * 64, ref = int(d[j + 3]), refs = min(int(d[j + 4]), 10);
	float k = tan(PI * d[j + 5] / SR), hd = 1.4142, ha = 1.0 / (1.0 + k * (k + hd));
	float drive = d[j + 6], room = d[j + 7], seed = d[j + 8];
	int from[10], len[10], place[10];
	float gain[10];
	for (int i = 0; i < 10; i++) {
		len[i] = 0; from[i] = 0; place[i] = 0; gain[i] = 0.0;
		if (i >= refs) continue;
		int l = int(d[ref + i * 4]);
		place[i] = int(d[pc.more + l * 2]) * 64;
		len[i] = int(d[pc.more + l * 2 + 1]);
		gain[i] = d[ref + i * 4 + 1] / max(info[l * 2 + int(d[ref + i * 4 + 3])], 1e-9);
		from[i] = int(d[ref + i * 4 + 2]);
	}
	int back[8];
	float much[8];
	for (int i = 0; i < 8; i++) {
		back[i] = int((0.0021 + 0.0043 * float(i) + 0.0037 * hash(float(i), seed)) * SR);
		much[i] = room * (hash(float(i), seed + 9.0) < 0.5 ? -1.0 : 1.0) * exp2(-0.42 * float(i)) * (0.6 + 0.4 * hash(float(i), seed + 4.0));
	}
	vec2 z = vec2(0);
	float l1 = 0.0, l2 = 0.0, h1 = 0.0, e = 0.0, top = 0.0, all = 0.0, peak = 0.0;
	[[dont_unroll]] for (int i = 0; i < n; i++) {
		float x = 0.0;
		for (int l = 0; l < refs; l++) {
			int s = i - from[l];
			if (s >= 0 && s < len[l]) x += gain[l] * w[place[l] + s];
		}
		float v3 = x - z.y, v1 = ha * z.x + k * ha * v3, v2 = z.y + k * ha * z.x + k * k * ha * v3;
		z = vec2(2.0 * v1 - z.x, 2.0 * v2 - z.y);
		x = x - hd * v1 - v2;
		if (drive > 0.0) x = tanh(x * drive) / drive;
		w[dry + i] = x;
		if (room > 0.0) {
			for (int r = 0; r < 8; r++) {
				int s = i - back[r];
				if (s > 1) x += much[r] * 0.33 * (w[dry + s] + w[dry + s - 1] + w[dry + s - 2]);
			}
		}
		w[wet + i] = x;
		peak = max(peak, abs(x));
		l1 += 0.0054 * (x - l1);
		x -= l1;
		l2 += 0.0054 * (x - l2);
		x -= l2;
		h1 += 0.2 * (x - h1);
		x += 0.585 * (x - h1);
		x *= x;
		all += x / float(n);
		e += (x - e) * 0.00045;
		top = max(top, e);
	}
	info[pc.spare + id * 3] = sqrt(top);
	info[pc.spare + id * 3 + 1] = sqrt(all);
	info[pc.spare + id * 3 + 2] = peak;
}
