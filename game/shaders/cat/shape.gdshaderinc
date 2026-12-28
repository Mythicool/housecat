// The shape of the cat as distance functions. Millimetres inside, metres outside. x to the right, y up, -z ahead, rest pose.
// The skin is modelled without fur: the coat adds 3 mm on the face and paws and up to 9 mm on the body.
// PART 0: the skin. PART 1: the same for the coat, without the bed of the nose and with a wider gap between the lips.
// map leaves the distances to trunk, front legs, hind legs and tail in more[0..3] for the bone weights, and in more[4] the distance to the
// head with its mouth shut.
// The joints (J_HEAD, B_HEAD ...) come from cat_body_bones.gd.

// --- the trunk: slices along z. x: z, y: top, z: bottom, w: half width.  TRUNK_WIDE: height of the widest place.
const int TRUNK_N = 11;
const vec4 TRUNK[TRUNK_N] = vec4[](
	vec4(-124, 218, 158, 32), vec4(-105, 235, 142, 40), vec4(-80, 243, 132, 44), vec4(-50, 241, 121, 48), vec4(-15, 237, 117, 51),
	vec4(20, 236, 119, 49), vec4(55, 238, 125, 44.5), vec4(90, 240, 132, 43), vec4(125, 238, 143, 44.5), vec4(150, 231, 154, 40), vec4(168, 217, 171, 28));
const float TRUNK_WIDE[TRUNK_N] = float[](183, 180, 178, 175, 173, 175, 180, 185, 190, 192, 194);

// --- the head: slices along z, measured from the middle between the eyes.
const int HEAD_N = 12;
const vec4 HEAD[HEAD_N] = vec4[](
	vec4(-24.0, -9.0, -20, 8.5), vec4(-21.5, -6.9, -24, 10.8), vec4(-18, -4.45, -27.5, 12.8), vec4(-13, -1.35, -30.5, 14.5), vec4(-8, 5.6, -32, 18),
	vec4(-3, 16.4, -32.2, 23.8), vec4(3, 24.5, -32.0, 29.5), vec4(12, 30.6, -31.8, 34.2), vec4(24, 32.1, -30.1, 36.0), vec4(36, 29.5, -26, 34.0), vec4(48, 22, -21, 29), vec4(57, 11, -14, 20));
const float HEAD_WIDE[HEAD_N] = float[](-14.5, -15.0, -16, -16, -13.5, -11, -9, -7, -6, -5, -4, -3);

const vec3 EYES = vec3(0.0, J_EYE.y, J_EYE.z);      // the middle between the eyes, origin of all head measures

// Smooth curve through the slices (cubic Hermite with uneven steps).
#define SLICES(NAME, N, TAB, WIDE) \
void NAME(float z, out vec4 s, out float wide) { \
	int i = 1; \
	for (int k = 2; k < N; k++) if (z > TAB[k - 1].x) i = k; \
	int a = max(i - 2, 0), b = i - 1, c = i, d = min(i + 1, N - 1); \
	float h = TAB[c].x - TAB[b].x, t = clamp((z - TAB[b].x) / h, 0.0, 1.0), t2 = t * t, t3 = t2 * t; \
	vec4 v0 = vec4(TAB[a].yzw, WIDE[a]), v1 = vec4(TAB[b].yzw, WIDE[b]), v2 = vec4(TAB[c].yzw, WIDE[c]), v3 = vec4(TAB[d].yzw, WIDE[d]); \
	vec4 m1 = (v2 - v0) / (TAB[c].x - TAB[a].x) * h, m2 = (v3 - v1) / (TAB[d].x - TAB[b].x) * h; \
	vec4 v = (2.0 * t3 - 3.0 * t2 + 1.0) * v1 + (t3 - 2.0 * t2 + t) * m1 + (3.0 * t2 - 2.0 * t3) * v2 + (t3 - t2) * m2; \
	s = vec4(z, v.xyz); \
	wide = v.w; \
}
SLICES(trunk_at, TRUNK_N, TRUNK, TRUNK_WIDE)
SLICES(head_at, HEAD_N, HEAD, HEAD_WIDE)

