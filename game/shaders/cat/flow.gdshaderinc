// A cat is a liquid: what the gap under a door does to it (src/cat/cat_squeeze.gd, src/goat/doors/). Used by every shader of the cat, at the end of its vertex step.
// All in the space of the cat: metres, the floor is y = 0, -z is ahead. The gap lies across the long axis. Every vertex sinks to the floor as far as it is flat there, and what has no room above goes to the sides.
uniform vec4 flat_gap = vec4(0.0);            // x, y: how flat it is behind and ahead of the gap: 0 a cat, 1 a rug, a little below 0 it shoots up.   z: the middle of the gap   w: how much the gap presses, 0..1
uniform vec4 flat_size = vec4(0.020, 0.006, 0.0, 0.0);      // half of its depth, its free height, z: how high a long arm bends up in its middle, w: how much longer the cat gets in the gap (metres)
uniform vec3 flat_sill = vec3(0.0);           // the board on the floor below the leaf: how high it is, where its middle lies, half of its width. The cat flows over it
uniform vec4 arm = vec4(0.0);             // one front paw is pulled out of its sleeve by so much (metres).   w: 1 the right one, -1 the left one, 0 none
uniform vec3 arm_at = vec3(0.0);          // where the bones have this paw
const float BIG_PAW = 1.35;
const float SLIT_FAR = 0.135;              // metres beside the leaf from where on it has its own height again
const float THICK = 0.11;                 // height of a cat that lies on its belly

// How much of its height is left at this place. swell: 0 in the gap .. 1 beside it, round like a drop that is pressed against a wall.
float high_at(float z, float on_head, out float swell) {
	float flat_ = mix(flat_gap.x, flat_gap.y, smoothstep(0.03, -0.03, z - flat_gap.z));
	float k = 1.0 - flat_ * mix(0.66, 0.42, on_head), d = clamp((abs(z - flat_gap.z) - flat_size.x) / SLIT_FAR, 0.0, 1.0);
	swell = mix(1.0, sqrt(d * (2.0 - d)), flat_gap.w);
	return mix(flat_size.y / THICK, k, swell);
}

float sill_at(float z) { return flat_sill.x * smoothstep(flat_sill.z + 0.03, flat_sill.z * 0.68, abs(z - flat_sill.y)); }

bool flows() { return flat_gap.w > 0.0 || flat_gap.x != 0.0 || flat_gap.y != 0.0 || arm.w != 0.0; }

// rest: the place in the rest pose. part: share of head, leg, tail. v, n, t: place, normal and lie of the fur, with the bones. Returns how much of the length of the fur is left.
float flow(vec3 rest, vec4 part, inout vec3 v, inout vec3 n, inout vec3 t) {
	if (!flows()) return 1.0;
	if (arm.w != 0.0 && part.y > 0.4 && rest.z < -0.02 && rest.x * arm.w > 0.0) {
		float s = clamp((0.124 - rest.y) / 0.080, 0.0, 1.0);        // 0 at the elbow .. 1 from the wrist on: between them the arm is drawn out like dough
		float much = smoothstep(0.05, 0.40, -arm.z);
		v = mix(v, arm_at + (v - arm_at) * BIG_PAW, much * smoothstep(0.70, 1.0, s));                 // a paw at the end of a long arm wants to be seen
		v.y = max(v.y - 0.062 * (1.0 - s) * smoothstep(0.0, 0.10, s) * much, min(v.y, 0.004));        // the elbow lies on the floor, or the arm would climb up behind the leaf
		v += vec3(arm.x * s * s, arm.y * s * s + flat_size.z * sin(3.14159 * s), arm.z * s);
	}
	float side = v.z < flat_gap.z ? -1.0 : 1.0, away = abs(v.z - flat_gap.z);
	v.z += side * flat_size.w * flat_gap.w * (1.0 - exp(-away / 0.05));
	float swell, k = high_at(v.z, part.x, swell), other, slope = (high_at(v.z + 0.004, part.x, other) - k) / 0.004;
	float wide = 1.0 + 0.42 * (1.0 - k) * (1.0 - part.z), high = max(v.y, 0.0);
	n = normalize(vec3(n.x / wide, n.y / k, n.z - clamp(high * slope / k, -3.0, 3.0) * n.y));
	t = normalize(vec3(t.x * wide, t.y * k + high * slope * t.z, t.z) + vec3(0.0, 0.0, 1e-5));
	v.y = (v.y > 0.0 ? v.y * k : v.y) + sill_at(v.z);
	v.x *= wide;
	return mix(0.16, 1.0, swell);
}
