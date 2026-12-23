// The trio: lays notes that were made before over each other, exactly on time.
// d: note [start, first sample, samples, speed, left, right, let go at, seconds of dying away (in samples)] from pc.jobs on. pc.count notes, pc.more samples to make. w: left, right, left ...
layout(set = 0, binding = 2, std430) readonly buffer B2 { uint pcm[]; };
layout(local_size_x = 64) in;

float at(int i) {
	uint two = pcm[i >> 1];
	return float(int((i & 1) == 0 ? two << 16u : two & 0xffff0000u) >> 16) / 32768.0;
}

void main() {
	int i = int(gl_GlobalInvocationID.x);
	if (i >= pc.more) return;
	vec2 y = vec2(0);
	for (int k = 0; k < pc.count; k++) {
		int j = pc.jobs + k * 8;
		float s = float(i) - d[j];
		if (s < 0.0) continue;
		float p = s * d[j + 3];
		int q = int(p);
		if (float(q) + 2.0 >= d[j + 2]) continue;
		int from = int(d[j + 1]) * 2 + q;
		float x = mix(at(from), at(from + 1), p - float(q));
		float over = s - d[j + 6];
		if (over > 0.0) x *= exp(-5.0 * over / d[j + 7]);
		y += x * vec2(d[j + 4], d[j + 5]);
	}
	w[i * 2] = y.x;
	w[i * 2 + 1] = y.y;
}
