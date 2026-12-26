// The light of the hall for every surface in it, instead of probes: the sun comes through four cracks in the sky, lies as four strips on the floor and goes out again from there.
// All of it is worked out from the places of the cracks, so it costs no picture and no memory. air.gd knows the same numbers (tests/t_under_look.gd compares them).
#define CAVE_CRACKS 4
const vec3 CAVE_FALL = vec3(-0.35, -1.0, 0.55);          // the way of the sun, for each metre down
const float CAVE_SKY = 24.0;
const float CAVE_FLOOR = 0.5;
// x from, x to, z, width
const vec4 CAVE_CRACK[4] = { vec4(32.0, 47.5, -3.2, 0.46), vec4(27.6, 44.4, -22.4, 0.46), vec4(33.6, 50.4, 6.4, 0.46), vec4(28.7, 32.4, -12.8, 0.40) };
const vec3 CAVE_GOLD = vec3(1.0, 0.70, 0.38);
global uniform vec4 under_cracks;                        // how bright each crack is: 0 = somebody stands on it, 1 = as always
uniform float cave_gain = 1.0;

// Light that comes from all sides onto n at p. Linear, the same measure as sky_up.
vec3 cave_light(vec3 p, vec3 n) {
	float high = clamp((p.y - CAVE_FLOOR) / 23.5, 0.0, 1.0);
	vec3 below = mix(vec3(0.150, 0.105, 0.066), vec3(0.090, 0.066, 0.046), high);
	vec3 above = mix(vec3(0.086, 0.094, 0.112), vec3(0.120, 0.104, 0.086), high);
	vec3 side = mix(vec3(0.098, 0.088, 0.080), vec3(0.092, 0.078, 0.062), high);
	vec3 all = mix(side, n.y > 0.0 ? above : below, n.y * n.y);
	// it gets darker where the hall ends
	float deep = smoothstep(17.0, 24.0, p.x) * smoothstep(58.0, 44.0, p.x) * smoothstep(30.0, 17.0, abs(p.z));
	all *= mix(0.42, 1.0, deep);
	for (int i = 0; i < CAVE_CRACKS; i++) {
		vec4 c = CAVE_CRACK[i];
		float share = under_cracks[i] * (c.y - c.x) * 0.075;
		vec3 q = vec3(clamp(p.x, c.x - 8.2, c.y - 8.2), CAVE_FLOOR, c.z + 12.9) - p;          // the strip on the floor
		float r2 = dot(q, q);
		float f = 0.5 + 0.5 * dot(q, n) / sqrt(r2 + 0.01);
		all += CAVE_GOLD * share * f * f * 3.4 / (r2 + 7.0);
		q = vec3(clamp(p.x, c.x, c.y), CAVE_SKY, c.z) - p;                                    // the crack itself: a line of cool daylight
		r2 = dot(q, q);
		f = max(dot(q, n) / sqrt(r2 + 0.01), 0.0);
		all += vec3(0.80, 0.86, 1.0) * share * f * 2.6 / (r2 + 12.0);
	}
	return all * cave_gain;
}

// What a smooth surface sees of the hall when it looks along d: boards with the cracks in them, beams, walls, and the strips on the floor.
vec3 cave_mirror(vec3 p, vec3 d, float ro) {
	vec3 dull = cave_light(p, d);
	if (ro > 0.72) return dull;
	float blur = ro * ro * 1.6 + 0.004;
	vec3 seen;
	if (abs(d.y) < 0.02) seen = vec3(0.075, 0.058, 0.043);
	else {
		float far = ((d.y > 0.0 ? CAVE_SKY : CAVE_FLOOR) - p.y) / d.y;
		vec3 h = p + d * max(far, 0.0);
		vec2 out_ = max(vec2(18.0, -28.0) - h.xz, h.xz - vec2(54.0, 28.0));
		float wall = smoothstep(-1.0 - blur * far, 1.0 + blur * far, max(out_.x, out_.y));
		float soft = blur * max(far, 0.0) + 0.05;
		vec3 hit = d.y > 0.0 ? vec3(0.085, 0.056, 0.032) : vec3(0.105, 0.084, 0.062);
		if (d.y > 0.0) hit *= mix(1.0, 0.45, smoothstep(0.55 + soft, 0.55 - min(soft, 0.5), abs(fract((h.x - 18.0) / 6.0) - 0.5) * 6.0));
		for (int i = 0; i < CAVE_CRACKS; i++) {
			vec4 c = CAVE_CRACK[i];
			if (d.y < 0.0) { c.xy -= 8.2; c.z += 12.9; }
			float half_ = c.w * 0.5;
			float across = smoothstep(half_ + soft, max(half_ - soft, 0.0), abs(h.z - c.z)) * min(half_ / soft, 1.0);
			float along = smoothstep(c.x - soft, c.x + soft, h.x) * smoothstep(c.y + soft, c.y - soft, h.x);
			hit += (d.y > 0.0 ? vec3(9.0, 7.6, 5.6) : vec3(2.6, 1.75, 0.95)) * under_cracks[i] * across * along;
		}
		seen = mix(hit, vec3(0.075, 0.058, 0.043), wall);
	}
	return mix(seen * cave_gain, dull, smoothstep(0.42, 0.72, ro));
}
