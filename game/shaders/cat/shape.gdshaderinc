// The shape of the cat as distance functions. Millimetres inside, metres outside. x to the right, y up, -z ahead, rest pose.
// The skin is modelled without fur: the coat adds 3 mm on the face and paws and up to 9 mm on the body.
// PART 0: the skin. PART 1: the same for the coat, without the bed of the nose and with a wider gap between the lips.
// map leaves the distances to trunk, front legs, hind legs and tail in more[0..3] for the bone weights, and in more[4] the distance to the
// head with its mouth shut.
// The joints (J_HEAD, B_HEAD ...) come from cat_body_bones.gd.

// --- the trunk: slices along z. x: z, y: top, z: bottom, w: half width.  TRUNK_WIDE: height of the widest place.
const int TRUNK_N = 11;
const vec4 TRUNK[TRUNK_N] = vec4[](
	vec4(-124, 217, 157, 35), vec4(-105, 233, 138.5, 43), vec4(-80, 242, 126.5, 47.5), vec4(-50, 241, 118, 49.5), vec4(-15, 237, 116.5, 51.5),
	vec4(20, 236, 117, 51.5), vec4(55, 237, 123, 49.5), vec4(90, 239, 129.5, 47.5), vec4(125, 238, 145, 45), vec4(150, 231, 153, 40), vec4(168, 218, 170, 28));
const float TRUNK_WIDE[TRUNK_N] = float[](182, 178, 176, 172, 170, 171, 176, 184, 190, 192, 194);

// --- the head: slices along z, measured from the middle between the eyes.
const int HEAD_N = 12;
const vec4 HEAD[HEAD_N] = vec4[](
	vec4(-24.0, -7.6, -17, 8), vec4(-21.5, -4.4, -22, 10.5), vec4(-18, -1.6, -26, 12.5), vec4(-13, 1.8, -29, 15), vec4(-8, 6.2, -30.5, 18),
	vec4(-3, 13.8, -31, 22.5), vec4(3, 21.8, -31, 27), vec4(12, 27.6, -31, 31.5), vec4(24, 29.4, -29, 33.5), vec4(36, 27.2, -26, 32), vec4(48, 20.5, -21, 27.5), vec4(57, 11, -14, 19.5));
const float HEAD_WIDE[HEAD_N] = float[](-12.5, -14.5, -16, -16, -13.5, -11, -9, -7, -6, -5, -4, -3);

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
	return ell2(vec2(p.x, p.y - wide), max(vec2(s.w, up) - less, 0.5));
}

float trunk(vec3 p) {
	vec4 s;
	float wide, z = clamp(p.z, TRUNK[0].x, TRUNK[TRUNK_N - 1].x);
	trunk_at(z, s, wide);
	float d = egg(p.xy, s, wide, 14.0);
	return length(vec2(max(d, 0.0), p.z - z)) + min(d, 0.0) - 14.0;
}

float head_base(vec3 h) {
	vec4 s;
	float wide, z = clamp(h.z, HEAD[0].x, HEAD[HEAD_N - 1].x);
	head_at(z, s, wide);
	float d = egg(h.xy, s, wide, 3.0);
	return length(vec2(max(d, 0.0), h.z - z)) + min(d, 0.0) - 3.0;
}

// Below zero inside the leaf of the ear. "bowl" is below zero in the hollow in front of it.
float ear(vec3 e, out float bowl) {
	vec2 leaf = ear_leaf(e);
	bowl = max(max(1.0 - leaf.x, e.z - 2.5), max(leaf.y + 1.0, -e.y - 7.0));
	return smax(smax(abs(leaf.x) - 1.05, leaf.y, 0.45), -e.y - 12.0, 1.0);
}

// --- groups of the body. Each one is kept, because the bone weights need to know what is near.
float g_trunk, g_head, g_front, g_hind, g_tail, g_full;

float eye_opening(vec3 h);

