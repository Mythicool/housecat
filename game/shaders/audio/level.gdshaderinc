// How loud is every layer? One run per layer. The ear counts high tones more and lows less, and adds up about a twentieth of a second.
// job: [place / 64, samples]   info: [loudest moment, average] per layer
layout(set = 0, binding = 2, std430) buffer B2 { float info[]; };
layout(local_size_x = 32) in;

void main() {
	int id = int(gl_GlobalInvocationID.x);
	if (id >= pc.count) return;
	int at = int(d[pc.jobs + id * 2]) * 64, n = int(d[pc.jobs + id * 2 + 1]);
	float l1 = 0.0, l2 = 0.0, h1 = 0.0, e = 0.0, top = 0.0, all = 0.0;
	[[dont_unroll]] for (int i = 0; i < n; i++) {
		float x = w[at + i];
		if (isnan(x) || isinf(x)) { w[at + i] = 0.0; x = 0.0; }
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
	info[pc.more + id * 2] = sqrt(top);
	info[pc.more + id * 2 + 1] = sqrt(all);
}
