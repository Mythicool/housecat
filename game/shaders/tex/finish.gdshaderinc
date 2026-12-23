// The two steps after a texture's surface: 1 = normal and shade from the height, 2 = one smaller mipmap.
// Mipmaps keep the shine right: relief that becomes too small to see is turned into roughness, so the floor does not glitter from far away.
layout(local_size_x = 8, local_size_y = 8) in;
layout(set = 0, binding = 0, rgba16f) uniform restrict readonly image2D raw;        // height, roughness, shade, free
layout(set = 0, binding = 1, rgba8) uniform restrict readonly image2D src_a;
layout(set = 0, binding = 2, rgba8) uniform restrict readonly image2D src_b;
layout(set = 0, binding = 3, rgba8) uniform restrict writeonly image2D dst_a;
layout(set = 0, binding = 4, rgba8) uniform restrict writeonly image2D dst_b;

float height(ivec2 p) { return imageLoad(raw, wrap(p, pc.size)).x; }

void relief(ivec2 p) {
	vec4 c = imageLoad(raw, p);
	// wide Sobel, slopes in millimetres per millimetre
	float a = height(p + ivec2(-1, -1)), b = height(p + ivec2(0, -1)), d = height(p + ivec2(1, -1));
	float e = height(p + ivec2(-1, 0)), f = height(p + ivec2(1, 0));
	float g = height(p + ivec2(-1, 1)), h = height(p + ivec2(0, 1)), i = height(p + ivec2(1, 1));
	vec2 s = vec2((d + 2.0 * f + i) - (a + 2.0 * e + g), (g + 2.0 * h + i) - (a + 2.0 * b + d)) / (8.0 * pc.mm);
	// shade: how much of the sky is hidden by higher places around
	float hidden = 0.0;
	for (int k = ZERO; k < 12; k++) {
		float t = (float(k) + rnd(p, 5) * 0.8) / 12.0 * TAU;
		float top = 0.0;
		for (int r = ZERO; r < 5; r++) {
			float d_px = exp2(float(r)) * 1.4;
			ivec2 q = ivec2(round(vec2(cos(t), sin(t)) * d_px));
			if (q == ivec2(0)) continue;
			top = max(top, (height(p + q) - c.x) / length(vec2(q) * pc.mm));
		}
		hidden += top / sqrt(1.0 + top * top);
	}
	float ao = c.z * clamp(1.0 - hidden / 12.0 * pc.shade, 0.0, 1.0);
	// slope * gain, so small slopes keep their precision in 8 bits (Mats sets normal_scale = 1 / gain)
	vec2 n = clamp(-s * pc.gain, -0.97, 0.97);
	n.y = -n.y;   // Godot reads the green channel as up
	imageStore(dst_b, p, vec4(n * 0.5 + 0.5, clamp(c.y, 0.02, 1.0), ao));
}

void smaller(ivec2 p) {
	vec3 col = vec3(0.0); vec2 m = vec2(0.0); float ss = 0.0, al = 0.0, ao = 0.0, alpha = 0.0;
	ivec2 lim = pc.size - 1;
	for (int k = ZERO; k < 4; k++) {
		ivec2 q = min(p * 2 + ivec2(k & 1, k >> 1), lim);
		vec4 a = imageLoad(src_a, q), b = imageLoad(src_b, q);
		vec2 s = (b.xy * 2.0 - 1.0) / pc.gain;
		col += to_linear(a.rgb); alpha += a.a;
		m += s; ss += dot(s, s);
		float r2 = b.z * b.z; al += r2 * r2;
		ao += b.w;
	}
	m *= 0.25; ss *= 0.25;
	float lost = max(ss - dot(m, m), 0.0);
	float r = sqrt(sqrt(min(al * 0.25 + lost * 2.0, 1.0)));
	imageStore(dst_a, p, vec4(to_srgb(col * 0.25), alpha * 0.25));
	imageStore(dst_b, p, vec4(clamp(m * pc.gain, -0.97, 0.97) * 0.5 + 0.5, r, ao * 0.25));
}

void main() {
	ivec2 p = ivec2(gl_GlobalInvocationID.xy);
	if (pc.step_no == 1) { if (all(lessThan(p, pc.size))) relief(p); }
	else if (all(lessThan(p, max(pc.size / 2, ivec2(1))))) smaller(p);
}
