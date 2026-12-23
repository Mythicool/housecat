// The first step of every texture: asks the texture file for each pixel (four times, for clean edges) and stores the raw values.
layout(local_size_x = 8, local_size_y = 8) in;
layout(set = 0, binding = 0, rgba16f) uniform restrict writeonly image2D raw;
layout(set = 0, binding = 1, rgba8) uniform restrict writeonly image2D col;
#ifndef PX
#define PX ivec2(1024, 1024)
#endif
#ifndef SAMPLES
#define SAMPLES 4
#endif

void main() {
	ivec2 p = ivec2(gl_GlobalInvocationID.xy);
	if (any(greaterThanEqual(p, PX))) return;
	vec3 c = vec3(0.0); vec4 r = vec4(0.0);
	for (int k = ZERO; k < SAMPLES; k++) {
		vec2 o = SAMPLES == 1 ? vec2(0.5) : vec2(0.25) + 0.5 * vec2(float(k & 1), float(k >> 1));
		Surf s = surface((vec2(p) + o) / vec2(PX));
		c += to_linear(clamp(s.col, 0.0, 1.0));
		r += vec4(s.h, s.rough, s.ao, s.mask);
	}
	c /= float(SAMPLES); r /= float(SAMPLES);
	imageStore(raw, p, vec4(r.xyz, 0.0));
	imageStore(col, p, vec4(to_srgb(c), r.w));
}
