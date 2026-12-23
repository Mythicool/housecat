// How loud is it? Weighs pieces of 1024 samples. The ear counts high tones more and low ones less.
// job: [last block + 1, place / 64, samples]   info: [energy, peak] per block from pc.more on
layout(set = 0, binding = 2, std430) buffer B2 { float info[]; };
layout(local_size_x = 64) in;

void main() {
	int block = int(gl_WorkGroupID.y) * 65536 + int(gl_GlobalInvocationID.x);
	int lo = 0, hi = pc.count - 1;
	while (lo < hi) {
		int m = (lo + hi) >> 1;
		if (block < int(d[pc.jobs + m * 3])) hi = m; else lo = m + 1;
	}
	int j = pc.jobs + lo * 3;
	if (block >= int(d[j])) return;
	int from = (block - (lo == 0 ? 0 : int(d[j - 3]))) * 1024;
	int at = int(d[j + 1]) * 64, n = int(d[j + 2]);
	int end = min(from + 1024, n);
	float l1 = 0.0, l2 = 0.0, h1 = 0.0, sum = 0.0, peak = 0.0;
	[[dont_unroll]] for (int i = max(from - 300, 0); i < end; i++) {
		float x = w[at + i];
		if (isnan(x) || isinf(x)) { w[at + i] = 0.0; x = 0.0; }
		float a = abs(x);
		l1 += 0.0054 * (x - l1);
		x -= l1;
		l2 += 0.0054 * (x - l2);
		x -= l2;
		h1 += 0.2 * (x - h1);
		x += 0.585 * (x - h1);
		if (i < from) continue;
		sum += x * x;
		peak = max(peak, a);
	}
	info[pc.more + block * 2] = sum;
	info[pc.more + block * 2 + 1] = peak;
}