// Distance to an egg-shaped slice: half ellipses above and below the widest place. "round" closes the ends.
float egg(vec2 p, vec4 s, float wide, float less) {
	float up = p.y > wide ? s.y - wide : wide - s.z;
	vec2 q = vec2(p.x, p.y - wide), radii = max(vec2(s.w, up) - less, 0.5);
	// The distance estimate for a very flat ellipse can extend past its box near the whisker pads.
	vec2 outside = abs(q) - radii;
	return max(ell2(q, radii), max(outside.x, outside.y));
}

float trunk(vec3 p) {
	vec4 s;
	float wide, z = clamp(p.z, TRUNK[0].x, TRUNK[TRUNK_N - 1].x);
	trunk_at(z, s, wide);
	vec2 d = vec2(egg(p.xy, s, wide, 14.0), max(TRUNK[0].x - p.z, p.z - TRUNK[TRUNK_N - 1].x));
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - 14.0;
}

float head_base(vec3 h) {
	vec4 s;
	float wide, z = clamp(h.z, HEAD[0].x, HEAD[HEAD_N - 1].x);
	head_at(z, s, wide);
	// The last slice has a rounded cap. Inside the ellipse its depth along z
	// is just the bevel radius, otherwise the muzzle would grow through the nose.
	vec2 d = vec2(egg(h.xy, s, wide, 3.0), max(HEAD[0].x - h.z, h.z - HEAD[HEAD_N - 1].x));
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - 3.0;
}

// Below zero inside the leaf of the ear. "bowl" is below zero in the hollow in front of it.
float ear(vec3 e, out float bowl) {
	vec2 leaf = ear_leaf(e);
	// A rolled edge, thicker at the base than at the tip.
	float roll = smoothstep(-3.6, -1.1, leaf.y) * smoothstep(0.55, -0.35, leaf.y);
	float thick = mix(1.14, 0.84, smoothstep(5.0, 37.0, e.y)) + roll * mix(0.69, 0.49, smoothstep(21.0, 39.0, e.y));
	bowl = max(max(thick - leaf.x, e.z - 3.1), max(leaf.y + 1.0, -e.y - 7.0));
	return smax(smax(abs(leaf.x) - thick, leaf.y, 0.62), -e.y - 12.0, 1.0);
}

// --- groups of the body. Each one is kept, because the bone weights need to know what is near.
float g_trunk, g_head, g_front, g_hind, g_tail, g_full;

float eye_opening(vec3 h);

// The head with the mouth shut, without ears and eyes.
float head_full(vec3 q) {
	float d = head_base(q);
	d = smin(d, ell(q - vec3(24.0, -8.5, 7.5), vec3(11.0, 11.5, 15.6)), 4.0);          // cheekbone
	d = smin(d, ell(q - vec3(23.0, 5.5, 10.5), vec3(10.5, 12.0, 13.0)), 3.7);          // temple
	d = smin(d, ell(q - vec3(20.3, -16.3, 15.5), vec3(18.2, 15.0, 19.5)), 5.0);         // cheek
	d = smin(d, ell(q - vec3(15.3, 13.0, 1.1), vec3(11.4, 7.3, 9.2)), 3.8);            // brow
	d = smin(d, flat_cone(q, vec3(0.0, -1.4, -5.8), vec3(0.0, -10.3, -21.6), 7.0, 6.2, vec3(0, 1, 0), 0.65), 2.2);
	d = smin(d, ell(q - vec3(7.9, -15.4, -17.4), vec3(9.0, 7.5, 10.1)), 1.65);         // whisker pads
	d = smin(d, ell(q - vec3(0.0, -25.0, -15.7), vec3(9.2, 5.5, 8.5)), 1.6);           // chin
	d = smax(d, -cone(q, vec3(0.0, -14.6, -28.1), vec3(0.0, -19.0, -26.4), 0.7, 0.85), 0.55);
	return smin(d, ball(q - vec3(18.0, 0.0, 0.0), 12.3 * EYE_BIG), 1.4);                           // lids over the eyeball
}

// The gap between the lips ends at the corner of the mouth. Behind the lips is a room for tongue and teeth.
float lip_gap(vec3 q, float wide) { return max(abs(q.y - mouth_line(q)) - wide, mouth_back(q)); }
float mouth_room(vec3 q) { return ell(q - vec3(0.0, -17.7, -8.5), vec3(9.0, 5.6, 12.0)); }

