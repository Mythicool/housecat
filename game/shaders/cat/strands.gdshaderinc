// Makes the two tiling volumes that all fur is cut from (compute, see cat_body_fur.gd). MODE is put in front.
// MODE 1 strands: r how tall the hair is that covers this place (0..1), g a random number of that hair.
// MODE 2 tufts: rgb the way to the middle of the tuft (0.5 = here), a a random number of the tuft.
// MODE 3: the next smaller level of detail, the mean of eight texels.
layout(local_size_x = 4, local_size_y = 4, local_size_z = 4) in;
layout(set = 0, binding = 0, std430) restrict buffer Texels { uint texel[]; };
layout(push_constant, std430) uniform Push { int size; int cells; int from; int to; };

vec3 rnd(ivec3 c, int salt) {
	c = (c % cells + cells) % cells;
	return hash3(vec3(c) + vec3(17.31 * float(salt), 5.17, 41.7));
}

void main() {
	ivec3 g = ivec3(gl_GlobalInvocationID);
	if (any(greaterThanEqual(g, ivec3(size)))) return;
	uint slot = uint(to + g.x + size * (g.y + size * g.z));
#if MODE == 3
	vec4 sum = vec4(0.0);
	for (int i = 0; i < 8; i++) {
		ivec3 c = g * 2 + ivec3(i & 1, (i >> 1) & 1, i >> 2);
		sum += unpackUnorm4x8(texel[from + c.x + size * 2 * (c.y + size * 2 * c.z)]);
	}
	texel[slot] = packUnorm4x8(sum / 8.0);
#else
	vec3 p = (vec3(g) + 0.5) / float(size) * float(cells);
	ivec3 c = ivec3(floor(p));
	float best = MODE == 1 ? 0.0 : 1e9, id = 0.0;
	vec3 way = vec3(0.0);
	for (int z = -1; z <= 1; z++) for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		ivec3 k = c + ivec3(x, y, z);
		vec3 r = rnd(k, 1), a = rnd(k, 2);
		vec3 to_ = vec3(k) + 0.5 + (r - 0.5) * 0.9 - p;
		float d = length(to_);
#if MODE == 1
		float tall = 0.62 + 0.38 * a.x, wide = 0.78 + 0.22 * a.y, f = d / wide;
		float v = tall * (1.0 - f * f * f);
		if (v > best) { best = v; id = a.z; }
#else
		if (d < best) { best = d; id = a.z; way = to_; }
#endif
	}
#if MODE == 1
	texel[slot] = packUnorm4x8(vec4(best, id, 0.0, 1.0));
#else
	texel[slot] = packUnorm4x8(vec4(way / 1.6 * 0.5 + 0.5, id));
#endif
#endif
}
