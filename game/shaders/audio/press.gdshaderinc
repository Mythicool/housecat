// Finished samples: soft ends, a loop that closes without a seam, the peak just below full scale, 16 bits.
// job: [last group + 1, wet place / 64, samples, out, loop blend, fade in, fade out, take]
layout(set = 0, binding = 2, std430) buffer B2 { float info[]; };
layout(set = 0, binding = 3, std430) buffer B3 { uint pcm[]; };
layout(local_size_x = 64) in;

int sample_(int j, int i, float gain) {
	int n = int(d[j + 2]), at = int(d[j + 1]) * 64;
	if (i >= n) return 0;
	float x = w[at + i];
	int blend = int(d[j + 4]);
	if (i < blend) {
		float k = float(i) / float(blend) * PI * 0.5;
		x = x * sin(k) + w[at + n + i] * cos(k);
	}
	if (blend == 0) x *= min(1.0, (float(i) + 0.5) / max(d[j + 5], 1.0)) * min(1.0, float(n - 1 - i) / max(d[j + 6], 1.0));
	return clamp(int(round(x * gain * 32767.0)), -32767, 32767);
}

void main() {
	int tile = int(gl_WorkGroupID.x + gl_WorkGroupID.y * 32768u);
	int lo = 0, hi = pc.count - 1;
	while (lo < hi) {
		int m = (lo + hi) >> 1;
		if (tile < int(d[pc.jobs + m * 8])) hi = m; else lo = m + 1;
	}
	int j = pc.jobs + lo * 8;
	int first = lo == 0 ? 0 : int(d[j - 8]);
	int i = (tile - first) * 64 + int(gl_LocalInvocationID.x);
	if (tile >= int(d[j]) || i * 2 >= int(d[j + 2])) return;
	float gain = 0.9 / max(info[pc.more + int(d[j + 7]) * 3 + 2], 1e-9);
	pcm[int(d[j + 3]) + i] = uint(sample_(j, i * 2, gain) & 0xffff) | (uint(sample_(j, i * 2 + 1, gain) & 0xffff) << 16u);
}