float skull(vec3 q) {
	float d = head_full(q);
	g_full = d;
	d = smax(d, -lip_gap(q, PART == 1 ? 0.62 : 0.24), 0.12);
	if (PART == 0) d = smax(d, -max(nose_outline(q.xy) + 0.14, q.z + 18.0), 0.35);                 // a bed for the leather of the nose
	return smax(d, -mouth_room(q), 0.9);
}

// How much a place of the head moves with the lower jaw: all below the gap of the mouth, and less and less towards the ear and the throat.
float jaw_share(vec3 h) {
	float over = h.y - mouth_line(h), back = mouth_back(h);
	float hinge = mix(smoothstep(6.5, -10.0, over), step(over, 0.0), smoothstep(0.0, -5.5, back));
	float neck = smoothstep(20.0, -7.0, h.z);
	return hinge * neck * smoothstep(25.0, 9.0, h.x);
}

float head(vec3 h) {
	vec3 q = vec3(abs(h.x), h.yz);
	float d = skull(q);
	vec3 e = q - vec3(18.0, 0.0, 0.0);
	float bowl, leaf = ear(to_ear(q), bowl);
	d = smin(smax(d, -bowl, 1.0), leaf, 1.6);
	d = max(d, -ball(e, 10.9 * EYE_BIG));                                                          // room for the eyeball
	return smax(d, -eye_opening(e), 0.5);
}

float eye_opening(vec3 e) {
	vec3 k = eye_space(e);
	vec2 u = k.xy / max(k.z, 2.0) * 10.5;
	// Extend the opening towards the muzzle just below the tear duct.
	float tear = smoothstep(1.0, -5.0, u.x) * smoothstep(0.0, -5.0, u.y);
	float d = max(u.y - lid_up(u.x), lid_down(u.x) - u.y) * 0.75;
	return max(smax(d, abs(u.x + 0.2) - EYE_WIDE + 0.45, 0.8) * EYE_BIG, max(-k.z, length(e) - (15.0 + 1.4 * tear) * EYE_BIG));
}

float front_leg(vec3 q) {
	float d = flat_cone(q, vec3(21, 233, -86), vec3(32, 190, -121), 12.0, 16.0, normalize(vec3(1, 0.25, 0)), 0.72);     // shoulder blade
	d = smin(d, flat_cone(q, vec3(33, 186, -120), vec3(36, 130, -72), 17.5, 14.5, vec3(1, 0, 0), 0.85), 5.0);           // upper arm
	d = smin(d, flat_cone(q, vec3(26, 212, -62), vec3(35, 138, -60), 16.0, 12.5, vec3(1, 0, 0), 0.75), 5.0);            // triceps
	d = smin(d, cone(q, J_FOREARM + vec3(0, 2, 2), J_HAND + vec3(0, 4, 0), 13.5, 8.5), 4.0);
	d = smin(d, ell(q - vec3(37.0, 111.0, -72.5), vec3(13.2, 28.5, 15.0)), 4.0);                                        // muscle below the elbow
	d = smin(d, cone(q, J_HAND + vec3(0, 2, 0), J_TOES + vec3(0, 4, 2), 9.0, 11.0), 3.0);
	return d;
}

// The middle pair lead, the inside toe of that pair a little farther.
// x runs from -1.5 (towards the other paw) to 1.5. Match CatBodyExtras._claws.
vec3 digit(float x) {
	float middle = abs(x) < 1.0 ? 1.0 : 0.0;
	return vec3(x * 7.65, 7.65 + 0.60 * middle, -14.2 - 5.85 * middle + 0.66 * x);
}

// The bare pads under a paw. q: from the middle of the paw on the floor.
float pads(vec3 q) {
	vec3 p = vec3(abs(q.x), q.yz);
	// Two small lobes at the front, three at the heel, with a soft waist between them.
	float d = ell(p - vec3(2.45, 3.4, -2.2), vec3(4.1, 3.0, 4.9));
	d = smin(d, ell(p - vec3(5.7, 3.4, 3.4), vec3(4.2, 3.0, 4.9)), 0.92);
	d = smin(d, ell(p - vec3(0.0, 3.35, 4.0), vec3(3.7, 2.95, 5.6)), 0.57);
	if (p.z < -5.0) {
		float side = q.x < 0.0 ? -1.0 : 1.0;
		vec3 a = digit(0.5 * side), b = digit(1.5 * side);
		vec2 inner = q.xz - a.xz - vec2(0.0, 3.3);
		vec2 outer = q.xz - b.xz - vec2(-0.75 * side, 2.8);
		// The long axis of the outside pad points a little inwards at its tip.
		outer.x -= side * 0.26 * outer.y;
		d = min(d, ell(vec3(inner.x, q.y - 3.40, inner.y), vec3(3.20, 3.00, 4.35)));
		d = min(d, ell(vec3(outer.x, q.y - 3.35, outer.y), vec3(3.0, 2.95, 4.15)));
	}
	return d;
}