// The head with the mouth shut, without ears and eyes.
float head_full(vec3 q) {
	float d = head_base(q);
	d = smin(d, ell(q - vec3(24.0, -9.0, 8.0), vec3(10.0, 11.0, 15.0)), 3.0);           // cheekbone
	d = smin(d, ell(q - vec3(23.0, 4.0, 11.0), vec3(9.0, 11.0, 12.0)), 2.5);            // temple
	d = smin(d, ell(q - vec3(21.0, -16.5, 17.5), vec3(16.5, 14.0, 17.5)), 4.0);         // cheek
	d = smin(d, ell(q - vec3(14.0, 15.0, 3.0), vec3(9.5, 5.5, 8.0)), 3.0);              // brow
	d = smin(d, flat_cone(q, vec3(0.0, 0.6, -5.0), vec3(0.0, -7.4, -20.6), 8.2, 5.4, vec3(0, 1, 0), 0.72), 2.4);  // bridge of the nose
	d = smin(d, ell(q - vec3(7.0, -14.2, -17.0), vec3(7.8, 6.8, 9.7)), 1.2);            // whisker pads
	d = smin(d, ell(q - vec3(0.0, -23.6, -14.0), vec3(7.4, 5.2, 8.2)), 1.0);            // chin
	d = smax(d, -cone(q, vec3(0.0, -12.0, -28.5), vec3(0.0, -19.0, -26.5), 1.0, 1.0), 0.8);  // cleft of the upper lip
	return smin(d, ball(q - vec3(18.0, 0.0, 0.0), 12.3 * EYE_BIG), 1.4);                           // lids over the eyeball
}

// The gap between the lips ends at the corner of the mouth. Behind the lips is a room for tongue and teeth.
float lip_gap(vec3 q, float wide) { return max(abs(q.y - mouth_line(q)) - wide, mouth_back(q)); }
float mouth_room(vec3 q) { return ell(q - vec3(0.0, -17.7, -8.5), vec3(9.0, 5.6, 12.0)); }

float skull(vec3 q) {
	float d = head_full(q);
	g_full = d;
	d = smax(d, -lip_gap(q, PART == 1 ? 0.62 : 0.24), 0.12);
	if (PART == 0) d = smax(d, -max(nose_outline(q.xy) - 0.05, q.z + 18.0), 0.35);                 // a bed for the leather of the nose
	return smax(d, -mouth_room(q), 0.9);
}

// How much a place of the head moves with the lower jaw: all below the gap of the mouth, and less and less towards the ear and the throat.
float jaw_share(vec3 h) {
	float over = h.y - mouth_line(h), back = mouth_back(h);
	return mix(smoothstep(9.0, -9.0, over), step(over, 0.0), smoothstep(0.0, -7.0, back)) * smoothstep(29.0, 5.0, back);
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
	float d = max(u.y - lid_up(u.x), lid_down(u.x) - u.y) * 0.75;
	return max(smax(d, abs(u.x + 0.2) - EYE_WIDE + 0.45, 0.8) * EYE_BIG, max(-k.z, length(e) - 15.0 * EYE_BIG));
}

float front_leg(vec3 q) {
	float d = flat_cone(q, vec3(21, 233, -86), vec3(34, 190, -124), 12.0, 17.0, normalize(vec3(1, 0.25, 0)), 0.72);     // shoulder blade
	d = smin(d, flat_cone(q, vec3(36, 186, -124), vec3(36, 130, -72), 19.0, 14.5, vec3(1, 0, 0), 0.85), 5.0);           // upper arm
	d = smin(d, flat_cone(q, vec3(26, 212, -62), vec3(35, 138, -60), 16.0, 12.5, vec3(1, 0, 0), 0.75), 5.0);            // triceps
	d = smin(d, cone(q, J_FOREARM + vec3(0, 2, 2), J_HAND + vec3(0, 4, 0), 15.0, 7.8), 4.0);
	d = smin(d, ell(q - vec3(37.0, 106.0, -73.0), vec3(13.8, 29.0, 15.2)), 5.0);                                         // muscle below the elbow
	d = smin(d, cone(q, J_HAND, J_TOES + vec3(0, 4, 2), 8.6, 11.0), 2.5);
	return d;
}

