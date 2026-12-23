// Puts the pieces of all layers of a take together.
// job: [last group + 1, samples, place / 64, first ref, refs, drive]   ref: [layer, gain, start, average?, place / 64, samples]   info at pc.more: how loud each layer is (see tally)
layout(set = 0, binding = 2, std430) buffer B2 { float info[]; };
layout(local_size_x = 64) in;

void main() {
	int tile = int(gl_WorkGroupID.x + gl_WorkGroupID.y * 32768u);
	int lo = 0, hi = pc.count - 1;
	while (lo < hi) {
		int m = (lo + hi) >> 1;
		if (tile < int(d[pc.jobs + m * 6])) hi = m; else lo = m + 1;
	}
	int j = pc.jobs + lo * 6;
	int i = (tile - (lo == 0 ? 0 : int(d[j - 6]))) * 64 + int(gl_LocalInvocationID.x);
	if (tile >= int(d[j]) || i >= int(d[j + 1])) return;
	int ref = int(d[j + 3]), refs = int(d[j + 4]);
	float x = 0.0;
	for (int k = 0; k < refs; k++, ref += 6) {
		int s = i - int(d[ref + 2]);
		if (s < 0 || s >= int(d[ref + 5])) continue;
		x += w[int(d[ref + 4]) * 64 + s] * d[ref + 1] / max(info[pc.more + int(d[ref]) * 3 + int(d[ref + 3])], 1e-9);
	}
	float drive = d[j + 5];
	w[int(d[j + 2]) * 64 + i] = drive > 0.0 ? tanh(x * drive) / drive : x;
}
