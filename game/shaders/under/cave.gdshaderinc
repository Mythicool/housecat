// The light of the hall for every surface in it, instead of probes: the sun comes through four cracks in the sky, lies as four strips on the floor and goes out again from there.
// All of it is worked out from the places of the cracks, so it costs no picture and no memory. air.gd knows the same numbers (tests/t_under_look.gd compares them).
#ifndef CAVE_KNOWN
#define CAVE_KNOWN
#define CAVE_CRACKS 4
const vec3 CAVE_FALL = vec3(-0.35, -1.0, 0.55);          // the way of the sun, for each metre down
const float CAVE_SKY = 24.0;
const float CAVE_FLOOR = 0.5;
// x from, x to, z, width
const vec4 CAVE_CRACK[4] = { vec4(32.0, 47.5, -3.2, 0.62), vec4(27.6, 44.4, -22.4, 0.62), vec4(33.6, 50.4, 6.4, 0.62), vec4(28.7, 32.4, -12.8, 0.56) };
const vec3 CAVE_GOLD = vec3(1.0, 0.74, 0.46);
global uniform vec4 under_hips;                          // the body of the cat as two balls: the middle, and the radius squared (air.gd)
global uniform vec4 under_chest;
global uniform vec4 under_cracks;                        // how bright each crack is: 0 = somebody stands on it, 1 = as always
const float CAVE_GAIN = 2.5;

// How much of the sun's disk p sees, 0..1. The sun never moves and comes through four straight cracks, so this is exact: the rim of the light is sharp below the boards and a paw wide on the floor.
// The shadow picture only says what stands between. Its boards have wider cracks (shell_sky.gd, _lid), so the raster of its filter lies where it is already dark here.
// more: softer by so many metres, for the coarse grid of the fog.
float cave_sun(vec3 p, float more) {
	float down = CAVE_SKY - p.y;
	vec2 q = p.xz - CAVE_FALL.xz * down;                                                      // where the ray has come through the boards
	float soft = max(down, 0.0) * 0.0068 + 0.012 + more;
	float lean = clamp(down, 0.0, 2.6) * 0.175;                                               // beams 1.1 m wide and 2.6 m deep, one every 6 m from 21 on: the low sun makes their shade broader
	float beam = abs(fract((q.x - 21.0 - lean) / 6.0 + 0.5) - 0.5) * 6.0 - 0.55 - lean;
	float share = smoothstep(-soft, soft, beam + (down < 2.6 ? soft : 0.0)), all = 0.0;
	for (int i = 0; i < CAVE_CRACKS; i++) {
		vec4 c = CAVE_CRACK[i];
		float d = q.y - c.z - 0.0825;                                                         // the boards are 30 cm thick
		if (abs(d) > 0.5 + soft) continue;
		float wide = c.w * 0.72 * smoothstep(-0.25, 0.9, min(q.x - c.x, c.y - q.x)) * (0.92 + 0.10 * sin(q.x * 2.3 + c.z) + 0.07 * sin(q.x * 7.1)) - 0.0825;          // the same as _bay() in shell_sky.gd
		all += (smoothstep(-soft, soft, d + wide) - smoothstep(-soft, soft, d - wide)) * step(0.0, wide) * min(under_cracks[i], 1.0);
	}
	return share * all;
}

// How much of the light from all sides the body of the cat leaves for n at p. It stands on everything here, and no lamp throws that shade: without it a cat hovers.
// The long names are on purpose: Godot writes a uniform of the shader in the place of a local variable with the same name.
float cave_cat(vec3 p, vec3 n) {
	vec3 to_hips = under_hips.xyz - p, to_chest = under_chest.xyz - p;
	float hips_far = dot(to_hips, to_hips) + 0.0001, chest_far = dot(to_chest, to_chest) + 0.0001;
	if (min(hips_far, chest_far) > 0.7) return 1.0;
	float hips_left = 1.0 - min(under_hips.w / hips_far, 1.0) * clamp(dot(to_hips, n) / sqrt(hips_far) * 1.1 + 0.15, 0.0, 1.0);
	return hips_left * (1.0 - min(under_chest.w / chest_far, 1.0) * clamp(dot(to_chest, n) / sqrt(chest_far) * 1.1 + 0.15, 0.0, 1.0));
}