// The bare pads under a paw. q: from the middle of the paw on the floor.
float pads(vec3 q) {
	q.x = abs(q.x);
	float d = ell(q - vec3(0.0, 3.2, 0.0), vec3(6.8, 2.9, 5.8));
	d = smin(d, ell(q - vec3(5.0, 3.2, 3.6), vec3(4.6, 2.8, 4.8)), 0.6);
	d = min(d, ell(q - vec3(3.7, 3.2, -17.6), vec3(3.7, 2.8, 5.0)));
	return min(d, ell(q - vec3(10.4, 3.2, -11.8), vec3(3.5, 2.8, 4.8)));
}

// Four bent toes on a round palm. They melt into each other: under the fur one sees only shallow furrows near the front.
float paw(vec3 q, float back) {
	float d = ell(q - vec3(0.0, 12.5, back), vec3(14.2, 10.6, 13.0));
	for (int i = 0; i < 4; i++) {
		float x = float(i) - 1.5, far = abs(x) < 1.0 ? 1.0 : 0.0;
		vec3 a = vec3(x * 5.6, 13.5 + 2.0 * far, back - 1.0), b = vec3(x * 6.9, 11.6 + 2.6 * far, -8.5 - 5.0 * far), c = vec3(x * 7.2, 7.4, -14.2 - 6.0 * far);
		float toe = smin(cone(q, a, b, 6.8, 6.6), cone(q, b, c, 6.6, 6.5), 0.8);
		d = smin(d, toe, 1.5);
	}
	d = smax(d, 1.7 - q.y, 0.8);
	return smin(d, pads(q), 0.3);
}

float hind_leg(vec3 q) {
	float d = flat_cone(q, vec3(23, 194, 130), vec3(38.5, 134, 78), 36.0, 20.5, vec3(1, 0, 0), 0.665);                     // thigh
	d = smin(d, flat_cone(q, vec3(20, 188, 152), vec3(36, 110, 122), 25.0, 14.0, vec3(1, 0, 0), 0.78), 8.0);             // hamstrings
	d = smin(d, cone(q, J_SHIN + vec3(-1.5, -1, 3), J_HOCK + vec3(0, 3, -1), 17.3, 9.2), 5.0);
	d = smin(d, flat_cone(q, vec3(38, 120, 106), vec3(35, 80, 150), 13.5, 5.5, vec3(1, 0, 0), 0.8), 4.0);               // calf
	d = smin(d, cone(q, J_HOCK, vec3(35, 74, 158), 8.2, 5.6), 1.5);                                                     // heel
	d = smin(d, cone(q, J_HOCK + vec3(0, -2, 0), J_FOOT + vec3(0, 4, 2), 9.0, 10.5), 2.5);
	return d;
}

float tail(vec3 p) {
	vec3 a = J_TAIL1 + vec3(0.0, -2.0, -12.0), b = J_TAIL1 + TAIL_STEP * 2.0, c = J_TAIL1 + TAIL_STEP * 7.9;
	return smin(cone(p, a, b, 19.0, 12.0), cone(p, b, c, 12.0, 6.4), 2.0);
}

