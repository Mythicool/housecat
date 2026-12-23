// Adds up what weigh found. job: [first block, blocks, samples]   info: [loudest twentieth of a second, average, peak] per job from pc.more on. Blocks start at pc.spare
layout(set = 0, binding = 2, std430) buffer B2 { float info[]; };
layout(local_size_x = 32) in;

void main() {
	int id = int(gl_GlobalInvocationID.x);
	if (id >= pc.count) return;
	int j = pc.jobs + id * 3;
	int at = pc.spare + int(d[j]) * 2, n = int(d[j + 1]);
	float last = 0.0 * w[0], top = 0.0, all = 0.0, peak = 0.0;
	[[dont_unroll]] for (int i = 0; i < n; i++) {
		float e = info[at + i * 2];
		top = max(top, e + last);
		last = e;
		all += e;
		peak = max(peak, info[at + i * 2 + 1]);
	}
	info[pc.more + id * 3] = sqrt(top / 2048.0);
	info[pc.more + id * 3 + 1] = sqrt(all / max(d[j + 2], 1.0));
	info[pc.more + id * 3 + 2] = peak;
}
