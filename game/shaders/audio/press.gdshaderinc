// Finished samples: a few reflections of near walls, soft ends, a loop that closes without a seam, the peak just below full scale, 16 bits.
// job: [last group + 1, place / 64, samples, out, loop blend, fade in, fade out, take, room, seed]   info at pc.more: loudness, average, peak of every take
layout(set = 0, binding = 2, std430) buffer B2 { float info[]; };
layout(set = 0, binding = 3, std430) buffer B3 { uint pcm[]; };
layout(local_size_x = 64) in;

int back[8];
float much[8];

float near_walls(int at, int i, float room) {
	float x = w[at + i];
	if (room <= 0.0) return x;
	for (int k = 0; k < 8; k++) {
		int s = i - back[k];
		if (s > 1) x += much[k] * (w[at + s] + w[at + s - 1] + w[at + s - 2]);
	}
	return x;
}

int sample_(int j, int i, float gain) {
	int n = int(d[j + 2]), at = int(d[j + 1]) * 64;
	if (i >= n) return 0;
	float room = d[j + 8];
	float x = near_walls(at, i, room);
	int blend = int(d[j + 4]);
	if (i < blend) {
		float k = float(i) / float(blend) * PI * 0.5;
		x = x * sin(k) + near_walls(at, n + i, room) * cos(k);
	}
	if (blend == 0) x *= min(1.0, (float(i) + 0.5) / max(d[j + 5], 1.0)) * min(1.0, float(n - 1 - i) / max(d[j + 6], 1.0));
	return clamp(int(round(x * gain * 32767.0)), -32767, 32767);
}

void main() {
	int tile = int(gl_WorkGroupID.x + gl_WorkGroupID.y * 32768u);
	int lo = 0, hi = pc.count - 1;
	while (lo < hi) {
		int m = (lo + hi) >> 1;
		if (tile < int(d[pc.jobs + m * 10])) hi = m; else lo = m + 1;
	}
	int j = pc.jobs + lo * 10;
	int i = (tile - (lo == 0 ? 0 : int(d[j - 10]))) * 64 + int(gl_LocalInvocationID.x);
	if (tile >= int(d[j]) || i * 2 >= int(d[j + 2])) return;
	float room = d[j + 8], seed = d[j + 9];
	for (int k = 0; k < 8; k++) {
		back[k] = int((0.0021 + 0.0043 * float(k) + 0.0037 * hash(float(k), seed)) * SR);
		much[k] = room * 0.33 * (hash(float(k), seed + 9.0) < 0.5 ? -1.0 : 1.0) * exp2(-0.42 * float(k)) * (0.6 + 0.4 * hash(float(k), seed + 4.0));
	}
	float gain = 0.9 / max(info[pc.more + int(d[j + 7]) * 3 + 2] * (1.0 + 0.4 * room), 1e-9);
	pcm[int(d[j + 3]) + i] = uint(sample_(j, i * 2, gain) & 0xffff) | (uint(sample_(j, i * 2 + 1, gain) & 0xffff) << 16u);
}
