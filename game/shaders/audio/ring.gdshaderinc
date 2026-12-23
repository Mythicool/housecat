// Things that ring: sums of fading sine waves (the natural tones of a struck thing). Every sample is worked out on its own.
// job: [last group + 1, place / 64, samples, first event, events, 0]
// event: [start, length, first tone, tones, gain, pitch, dull, attack, hold, bend]   tone: [Hz, fade per second, strength, phase]
layout(local_size_x = 64) in;

void main() {
	int tile = int(gl_WorkGroupID.x + gl_WorkGroupID.y * 32768u);
	int lo = 0, hi = pc.count - 1;
	while (lo < hi) {
		int m = (lo + hi) >> 1;
		if (tile < int(d[pc.jobs + m * 6])) hi = m; else lo = m + 1;
	}
	int j = pc.jobs + lo * 6;
	int first = lo == 0 ? 0 : int(d[j - 6]);
	int n = (tile - first) * 64 + int(gl_LocalInvocationID.x);
	if (tile >= int(d[j]) || n >= int(d[j + 2])) return;
	int e = int(d[j + 3]);
	int events = int(d[j + 4]);
	float sum = 0.0;
	for (int i = 0; i < events; i++, e += 10) {
		int s = n - int(d[e]);
		int len = int(d[e + 1]);
		if (s < 0 || s >= len) continue;
		int m = int(d[e + 2]);
		int end = m + int(d[e + 3]) * 4;
		float u = float(s) / SR;
		float pitch = d[e + 5], dull = d[e + 6], hold = d[e + 8], bend = d[e + 9] * u * u * 0.5;
		float x = 0.0;
		for (; m < end; m += 4) {
			float f = d[m] * pitch;
			if (f > 19500.0) continue;
			uint turn = uint(f * (4294967296.0 / SR)) * uint(s);      // whole numbers keep the phase exact for hours
			x += d[m + 2] * exp(-d[m + 1] * hold * u - f * dull) * sin(float(int(turn)) * (PI / 2147483648.0) + d[m + 3] + TAU * f * bend);
		}
		float up = d[e + 7];
		if (float(s) < up) x *= 0.5 - 0.5 * cos(PI * float(s) / up);
		sum += x * d[e + 4] * min(1.0, float(len - s) * 0.01);
	}
	w[int(d[j + 1]) * 64 + n] = sum;
}