// A high palm slopes forward to the four knuckles. Each toe narrows past
// its knuckle so even the tips of the short fur follow the scalloped edge.
float paw(vec3 q, float back, float leg) {
	// The entire paw lies within 24 mm of this point. Beyond a second
	// 36 mm of clearance it cannot affect a skin sample or a leg weight.
	float bound = length(q - vec3(0.0, 11.5, -5.5)) - 24.0;
	if (bound > 36.0) return smin(leg, bound, 2.6);
	float d = ell(q - vec3(0.0, 12.7, back), vec3(13.7, 11.0, 12.8));
	for (int i = 0; i < 4; i++) {
		float x = float(i) - 1.5, middle = abs(x) < 1.0 ? 1.0 : 0.0;
		vec3 c = digit(x);
		vec3 a = vec3(x * 5.0, 13.2 + 2.4 * middle, back - 1.5);
		vec3 b = vec3(x * 7.15, 12.6 + 2.7 * middle, c.z + 6.2);
		float toe = smin(cone(q, a, b, 6.6, 5.65), cone(q, b, c, 5.65, 4.9), 0.75);
		toe = smin(toe, ell(q - c, vec3(4.95, 5.85, 5.25)), 0.60);
		d = smin(d, toe, 0.40);
	}
	// Join the wrist before adding the bare pads. Blending it in afterwards
	// pushed the sole below the pad and left hair growing across its middle.
	d = smin(d, leg, 2.6);
	d = smax(d, 2.45 - q.y, 0.68);
	return smin(d, pads(q), 0.45);
}

float hind_leg(vec3 q) {
	float d = flat_cone(q, vec3(25, 194, 130), vec3(38, 132, 78), 36.0, 21.0, vec3(1, 0, 0), 0.68);                        // thigh
	d = smin(d, flat_cone(q, vec3(24, 187, 148), vec3(36, 115, 113), 28.0, 16.2, vec3(1, 0, 0), 0.78), 8.0);            // hamstrings
	d = smin(d, cone(q, J_SHIN + vec3(-3.0, -1, 3), J_HOCK + vec3(0, 3, -1), 16.5, 9.7), 6.7);
	d = smin(d, flat_cone(q, vec3(38, 119, 107), vec3(35, 77, 152), 15.1, 6.25, vec3(1, 0, 0), 0.8), 4.0);              // calf
	d = smin(d, cone(q, J_HOCK, vec3(35, 74, 155), 8.8, 6.2), 2.8);                                                     // heel
	d = smin(d, cone(q, J_HOCK + vec3(0, -2, 0), J_FOOT + vec3(0, 4, 2), 9.6, 10.5), 3.3);
	return d;
}

float tail(vec3 p) {
	// The end is rounded under the guard hairs, with a much gentler taper
	// along the free part than where the tail springs from the hips.
	vec3 a = J_TAIL1 + vec3(0.0, -2.0, -12.0), b = J_TAIL1 + TAIL_STEP * 1.6, c = J_TAIL1 + TAIL_STEP * 7.86;
	return smin(cone(p, a, b, 16.8, 10.7), cone(p, b, c, 10.7, 7.1), 1.0);
}