float body(vec3 p) {
	vec3 q = vec3(abs(p.x), p.yz);
	float d = trunk(p);
	d = smin(d, ell(p - vec3(0, 174, -118), vec3(34, 28, 24)), 5.0);                    // breast
	d = smin(d, ell(p - vec3(0, 197, 142), vec3(42, 38, 35)), 6.0);                     // rump
	d = smin(d, ell(p - vec3(0, 136, 78), vec3(26, 13, 36)), 6.0);                      // loose belly skin
	g_trunk = d;
	float neck = cone(p, vec3(0, 202, -104), EYES + vec3(0, -14, 44), 45.0, 33.5);
	neck = smin(neck, cone(p, vec3(0, 174, -118), EYES + vec3(0, -24, 27), 28.0, 25.5), 5.0);
	g_trunk = smin(g_trunk, neck, 7.0);
	g_head = head(p - EYES);
	g_front = front_leg(q);
	g_front = smin(g_front, paw(q - vec3(J_TOES.x, 0.0, J_TOES.z), 2.0), 2.6);
	g_front = smin(g_front, ell(q - vec3(J_HAND.x - 9.0, 27.0, J_HAND.z - 4.0), vec3(3.4, 4.6, 4.0)), 0.6);          // dew claw
	g_front = smin(g_front, ell(q - vec3(J_HAND.x, 33.0, J_HAND.z + 7.0), vec3(3.6, 4.0, 3.0)), 0.6);               // pad of the wrist
	g_hind = hind_leg(q);
	g_hind = smin(g_hind, paw(q - vec3(J_FOOT.x, 0.0, J_FOOT.z), -2.0), 2.6);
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
// o.color: r fur length / 30 mm, g paler coat, b bare skin (pads, mouth), a 0 inside the mouth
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
	float r = share(B_SCAPULA_L + side, amount, gate(16.0, J_UPPERARM.y - q.y));
	r = share(B_UPPERARM_L + side, r, gate(10.0, dot(q - J_FOREARM, normalize(vec3(0.0, -0.94, 0.34)))));
	r = share(B_FOREARM_L + side, r, gate(7.0, dot(q - J_HAND, normalize(vec3(0.0, -0.98, -0.18)))));
	r = share(B_HAND_L + side, r, gate(5.0, dot(q - J_TOES, normalize(vec3(0.0, -0.45, -0.89)))));
	weight_of[B_TOES_L + side] += r;
}

