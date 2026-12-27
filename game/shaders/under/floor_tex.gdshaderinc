// GLSL for TexBaker, see Close.texture(). Four planks of an old floor, sixteen times as big: year rings as wide as a paw, worn hollow between them, splits along the grain. The grain runs along u.
// colour: the dry wood, alpha = the hard rings. Heights in millimetres.
#define TILE vec2(9.0, 7.0)
#define PX ivec2(2048, 2048)
#define GAIN 1.4
#define SAMPLES 2
Surf surface(vec2 uv) {
	int id = int(floor(uv.y * 4.0));
	float y = fract(uv.y * 4.0) - 0.5;
	Wood w = board(uv.x * 0.5625, y * 0.1094, 0.5625, id + 41, 2.3, vec2(0.62, 0.05), 0.9);
	float split = lines(uv + vec2(0.0, 0.004) * fbm(uv, ivec2(6), 3, 5), ivec2(5, 44), 3.0, 0.05, 0.0, 0.03, 0.30, 7);
	float worn = 0.5 + 0.5 * fbm(uv, ivec2(5, 6), 5, 8), stain = fbm(uv + 0.3, ivec2(3, 4), 5, 9);
	vec3 c = mix(hex(0xA58A6C), hex(0x6E5139), w.ring * 0.85 + w.early * 0.10);
	c = mix(c, hex(0xB7A48C), w.fleck * 0.35);
	c *= (0.86 + 0.24 * w.tone) * (1.0 + 0.16 * w.fibre) * (0.80 + 0.36 * worn);
	c = luma_mix(c, 0.72);          // light and air have made it gray
	c *= 1.0 - 0.45 * smoothstep(0.10, 0.55, stain);
	c = mix(c, hex(0x33231A), clamp(w.pore * 0.45 + split * 0.9 + w.knot * 0.80 + w.halo * 0.18, 0.0, 1.0));
	Surf s;
	s.col = c;
	s.h = 5.5 * w.ring - 3.5 * w.early - 2.6 * w.pore + 1.3 * w.fibre - 14.0 * split + 5.0 * w.knot + 5.0 * worn;
	s.rough = 0.70 + 0.18 * (1.0 - worn) + 0.06 * w.fibre;
	s.ao = 1.0 - 0.6 * split;
	s.mask = w.ring;
	return s;
}