float body(vec3 p) {
	vec3 q = vec3(abs(p.x), p.yz);
	float d = trunk(p);
	d = smin(d, ell(p - vec3(0, 177, -116), vec3(32, 27, 22)), 5.0);                    // breast
	d = smin(d, ell(p - vec3(0, 193, 142), vec3(41.5, 39, 39.5)), 7.0);                // rump
	d = smin(d, ell(p - vec3(0, 133, 63), vec3(24.5, 14.5, 38)), 5.0);                  // loose belly skin
	g_trunk = d;
	float neck = cone(p, vec3(0, 202, -104), EYES + vec3(0, -14, 44), 42.5, 33.5);
	neck = smin(neck, cone(p, vec3(0, 177, -116), EYES + vec3(0, -24, 27), 26.0, 25.5), 5.0);
	g_trunk = smin(g_trunk, neck, 7.0);
	g_head = head(p - EYES);
	g_front = front_leg(q);
	g_front = paw(q - vec3(J_TOES.x, 0.0, J_TOES.z), 2.0, g_front);
	g_front = smin(g_front, ell(q - vec3(J_HAND.x - 9.0, 27.0, J_HAND.z - 4.0), vec3(3.4, 4.6, 4.0)), 0.6);          // dew claw
	g_front = smin(g_front, ell(q - vec3(J_HAND.x, 33.0, J_HAND.z + 7.0), vec3(3.6, 4.0, 3.0)), 0.6);               // pad of the wrist
	g_hind = hind_leg(q);
	g_hind = paw(q - vec3(J_FOOT.x, 0.0, J_FOOT.z), -2.0, g_hind);
	g_tail = tail(p);
	d = smin(g_trunk, g_front, 7.0);
	d = smin(d, g_hind, 9.0);
	d = smin(d, g_tail, 6.0);
	return smin(d, g_head, 4.0);
}

float map(vec3 p) {
	float d = body(p * 1000.0);
	more[0] = g_trunk;
	more[1] = g_front;
	more[2] = g_hind;
	more[3] = g_tail;
	more[4] = g_full;
	return d * 0.001;
}

// ---------------------------------------------------------------------------------------------------------------------------------
// What every point of the skin knows: bone weights, lie and length of the fur, masks.
// o.color: r fur length / 30 mm, g paler coat, b bare skin (pads, mouth), a tabby pattern displacement
// o.custom0: rest place in metres, w how flat the fur lies.  o.custom1: how much head, leg, tail, w 0 deep in a furrow .. 1 open

float gate(float half_width, float x) { return smoothstep(-half_width, half_width, x); }

// Shares "amount" between bone a (before the joint) and what follows. Returns the rest for the next joint.
float share(int bone, float amount, float beyond) {
	weight_of[bone] += amount * (1.0 - beyond);
	return amount * beyond;
}

void weigh_spine(vec3 p, float amount) {
	float r = share(B_HIPS, amount, gate(20.0, J_SPINE1.z - p.z));
	r = share(B_SPINE1, r, gate(20.0, J_SPINE2.z - p.z));
	r = share(B_SPINE2, r, gate(20.0, J_SPINE3.z - p.z));
	r = share(B_SPINE3, r, gate(20.0, J_CHEST.z - p.z));
	r = share(B_CHEST, r, gate(20.0, dot(p - J_NECK1, normalize(vec3(0.0, 0.70, -0.71)))));
	r = share(B_NECK1, r, gate(18.0, dot(p - J_NECK2, normalize(vec3(0.0, 0.52, -0.85)))));
	r = share(B_NECK2, r, gate(11.0, dot(p - J_HEAD - vec3(0.0, 0.0, -3.0), normalize(vec3(0.0, 0.42, -0.90)))));
	weight_of[B_HEAD] += r;
}

void weigh_front(vec3 q, int side, float amount) {
	float r = share(B_SCAPULA_L + side, amount, gate(38.0, J_UPPERARM.y - q.y));
	r = share(B_UPPERARM_L + side, r, gate(39.0, dot(q - J_FOREARM, normalize(vec3(0.0, -0.94, 0.34)))));
	r = share(B_FOREARM_L + side, r, gate(7.0, dot(q - J_HAND, normalize(vec3(0.0, -0.98, -0.18)))));
	r = share(B_HAND_L + side, r, gate(5.0, dot(q - J_TOES, normalize(vec3(0.0, -0.45, -0.89)))));
	weight_of[B_TOES_L + side] += r;
}

void weigh_hind(vec3 q, int side, float amount) {
	float r = share(B_THIGH_L + side, amount, gate(64.0, dot(q - J_SHIN, normalize(vec3(0.0, -1.0, -0.02)))));
	// Bisect the shin and metatarsus so the folded hock keeps its width.
	r = share(B_SHIN_L + side, r, gate(21.0, dot(q - J_HOCK, normalize(vec3(0.0, -1.0, 0.28)))));
	r = share(B_HOCK_L + side, r, gate(5.0, dot(q - J_FOOT, normalize(vec3(0.0, -0.45, -0.89)))));
	weight_of[B_FOOT_L + side] += r;
}