void weigh_hind(vec3 q, int side, float amount) {
	float r = share(B_THIGH_L + side, amount, gate(13.0, dot(q - J_SHIN, normalize(vec3(0.05, -0.99, 0.06)))));
	r = share(B_SHIN_L + side, r, gate(6.5, max(dot(q - J_HOCK, normalize(vec3(0.0, -0.62, 0.78))), J_HOCK.y - 22.0 - q.y)));      // the plane would cut the toes too, so it ends below the hock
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
	float front = gate(15.0, g_trunk - g_front) * step(p.z, 0.0);
	front = mix(front, 1.0, smoothstep(124.0, 110.0, p.y) * step(p.z, 0.0)) * apart;
	float hind = gate(20.0, g_trunk - g_hind) * step(0.0, p.z);
	hind = mix(hind, 1.0, smoothstep(128.0, 112.0, p.y) * step(0.0, p.z)) * apart;
	float tail_ = gate(5.0, min(g_trunk, g_hind) - g_tail) * smoothstep(158.0, 176.0, p.z);
	hind *= 1.0 - tail_;
	vec3 e = to_ear(h);
	float bowl, leaf = ear(e, bowl);
	float ear_ = smoothstep(3.0, 0.5, leaf) * smoothstep(-2.0, 13.0, e.y);
	float rest = (1.0 - front) * (1.0 - hind) * (1.0 - tail_);
	weigh_spine(p, rest * (1.0 - ear_));
	float chew = jaw_share(h);
	weight_of[B_JAW] = weight_of[B_HEAD] * chew;
	weight_of[B_HEAD] *= 1.0 - chew;
	weight_of[B_EAR_L + right] += rest * ear_;
	weigh_front(q, right * 5, front);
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
	vec3 down_hind = mix(vec3(0.0, -0.28, 0.96), vec3(0.0, -0.80, 0.60), smoothstep(222.0, 128.0, p.y));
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
	float len = mix(17.0, 24.0, under * smoothstep(-120.0, -60.0, p.z));
	len = mix(len, 20.0, smoothstep(-90.0, -130.0, p.z));
	float on_face = mix(4.0, 11.0, smoothstep(-20.0, 10.0, h.z));
	on_face = mix(on_face, 23.0, smoothstep(-2.0, 24.0, h.z) * smoothstep(13.0, 27.0, h.x) * smoothstep(14.0, -6.0, h.y));
	on_face = mix(on_face, 19.0, smoothstep(18.0, 46.0, h.z));
	on_face = mix(on_face, 9.0, smoothstep(-20.0, -30.0, h.y) * smoothstep(-16.0, 0.0, h.z));
	on_face = mix(on_face, 1.6, smoothstep(18.0, 12.0, eye_edge));
	on_face = mix(0.9, on_face, smoothstep(0.3, 6.0, nose_solid(h)));
	len = mix(len, on_face, head_);
	float leg_len = mix(mix(6.0, 10.0, smoothstep(20.0, 60.0, p.y)), 15.0, smoothstep(90.0, 170.0, p.y));
	leg_len = mix(leg_len, 24.0, hind * smoothstep(0.15, 0.75, n.z) * smoothstep(84.0, 118.0, p.y));          // soft trousers behind the thighs
	leg_len = mix(leg_len, 4.5, smoothstep(26.0, 14.0, p.y));
	len = mix(len, leg_len, max(front, hind));
	len = mix(len, 20.0, tail_);
	float near_ear = max(ear_, smoothstep(5.0, 1.5, leaf) * smoothstep(-9.0, -3.0, e.y) * head_);
	len = mix(len, mix(8.5, 3.4, clamp(e.y / (0.8 * EAR_LONG), 0.0, 1.0)), near_ear);

	// how flat it lies: 0 plush, 1 close to the skin
	float flat_ = mix(0.42, 0.25, under);
	flat_ = mix(flat_, mix(0.90, 0.40, smoothstep(-14.0, 20.0, h.z)), head_);
	flat_ = mix(flat_, mix(0.85, 0.50, smoothstep(60.0, 170.0, p.y)), max(front, hind));
	flat_ = mix(flat_, mix(0.35, 0.85, smoothstep(180.0, 265.0, p.z - J_TAIL1.z)), tail_);
	flat_ = mix(flat_, mix(0.70, 0.95, clamp(e.y / 20.0, 0.0, 1.0)), near_ear);

	// bare skin. The exact borders are drawn by the shaders (bare_at), here only what they cannot see
	float mouth = smoothstep(-0.8, -2.0, more[4]) * smoothstep(-10.0, -12.0, h.y) * head_;       // deeper than the lips
	vec3 sole_at = p.z < 0.0 ? vec3(J_TOES.x, 0.0, J_TOES.z) : vec3(J_FOOT.x, 0.0, J_FOOT.z);
	float sole = smoothstep(0.7, 0.2, pads(q - sole_at)) * smoothstep(0.35, -0.1, n.y) * step(p.y, 8.0);
	len *= mix(0.45, 1.0, mix(shade, 1.0, smoothstep(4.0, 12.0, len)));
	len *= 1.0 - max(mouth, sole);

	// paler places
	float pale = under * 0.9 + smoothstep(-0.1, -0.8, n.z) * smoothstep(-95.0, -125.0, p.z) * smoothstep(235.0, 200.0, p.y) * 0.7;
	pale = mix(pale, smoothstep(-3.0, -15.0, h.y) * smoothstep(8.0, -14.0, h.z) + smoothstep(-22.0, -30.0, h.y), head_);
	pale = mix(pale, clamp(-nq.x * 0.9, 0.0, 1.0), max(front, hind));
	o.color = vec4(len / 30.0, clamp(pale, 0.0, 1.0), max(mouth, sole), 1.0 - mouth);
	o.custom0 = vec4(o.p, flat_);
	o.custom1 = vec4(head_, max(front, hind), tail_, shade);
}