// Light that comes from all sides onto n at p. Linear, the same measure as sky_up. It has a direction and a colour, as in a real room: warm from the strips on the floor, cool from the cracks and from the side that no sun reaches.
vec3 cave_light(vec3 p, vec3 n) {
	vec3 mid = vec3(clamp(p.x, 27.0, 45.0), 13.0, clamp(p.z, -15.0, 15.0)) - p;                // most light stands in the middle of the hall
	float to_mid = dot(n, mid) / sqrt(dot(mid, mid) + 9.0);
	vec3 all = mix(vec3(0.034, 0.040, 0.052), vec3(0.128, 0.122, 0.116), 0.5 + 0.5 * to_mid);
	all += vec3(0.020, 0.026, 0.036) * max(n.y, 0.0) + vec3(0.040, 0.027, 0.016) * max(-n.y, 0.0);
	// it gets darker where the hall ends, and in its corners
	// Keep the name distinct from the velvet and steam uniforms in the compiled shader.
	float cave_interior = smoothstep(16.0, 25.0, p.x) * smoothstep(60.0, 44.0, p.x) * smoothstep(32.0, 17.0, abs(p.z));
	all *= mix(0.60, 1.0, cave_interior);
	for (int i = 0; i < CAVE_CRACKS; i++) {
		vec4 c = CAVE_CRACK[i];
		float share = under_cracks[i] * (c.y - c.x) * 0.075;
		vec3 q = vec3(clamp(p.x, c.x - 8.2, c.y - 8.2), CAVE_FLOOR, c.z + 12.9) - p;          // the strip on the floor
		float r2 = dot(q, q);
		float f = max(0.22 + 0.78 * dot(q, n) / sqrt(r2 + 0.01), 0.0);
		all += CAVE_GOLD * share * f * 3.6 / (r2 + 7.0);
		q = vec3(clamp(p.x, c.x, c.y), CAVE_SKY, c.z) - p;                                    // the crack itself: a line of cool daylight
		r2 = dot(q, q);
		f = max(dot(q, n) / sqrt(r2 + 0.01), 0.0);
		all += vec3(0.74, 0.86, 1.0) * share * f * 5.2 / (r2 + 12.0);
	}
	return all * CAVE_GAIN * (0.20 + 0.80 * cave_cat(p, n));
}

// What a smooth surface sees of the hall when it looks along d: boards with the cracks in them, beams, walls, and the strips on the floor.
vec3 cave_mirror(vec3 p, vec3 d, float ro) {
	vec3 dull = cave_light(p, d);
	if (ro > 0.72) return dull;
	float blur = ro * ro * 1.6 + 0.004;
	vec3 seen;
	if (abs(d.y) < 0.02) seen = vec3(0.066, 0.058, 0.051);
	else {
		float far = ((d.y > 0.0 ? CAVE_SKY : CAVE_FLOOR) - p.y) / d.y;
		vec3 h = p + d * max(far, 0.0);
		vec2 out_ = max(vec2(18.0, -28.0) - h.xz, h.xz - vec2(54.0, 28.0));
		float wall = smoothstep(-1.0 - blur * far, 1.0 + blur * far, max(out_.x, out_.y));
		float soft = blur * max(far, 0.0) + 0.05;
		vec3 hit = d.y > 0.0 ? vec3(0.068, 0.054, 0.041) : vec3(0.100, 0.088, 0.074);
		if (d.y > 0.0) hit *= mix(1.0, 0.45, smoothstep(0.55 + soft, 0.55 - min(soft, 0.5), abs(fract((h.x - 18.0) / 6.0) - 0.5) * 6.0));
		for (int i = 0; i < CAVE_CRACKS; i++) {
			vec4 c = CAVE_CRACK[i];
			if (d.y < 0.0) { c.xy -= 8.2; c.z += 12.9; }
			float half_ = c.w * 0.5;
			float across = smoothstep(half_ + soft, max(half_ - soft, 0.0), abs(h.z - c.z)) * min(half_ / soft, 1.0);
			float along = smoothstep(c.x - soft, c.x + soft, h.x) * smoothstep(c.y + soft, c.y - soft, h.x);
			hit += (d.y > 0.0 ? vec3(9.0, 8.2, 6.9) : vec3(2.6, 1.98, 1.30)) * under_cracks[i] * across * along;
		}
		seen = mix(hit, vec3(0.066, 0.058, 0.051), wall);
	}
	return mix(seen * CAVE_GAIN, dull, smoothstep(0.42, 0.72, ro));
}
#endif
