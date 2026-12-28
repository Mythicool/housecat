// One invocation per BC7 block, after filtering. Work in the stored byte space:
// sRGB for colour, linear for masks and relief. Neither map is premultiplied.
layout(local_size_x = 8, local_size_y = 8) in;
layout(push_constant, std430) uniform P { ivec4 offset; } pc;
layout(set = 0, binding = 0, rgba8) uniform restrict readonly image2D src;
layout(set = 0, binding = 1, rgba32ui) uniform restrict writeonly uimage2D blocks;

int largest(vec4 v) {
	int a = v.r > v.g ? 0 : 1, b = v.b > v.a ? 2 : 3;
	return v[a] > v[b] ? a : b;
}

vec4 rotate_alpha(vec4 v, int channel) {
	float a = v[channel];
	v[channel] = v.a;
	v.a = a;
	return v;
}

// BC7 omits the high bit of the first index in each stream. Reverse that
// stream and swap its endpoints if the first texel is in the upper half.
uvec4 mode5(uvec4 a, uvec4 b, uint rotation, uint rgb, uint alpha) {
	if ((rgb & 2u) != 0u) {
		uvec3 tmp = a.rgb; a.rgb = b.rgb; b.rgb = tmp;
		rgb = ~rgb;
	}
	if ((alpha & 2u) != 0u) {
		uint tmp = a.a; a.a = b.a; b.a = tmp;
		alpha = ~alpha;
	}
	rgb = (rgb & ~3u) | ((rgb & 1u) << 1);
	alpha = (alpha & ~3u) | ((alpha & 1u) << 1);
	// 8 header bits, six 7-bit and two 8-bit endpoints, two 31-bit streams.
	return uvec4(32u | (rotation << 6) | (a.r << 8) | (b.r << 15) | (a.g << 22) | (b.g << 29),
			(b.g >> 3) | (a.b << 4) | (b.b << 11) | (a.a << 18) | (b.a << 26),
			(b.a >> 6) | (rgb << 1), (rgb >> 31) | alpha);
}

// Mode 6 shares the low bit among all four components of each endpoint.
vec4 endpoint(vec4 c) {
	vec4 even = 2.0 * min(round(c * 0.5), vec4(127.0));
	vec4 odd = 2.0 * max(round((c - 1.0) * 0.5), vec4(0.0)) + 1.0;
	if (c.a == 0.0) return even;
	if (c.a == 255.0) return odd;
	return dot(c - even, c - even) < dot(c - odd, c - odd) ? even : odd;
}

uvec4 mode6(uvec4 a, uvec4 b, uvec2 indices) {
	if ((indices.x & 8u) != 0u) {
		uvec4 tmp = a; a = b; b = tmp;
		indices = ~indices;
	}
	uint p = a.r & 1u, q = b.r & 1u;
	a >>= 1; b >>= 1;
	// 7 header bits, eight 7-bit endpoints, two shared bits and 63 index bits.
	return uvec4(64u | (a.r << 7) | (b.r << 14) | (a.g << 21) | (b.g << 28),
			(b.g >> 4) | (a.b << 3) | (b.b << 10) | (a.a << 17) | (b.a << 24) | (p << 31),
			q | ((indices.x & 7u) << 1) | (indices.x & ~15u), indices.y);
}

void main() {
	ivec2 pos = ivec2(gl_GlobalInvocationID.xy), size = imageSize(src);
	if (any(greaterThanEqual(pos * 4, size))) return;
	vec4 pixels[16], low = vec4(255.0), high = vec4(0.0), sum = vec4(0.0);
	mat4 moments = mat4(0.0);
	for (int i = 0; i < 16; i++) {
		ivec2 p = min(pos * 4 + ivec2(i & 3, i >> 2), size - 1);
		vec4 c = round(imageLoad(src, p) * 255.0);
		pixels[i] = c;
		low = min(low, c); high = max(high, c);
		sum += c;
		moments += outerProduct(c, c);
	}

	// Fit three channels to a line. Try each as the axis, giving the least
	// correlated one its own indices. This keeps wood grain together even
	// when its mask varies more than the colours. Slopes can split too.
	vec4 mean = sum / 16.0;
	mat4 cov = moments - outerProduct(sum, mean);
	vec4 variance = vec4(cov[0][0], cov[1][1], cov[2][2], cov[3][3]);
	int axis = 0, separate = 3;
	float best = 1e30;
	for (int i = 0; i < 4; i++) {
		vec4 residual = max(variance - cov[i] * cov[i] / max(variance[i], 0.001), vec4(0.0));
		int channel = largest(residual);
		residual[channel] = 0.0;
		float cost = dot(residual, vec4(1.0));
		if (cost < best) {
			best = cost;
			axis = i;
			separate = channel;
		}
	}
	vec4 slope = cov[axis] / max(variance[axis], 0.001);
	vec4 start = clamp(mean + slope * (low[axis] - mean[axis]), low, high);
	vec4 end = clamp(mean + slope * (high[axis] - mean[axis]), low, high);

	// Mode 5: independent scalar, four steps per stream.
	vec4 a = rotate_alpha(start, separate), b = rotate_alpha(end, separate);
	a.a = low[separate]; b.a = high[separate];
	a.rgb = round(a.rgb * (127.0 / 255.0));
	b.rgb = round(b.rgb * (127.0 / 255.0));
	vec4 base = vec4(a.rgb * 2.0 + step(64.0, a.rgb), a.a);
	vec4 delta = vec4(b.rgb * 2.0 + step(64.0, b.rgb), b.a) - base;
	vec3 line = delta.rgb / max(dot(delta.rgb, delta.rgb), 1.0);
	float scalar = 1.0 / max(delta.a, 1.0);

	// Mode 6: sixteen steps on one line. Better on smooth gradients and grain.
	vec4 first = endpoint(start), last = endpoint(end);
	vec4 span = last - first, dir = span / max(dot(span, span), 1.0);
	uint rgb = 0u, alpha = 0u;
	uvec2 indices = uvec2(0u);
	float error5 = 0.0, error6 = 0.0;
	for (int i = 0; i < 16; i++) {
		vec4 v = rotate_alpha(pixels[i], separate) - base;
		vec2 t = round(clamp(vec2(dot(v.rgb, line), v.a * scalar), 0.0, 1.0) * 3.0);
		rgb |= uint(t.x) << (i * 2);
		alpha |= uint(t.y) << (i * 2);
		vec4 diff = v - round(delta * (round(t.xxxy * (64.0 / 3.0)) / 64.0));
		error5 += dot(diff, diff);

		v = pixels[i] - first;
		float u = round(clamp(dot(v, dir), 0.0, 1.0) * 15.0);
		indices[i >> 3] |= uint(u) << ((i & 7) * 4);
		diff = v - round(span * (round(u * (64.0 / 15.0)) / 64.0));
		error6 += dot(diff, diff);
	}
	uvec4 block = error6 < error5 ? mode6(uvec4(first), uvec4(last), indices)
			: mode5(uvec4(a), uvec4(b), uint(separate + 1) & 3u, rgb, alpha);
	imageStore(blocks, pos + pc.offset.xy, block);
}