void weigh_tail(vec3 p, float amount) {
	float s = dot(p - J_TAIL1, TAIL_STEP) / dot(TAIL_STEP, TAIL_STEP);
	for (int i = 0; i < 7; i++) amount = share(B_TAIL1 + i, amount, gate(0.45, s - float(i + 1)));
	weight_of[B_TAIL8] += amount;
}

void paint(inout Point o) {
	vec3 p = o.p * 1000.0, n = o.n, q = vec3(abs(p.x), p.yz), h = q - EYES;
	vec3 nq = vec3(p.x < 0.0 ? -n.x : n.x, n.yz);
	g_trunk = more[0];
	g_front = more[1];
	g_hind = more[2];
	g_tail = more[3];
	float shade = smoothstep(0.30, 0.92, sky);
	int right = p.x > 0.0 ? 1 : 0;
	float apart = smoothstep(0.0, 11.0, q.x);

	// who moves this point
	float front = gate(18.0, g_trunk - g_front) * smoothstep(0.0, -46.0, p.z);
	front = mix(front, 1.0, smoothstep(119.0, 98.0, p.y) * step(p.z, 0.0)) * apart;
	// Share the bend with the ribs down to just above the wrist. At the
	// elbow, catch a little more of the inner leg and ease the pull at
	// the back so the coat doesn't turn inside out when the paw tucks.
	float elbow = smoothstep(165.0, 110.0, p.y);
	float blade = smoothstep(4.0, 42.0, q.x + 3.0 * elbow * apart) * smoothstep(-172.0, -112.0, p.z);
	float reach = smoothstep(247.0, 105.0, p.y) * smoothstep(0.0, mix(-90.0, -114.0, elbow), p.z);
	float foreleg = mix(front, blade * reach, smoothstep(54.0, 103.0, p.y));
	// Spread the bend farther back at knee height. A narrow transition
	// folds the coat layers into the shin when the paw tucks under.
	float thigh_span = mix(150.0, 106.0, smoothstep(119.0, 179.0, p.y));
	float flank = smoothstep(0.0, 38.0, q.x) * smoothstep(226.0, 101.0, p.y) * smoothstep(0.0, thigh_span, p.z);
	float hind = mix(flank, gate(36.0, g_trunk - g_hind) * smoothstep(0.0, 58.0, p.z), 0.30 * smoothstep(36.0, 9.0, q.x));
	hind = mix(hind, 1.0, smoothstep(120.0, 61.0, p.y) * smoothstep(10.0, 66.0, p.z)) * apart;
	float tail_ = gate(5.0, min(g_trunk, g_hind) - g_tail) * smoothstep(158.0, 176.0, p.z);
	hind *= 1.0 - tail_;
	vec3 e = to_ear(h);
	float bowl, leaf = ear(e, bowl);
	float ear_ = smoothstep(3.0, 0.5, leaf) * smoothstep(-2.0, 13.0, e.y);
	float rest = (1.0 - foreleg) * (1.0 - hind) * (1.0 - tail_);
	weigh_spine(p, rest * (1.0 - ear_));
	float chew = jaw_share(h);
	weight_of[B_JAW] = weight_of[B_HEAD] * chew;
	weight_of[B_HEAD] *= 1.0 - chew;
	weight_of[B_EAR_L + right] += rest * ear_;
	weigh_front(q, right * 5, foreleg);
	weigh_hind(q, right * 4, hind);
	weigh_tail(p, tail_);

	float head_ = gate(14.0, dot(p - J_HEAD - vec3(0.0, 0.0, 6.0), normalize(vec3(0.0, 0.45, -0.89)))) * rest;
	// a coat fills the creases between the muscles: away from face and paws it follows a softer shape than the skin
	n = normalize(mix(n, soft, 0.9 * (1.0 - 0.8 * head_) * smoothstep(18.0, 60.0, p.y) * (1.0 - 0.6 * tail_)));
	nq = vec3(p.x < 0.0 ? -n.x : n.x, n.yz);
	o.n = n;
	float under = smoothstep(-0.25, -0.85, n.y);

	// the lie of the fur: back along the body, more and more down towards the legs, so that no border shows between body and leg
	float fall = smoothstep(236.0, 128.0, p.y);
	vec3 lie = normalize(vec3(0.0, mix(-0.22, -0.62, fall) * abs(n.x), 1.0));
	lie = mix(lie, vec3(0.0, -1.0, 0.45), smoothstep(-0.2, -0.8, n.z) * step(p.z, -90.0));
	vec3 ahead = h - vec3(0.0, -8.0, -44.0);
	vec3 on_head = normalize(ahead) + vec3(0.0, -0.35, 0.15) * smoothstep(16.0, 30.0, h.x) * smoothstep(8.0, -10.0, h.y);
	lie = mix(lie, normalize(on_head), head_);
	vec3 ear_y = ear_axes()[1];
	lie = mix(lie, ear_y, ear_);
	vec3 down_front = mix(vec3(0.0, -0.32, 0.95), vec3(0.0, -1.0, 0.25), smoothstep(228.0, 128.0, p.y));
	down_front = mix(down_front, vec3(0.0, -0.75, -0.65), smoothstep(34.0, 16.0, p.y));
	down_front = mix(down_front, vec3(0.0, -0.25, -1.0), clamp(smoothstep(20.0, 8.0, p.y) + smoothstep(-90.0, -100.0, p.z) * step(p.y, 30.0), 0.0, 1.0));
	// the hair turns over a wider strip than the skin moves, or the light would draw a border
	lie = mix(lie, normalize(down_front), max(front, gate(34.0, g_trunk - g_front) * step(p.z, 0.0) * apart) * (1.0 - head_));
	vec3 down_hind = mix(vec3(0.0, -0.28, 0.96), vec3(0.0, -0.72, 0.69), smoothstep(206.0, 107.0, p.y));
	down_hind = mix(down_hind, vec3(0.0, -1.0, -0.2), smoothstep(80.0, 60.0, p.y));
	down_hind = mix(down_hind, vec3(0.0, -0.25, -1.0), clamp(smoothstep(20.0, 8.0, p.y) + smoothstep(126.0, 116.0, p.z) * step(p.y, 30.0), 0.0, 1.0));
	lie = mix(lie, normalize(down_hind), max(hind, gate(40.0, g_trunk - g_hind) * step(0.0, p.z) * apart * (1.0 - tail_)));
	lie = mix(lie, normalize(TAIL_STEP), tail_);
	if (p.x < 0.0) lie.x = -lie.x;

	// round the eyes the hair turns away from the slit
	vec3 from_eye = h - vec3(18.0, 0.0, 0.0);
	float eye_edge = length(from_eye) / EYE_BIG;
	vec3 away = from_eye - nq * dot(from_eye, nq);
	if (p.x < 0.0) away.x = -away.x;
	o.along = normalize(lie + away / max(length(away), 0.01) * 1.7 * smoothstep(19.0, 12.0, eye_edge) * head_);

	// the length of the fur, millimetres
	float len = mix(16.5, 22.0, under * smoothstep(-120.0, -60.0, p.z));
	len = mix(len, 19.0, smoothstep(-90.0, -130.0, p.z));
	float on_face = mix(4.0, 11.0, smoothstep(-20.0, 10.0, h.z));
	on_face = mix(on_face, 23.0, smoothstep(-2.0, 24.0, h.z) * smoothstep(13.0, 27.0, h.x) * smoothstep(14.0, -6.0, h.y));
	on_face = mix(on_face, 19.0, smoothstep(18.0, 46.0, h.z));
	on_face = mix(on_face, 9.0, smoothstep(-20.0, -30.0, h.y) * smoothstep(-16.0, 0.0, h.z));
	on_face = mix(on_face, 1.6, smoothstep(18.0, 12.0, eye_edge));
	// Shorter hair on the bridge keeps the inner corner clear as the eye opens.
	vec3 duct = (h - vec3(10.0, -4.8, -13.0)) / vec3(7.8, 5.6, 7.8);
	on_face = mix(on_face, 1.1, smoothstep(1.0, 0.1, dot(duct, duct)));
	on_face = mix(0.75, on_face, smoothstep(0.3, 5.6, nose_border(h)));
	// The dense short coat over each pad lets the whiskers stand clear.
	vec3 pad = (h - vec3(13.0, -14.0, -24.0)) / vec3(10.0, 6.6, 12.0);
	on_face = mix(on_face, min(on_face, 2.40), smoothstep(1.0, 0.32, dot(pad, pad)) * smoothstep(-18.0, -15.2, h.y));
	// Short down on the upper lip, longer on the chin and towards the
	// corners. Leave the hair above the seam to fill the whisker pads.
	float seam = h.y - mouth_line(h);
	float muzzle = smoothstep(13.7, 7.1, h.x) * smoothstep(-11.0, -17.0, h.z);
	float trim = mix(1.16, 0.81, smoothstep(-0.5, 0.5, seam)) + 0.46 * smoothstep(2.0, 10.0, h.x);
	trim += 0.44 * smoothstep(0.4, 2.8, seam);
	on_face = mix(on_face, min(on_face, trim), muzzle * smoothstep(4.1, 0.8, abs(seam)));
	len = mix(len, on_face, head_);
	float leg_len = mix(mix(6.0, 10.0, smoothstep(20.0, 60.0, p.y)), 15.0, smoothstep(90.0, 170.0, p.y));
	leg_len = mix(leg_len, 20.5, hind * smoothstep(0.15, 0.75, n.z) * smoothstep(84.0, 118.0, p.y));          // soft trousers behind the thighs
	leg_len = mix(leg_len, 4.5, smoothstep(26.0, 14.0, p.y));
	len = mix(len, leg_len, max(front, hind));
	float tip = smoothstep(199.0, 269.0, p.z - J_TAIL1.z);
	len = mix(len, mix(17.0, 11.0, tip), tail_);
	float near_ear = max(ear_, smoothstep(5.0, 1.5, leaf) * smoothstep(-9.0, -3.0, e.y) * head_);
	len = mix(len, mix(8.5, 3.4, clamp(e.y / (0.8 * EAR_LONG), 0.0, 1.0)), near_ear);

	// how flat it lies: 0 plush, 1 close to the skin
	float flat_ = mix(0.42, 0.25, under);
	flat_ = mix(flat_, mix(0.90, 0.40, smoothstep(-14.0, 20.0, h.z)), head_);
	flat_ = mix(flat_, mix(0.85, 0.50, smoothstep(60.0, 170.0, p.y)), max(front, hind));
	flat_ = mix(flat_, mix(0.41, 0.68, tip), tail_);
	flat_ = mix(flat_, mix(0.70, 0.95, clamp(e.y / 20.0, 0.0, 1.0)), near_ear);

	// bare skin. The exact borders are drawn by the shaders (bare_at), here only what they cannot see
	float mouth = smoothstep(-0.8, -2.0, more[4]) * smoothstep(-10.0, -12.0, h.y) * head_;       // deeper than the lips
	vec3 sole_at = p.z < 0.0 ? vec3(J_TOES.x, 0.0, J_TOES.z) : vec3(J_FOOT.x, 0.0, J_FOOT.z);
	float sole = p.y <= 8.0 ? smoothstep(0.7, 0.2, pads(q - sole_at)) * smoothstep(0.35, -0.1, n.y) : 0.0;
	len *= mix(0.45, 1.0, mix(shade, 1.0, smoothstep(4.0, 12.0, len)));
	len *= (1.0 - max(mouth, sole)) * mix(0.20, 1.0, smoothstep(2.8, 6.0, p.y));

	// paler places
	float pale = under * 0.9 + smoothstep(-0.1, -0.8, n.z) * smoothstep(-95.0, -125.0, p.z) * smoothstep(235.0, 200.0, p.y) * 0.7;
	pale = mix(pale, smoothstep(-3.0, -15.0, h.y) * smoothstep(8.0, -14.0, h.z) + smoothstep(-22.0, -30.0, h.y), head_);
	pale = mix(pale, clamp(-nq.x * 0.9, 0.0, 1.0), max(front, hind));
	// The broad bends in the stripes are fixed at the roots. Sample them once at
	// mesh generation, leaving the sharp edges and coat colour to the material.
	float wob = noise(p * 0.030) + 0.50 * noise(p * 0.085 + 7.0);
	o.color = vec4(len / 30.0, clamp(pale, 0.0, 1.0), max(mouth, sole), 0.5 + wob / 3.0);
	o.custom0 = vec4(o.p, flat_);
	o.custom1 = vec4(head_, max(front, hind), tail_, shade);
}
