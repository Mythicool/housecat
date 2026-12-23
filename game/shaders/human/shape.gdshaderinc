// The shape of Robin as distance functions. Millimetres inside, metres outside. x to the right, y up, -z ahead, rest pose of human_bones.gd (J_..., B_...).
// PART 0 head and neck, 1 hands, 2 sweater, 3 trousers, 4 socks, 5 pyjama shirt, 6 pyjama trousers, 7 bathrobe. Plus 10: the same plain and a little thinner, for the shadow (the head then has its hair as a lump).
// map leaves in more[]: 0 trunk, 1 sleeve or leg, 2 depth of the folds (0 deep .. 1 high), 3 inside of a hem (0 out .. 1 in).

float g_a, g_b, g_fold = 1.0, g_in;
vec3 g_slow;                               // noise shared by all cloth, worked out once in map(): that halves the time of the compiler
vec2 g_soft;

// Smooth curve through a table of vec4 with a sorted x (cubic Hermite, uneven steps).
#define TABLE(NAME, N, TAB) \
vec3 NAME(float x) { \
	x = clamp(x, TAB[0].x, TAB[N - 1].x); \
	int i = 1; \
	for (int k = 2; k < N; k++) if (x > TAB[k - 1].x) i = k; \
	int a = max(i - 2, 0), b = i - 1, c = i, d = min(i + 1, N - 1); \
	float h = TAB[c].x - TAB[b].x, t = (x - TAB[b].x) / h, t2 = t * t, t3 = t2 * t; \
	vec3 m1 = (TAB[c].yzw - TAB[a].yzw) / (TAB[c].x - TAB[a].x) * h, m2 = (TAB[d].yzw - TAB[b].yzw) / (TAB[d].x - TAB[b].x) * h; \
	return (2.0 * t3 - 3.0 * t2 + 1.0) * TAB[b].yzw + (t3 - 2.0 * t2 + t) * m1 + (3.0 * t2 - 2.0 * t3) * TAB[c].yzw + (t3 - t2) * m2; \
}

// Distance to a superellipse, first order. n = 2 is an ellipse, more is boxier.
float oval(vec2 p, vec2 r, float n) {
	vec2 a = max(abs(p) / r, vec2(1e-4));
	float f = pow(pow(a.x, n) + pow(a.y, n), 1.0 / n);
	vec2 g = pow(a, vec2(n - 1.0)) / r * pow(f, 1.0 - n);
	return (f - 1.0) / max(length(g), 1e-5);
}

// ------------------------------------------------------------------------------------------------------------------------ the head
const vec3 EYES = vec3(0.0, J_EYE.y, J_EYE.z);

// x: height, y: front, z: half width, w: depth of the widest place. The plain wedge of the face. All soft forms are laid on it as bumps that fade like bells, so nothing has an edge.
const int FACE_N = 13;
const vec4 FACE[FACE_N] = vec4[](
	vec4(-114.0, -8.0, 12.0, 12.0), vec4(-106.0, -15.5, 24.0, 20.0), vec4(-96.0, -17.0, 33.0, 29.0), vec4(-82.0, -15.5, 42.0, 39.0), vec4(-66.0, -15.0, 49.5, 45.0), vec4(-48.0, -13.5, 56.0, 47.0),
	vec4(-28.0, -12.0, 61.5, 47.0), vec4(-6.0, -12.0, 64.5, 49.0), vec4(14.0, -14.5, 65.5, 53.0), vec4(36.0, -17.0, 66.0, 60.0), vec4(56.0, -12.5, 64.5, 67.0), vec4(78.0, 2.0, 57.0, 75.0), vec4(98.0, 27.0, 40.0, 83.0));
TABLE(face_at, FACE_N, FACE)

float face_mass(vec3 q) {
	vec3 s = face_at(min(smax(q.y, -105.0, 2.5), 80.0));                // soft, or the chin gets an edge
	vec2 d = vec2(oval(vec2(q.x, q.z - s.z), vec2(s.y, q.z < s.z ? s.z - s.x : 48.0) - 6.0, 2.25), max(-108.0 - q.y, q.y - 80.0));
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - 6.0;
}

// A soft bump of height 1 at c that fades over the widths w.
float puff(vec3 q, vec3 c, vec3 w) { vec3 d = (q - c) / w; return exp(-dot(d, d)); }

// How far the flesh of the face stands above the plain wedge.
float flesh(vec3 q) {
	if (q.z > 75.0) return 0.0;
	float brow = brow_y(clamp(q.x, 9.0, 53.0)) - 3.5;
	float f = 5.2 * exp(-pow((q.y - brow) / 9.5, 2.0)) * smoothstep(64.0, 38.0, q.x) * mix(0.72, 1.0, smoothstep(6.0, 22.0, q.x)) * smoothstep(34.0, 4.0, q.z);        // brow
	f += 1.6 * puff(q, vec3(22.0, 50.0, -10.0), vec3(22.0, 16.0, 40.0));                                    // forehead
	f -= 3.4 * puff(q, vec3(33.0, -1.5, -8.0), vec3(17.0, 12.0, 26.0));                                     // socket
	f -= 2.6 * puff(q, vec3(16.5, 3.0, -10.0), vec3(6.5, 10.0, 20.0));                                      // deep place beside the root of the nose
	f += 3.4 * puff(q, vec3(51.0, -20.0, 10.0), vec3(18.0, 13.0, 26.0));                                    // cheekbone
	f += 4.2 * puff(q, vec3(34.0, -34.0, -5.0), vec3(19.0, 17.0, 26.0));                                    // cheek
	f -= 1.8 * puff(q, vec3(45.0, -60.0, 12.0), vec3(15.0, 17.0, 26.0));                                    // below the cheekbone
	f -= 4.0 * puff(q, vec3(66.0, 26.0, 18.0), vec3(17.0, 22.0, 24.0));                                     // temple
	f += 5.0 * puff(q, vec3(0.0, -65.0, -15.0), vec3(29.0, 18.0, 34.0));                                    // the round of the teeth
	f -= 2.6 * puff(q, vec3(0.0, -85.5, -18.0), vec3(19.0, 5.5, 26.0));                                     // above the chin
	f += 4.6 * puff(q, vec3(0.0, -100.0, -16.0), vec3(17.0, 11.0, 26.0));                                   // chin
	f += 1.8 * puff(q, vec3(50.0, -70.0, 50.0), vec3(16.0, 14.0, 26.0));                                    // corner of the jaw
	vec2 a = q.xy - vec2(19.0, -38.0), u = vec2(0.447, -0.894);                                              // from the wing of the nose to the corner of the mouth
	float s = dot(a, vec2(-u.y, u.x)), t = dot(a, u) / 31.0, there = smoothstep(-0.35, 0.10, t) * smoothstep(1.30, 0.70, t) * smoothstep(16.0, 0.0, q.z);
	f += there * (1.1 * exp(-pow((s - 7.0) / 7.0, 2.0)) - 0.8 * exp(-pow((s + 0.5) / 3.2, 2.0)));
	f -= 1.1 * puff(q, vec3(29.5, -67.5, -12.0), vec3(5.0, 6.5, 14.0));                                      // corner of the mouth
	vec2 b = q.xy - vec2(18.0, -11.0), v = vec2(0.80, -0.60);                                                // from the inner corner of the eye down over the cheek
	f -= 0.8 * exp(-pow(dot(b, vec2(-v.y, v.x)) / 3.6, 2.0)) * smoothstep(-6.0, 3.0, dot(b, v)) * smoothstep(24.0, 8.0, dot(b, v)) * step(q.z, 15.0);
	return f;
}

float nose(vec3 q) {
	float d = cone(q, vec3(0.0, 8.0, -9.5), vec3(0.0, -13.0, -20.0), 8.2, 6.6);                               // bridge
	d = smin(d, cone(q, vec3(0.0, -13.0, -20.0), vec3(0.0, -31.0, -31.0), 6.4, 7.8), 1.5);
	d = smin(d, ell(q - vec3(0.0, -14.0, -5.0), vec3(14.5, 27.0, 15.0)), 4.0);                                 // its sides
	d = smin(d, ell(q - vec3(0.0, -33.6, -33.4), vec3(8.6, 8.0, 9.6)), 2.4);                                  // tip
	d = smin(d, ell(turn_y(q - vec3(12.0, -37.6, -21.5), -0.40), vec3(5.4, 7.2, 10.5)), 2.2);                  // wing
	d = smin(d, cone(q, vec3(0.0, -41.0, -36.0), vec3(0.0, -46.0, -22.0), 4.2, 5.0), 1.6);                     // between the nostrils
	return smax(d, -ell(turn_y(q - vec3(7.4, -47.6, -25.5), -0.42), vec3(2.8, 6.0, 6.4)), 1.2);
}

float ear(vec3 q) {
	vec3 p = q - vec3(68.6 - 0.34 * max(-6.0 - q.y, 0.0), -10.0, 86.0);
	vec3 ex = normalize(vec3(0.44, 0.0, 0.90)), ey = normalize(vec3(-0.06, 0.975, 0.21));
	ex = normalize(ex - ey * dot(ex, ey));
	vec3 ez = cross(ex, ey);                                   // out of the ear, to the side and ahead
	vec3 e = vec3(dot(p, ex), dot(p, ey), -dot(p, ez));
	if (dot(ez, vec3(1.0, 0.0, 0.0)) > 0.0) e.z = -e.z;
	float wide = mix(10.5, 17.0, smoothstep(-26.0, 4.0, e.y));
	float leaf = ell2(e.xy - vec2(0.0, 1.0), vec2(wide, 30.5));
	float cup = 0.012 * dot(e.xy, e.xy) - 2.0;                 // the leaf is hollow, its rim stands ahead
	float d = smax(abs(e.z - cup) - 1.7, leaf + 0.6, 1.0);
	float rim = length(vec2(leaf + 2.6, e.z - cup - 1.6)) - 2.7;
	rim = max(rim, -(e.x + 9.0) - 0.0 - max(e.y - 6.0, 0.0) * 3.0);
	d = smin(d, rim, 0.8);
	float inner = ell2(e.xy - vec2(-1.5, 0.0), vec2(wide * 0.60, 19.0));
	d = smin(d, max(length(vec2(inner, e.z - cup - 1.0)) - 2.1, -e.x - 3.0), 1.2);
	d = smax(d, -ell(e - vec3(-4.5, -4.0, 3.4), vec3(6.6, 9.5, 4.6)), 1.2);
	d = smin(d, ell(e - vec3(-12.0, -5.5, 1.6), vec3(3.6, 5.2, 3.2)), 1.4);                 // flap ahead of the hole
	return smin(d, ell(e - vec3(-4.0, -25.0, -0.5), vec3(7.6, 8.0, 3.2)), 1.6);              // lobe
}

float eye_hole(vec3 e) {
	vec2 u = on_ball(e);
	return max(max(smax(u.y - lid_up(u.x), lid_down(u.x) - u.y, 0.35), max(u.x - SLIT_OUT, SLIT_IN - u.x) + 0.7), max(e.z + 1.0, length(e) - BALL - LID - 1.3));
}

float neck(vec3 q) {
	float d = cone(q, vec3(0.0, -196.0, 100.0), vec3(0.0, -64.0, 68.0), 56.0, 47.0);
	d = smin(d, cone(q, vec3(46.0, -40.0, 88.0), vec3(13.0, -190.0, 47.0), 8.0, 9.5), 6.0);                // the strap from ear to breastbone
	d = smin(d, ell(q - vec3(0.0, -136.0, 33.0), vec3(11.0, 16.0, 12.0)), 8.0);                             // larynx
	d = smin(d, cone(q, vec3(28.0, -128.0, 100.0), vec3(80.0, -228.0, 98.0), 30.0, 22.0), 10.0);          // towards the shoulder
	d = smin(d, ell(q - vec3(0.0, -266.0, 74.0), vec3(126.0, 90.0, 86.0)), 12.0);                           // top of the chest, seen in the neck of the clothes
	return d;
}

float head(vec3 h, float plain) {
	vec3 q = vec3(abs(h.x), h.yz);
	float d = face_mass(q);
	d = smin(d, ell(q - vec3(0.0, 38.0, 78.0), vec3(74.0, 76.0, 88.0)), 6.0);                               // skull
	d = smax(d, dot(q - vec3(0.0, -112.5, -4.0), normalize(vec3(0.0, -1.0, 0.56))), 4.0);                    // from the chin back to the throat
	d -= flesh(q);
	d = smin(d, nose(q), 3.6);
	float throat = neck(q);
	if (plain > 0.5) {
		d = smin(min(d, ell(q - vec3(68.0, -10.0, 86.0), vec3(8.0, 28.0, 15.0))), throat, 5.0);
		return min(d, max(ell(q - vec3(0.0, 34.0, 82.0), vec3(90.0, 92.0, 101.0)), -scalp(q) * 0.7 - 14.0));
	}
	// lips: tubes that follow the arch of the teeth
	vec3 b = vec3(q.x, q.y, q.z - arch_z(q.x));
	d = smin(d, cone(b, vec3(4.2, -64.7, -21.4), vec3(23.0, -66.0, -21.0), 5.9, 1.9), 1.5);
	d = smin(d, ell(b - vec3(0.0, -66.2, -22.2), vec3(5.5, 4.2, 5.8)), 1.4);
	d = smin(d, cone(b, vec3(0.0, -75.0, -19.8), vec3(20.5, -69.6, -20.4), 7.3, 2.4), 1.6);
	d = smax(d, -cone(b, vec3(0.0, -50.0, -28.6), vec3(0.0, -60.0, -29.2), 2.6, 3.0), 2.2);                  // groove below the nose
	// lids
	vec3 e = q - vec3(EYE_X, 0.0, 0.0);
	d = smin(d, ball(e, BALL + LID), 1.8);
	vec2 u = on_ball(e);
	float at_lid = smoothstep(17.5, 13.0, abs(u.x)) * step(e.z, 0.0);
	d += 0.75 * at_lid * exp(-pow((u.y - lid_fold(u.x)) / 1.0, 2.0));                                       // fold of the upper lid
	d += 0.35 * at_lid * exp(-pow((u.y - lid_down(u.x) + 5.2) / 1.8, 2.0));                                 // under the eye
	d = max(d, -ball(e, BALL + 0.1));
	d = smax(d, -eye_hole(e), 0.55);
	d = smin(d, ell(e - vec3(-15.0, -1.6, -5.6), vec3(2.4, 1.9, 2.2)), 0.5);                                // the wet inner corner
	d = smin(d, throat, 5.0);
	g_b = d;                                                    // the head with its mouth shut
	vec2 slit = vec2(max(q.x - MOUTH + 3.0, 0.0), q.y - mouth_y(q.x));
	float gap = max(length(slit) - 0.30, q.z - 24.0);
	d = smax(d, -gap, 0.8);
	d = smax(d, -ell(q - vec3(0.0, -69.0, 14.0), vec3(25.0, 15.5, 30.0)), 1.0);                             // room for teeth and tongue
	return smin(d, ear(q), 2.2);
}

// ------------------------------------------------------------------------------------------------------------------------ the hands
// h: millimetres in the space of the hand: x to the thumb, y out of the back, z along the fingers.
float hand(vec3 h) {
	vec3 up = vec3(0.0, 1.0, 0.0);
	float d = flat_cone(h, vec3(0.0, 0.0, -75.0), vec3(0.0, 0.0, 2.0), 27.0, 26.0, up, 0.76);               // wrist
	d = smin(d, flat_cone(h, vec3(12.0, 0.0, 14.0), vec3(24.0, 0.0, 84.0), 19.0, 13.5, up, 0.86), 6.0);      // bones of the palm
	d = smin(d, flat_cone(h, vec3(0.0, 1.0, 14.0), vec3(4.0, 1.0, 88.0), 20.0, 13.5, up, 0.86), 5.0);
	d = smin(d, flat_cone(h, vec3(-10.0, 0.0, 14.0), vec3(-15.0, 0.0, 83.0), 18.0, 13.0, up, 0.86), 5.0);
	d = smin(d, flat_cone(h, vec3(-16.0, -1.0, 14.0), vec3(-32.0, -1.5, 73.0), 16.0, 12.0, up, 0.86), 5.0);
	d = smin(d, ell(turn_y(h - vec3(24.0, -9.5, 40.0), -0.42), vec3(14.5, 12.5, 30.0)), 5.0);               // ball of the thumb
	d = smin(d, ell(turn_y(h - vec3(-24.0, -8.0, 38.0), 0.18), vec3(11.0, 10.5, 30.0)), 5.0);               // the other side
	d = smax(d, -ell(h - vec3(-1.0, -23.5, 52.0), vec3(17.0, 9.0, 26.0)), 6.0);                             // hollow of the palm
	d = smin(d, ell(h - vec3(-3.0, -8.5, 84.0), vec3(36.0, 7.0, 9.0)), 4.0);                                // pad below the fingers
	float all = 1e3;
	for (int f = 0; f < 5; f++) {
		vec3 a = FINGER[f * 4], b = FINGER[f * 4 + 1], c = FINGER[f * 4 + 2], e = FINGER[f * 4 + 3];
		float ra = FINGER_R[f * 4], rb = FINGER_R[f * 4 + 1], rc = FINGER_R[f * 4 + 2], re = FINGER_R[f * 4 + 3];
		vec3 end = e - normalize(e - c) * re;
		float g = cone(h, a, b, ra * 0.98, rb * 0.95);
		g = smin(g, cone(h, b, c, rb * 0.96, rc * 0.97), 0.8);
		g = smin(g, cone(h, c, end, rc * 0.97, re), 0.8);
		g = smin(g, ball(h - b - vec3(0.0, 0.8, 0.0), rb * 0.95), 2.2);                                   // knuckles
		g = smin(g, ball(h - c - vec3(0.0, 0.5, 0.0), rc * 0.95), 2.0);
		vec3 way = normalize(e - c), side = f == 0 ? normalize(cross(vec3(0.35, 1.0, 0.0), way)) : normalize(cross(up, way)), top = cross(way, side);
		g = smin(g, ell(h - mix(c, end, 0.75) + top * 1.5, vec3(re * 0.95, re * 0.95, re * 1.35)), 0.8);    // the soft tip
		vec3 n = h - (end + top * (re - 0.95) - way * 1.2);
		vec3 l = vec3(dot(n, side), dot(n, top), dot(n, way));
		l.y += 0.055 * l.x * l.x;                                                                         // a nail is bent across
		float nail = box(l, vec3(re * 0.74, 0.62, re * 0.98), 0.6);
		g = smin(g, nail, 0.18);
		if (f > 0) {
			d = smin(d, ball(h - a - vec3(0.0, 1.5, 0.0), ra * 0.95), 3.0);                                // knuckles of the fist
			all = smin(all, g, 1.4);
		} else {
			d = smin(d, g, 4.5);
		}
	}
	return smin(d, all, 2.6);
}

// ------------------------------------------------------------------------------------------------------------------------ cloth
// Along a limb, away from its axis, the angle around it, and which of its two pieces.
vec4 tube(vec3 q, vec3 a, vec3 b, vec3 c, vec3 ahead) {
	vec4 l = limb(q, a, b, c, ahead);
	return vec4(l.x, length(l.yz), atan(l.z, l.y), l.w);
}
vec4 arm(vec3 q) { return tube(q, J_UPPERARM, J_FOREARM, J_HAND, vec3(-0.35, 0.0, -1.0)); }
vec4 leg(vec3 q) { return tube(q, J_THIGH, J_SHIN, J_FOOT, vec3(0.0, 0.0, -1.0)); }

// x: height, y: front, z: half width, w: back. A big sweater: it hangs from the shoulders and lies in folds above its hem.
const int SWEATER_N = 11;
const vec4 SWEATER[SWEATER_N] = vec4[](
	vec4(862.0, -108.0, 172.0, 124.0), vec4(926.0, -110.0, 173.0, 123.0), vec4(948.0, -127.0, 184.0, 132.0), vec4(985.0, -133.0, 188.0, 129.0), vec4(1080.0, -129.0, 182.0, 113.0),
	vec4(1180.0, -127.0, 176.0, 111.0), vec4(1280.0, -123.0, 170.0, 116.0), vec4(1350.0, -109.0, 166.0, 114.0), vec4(1400.0, -87.0, 158.0, 105.0), vec4(1434.0, -59.0, 124.0, 94.0), vec4(1462.0, -36.0, 78.0, 82.0));
TABLE(sweater_at, SWEATER_N, SWEATER)

float around(vec3 p, float mid) { return atan(p.x, -(p.z - mid)); }

// Three things cover the trunk and the arms. style: 0 sweater, 1 pyjama shirt, 2 bathrobe.
const float HEM[3] = float[](866.0, 806.0, 505.0);
const float BELT = 1045.0;

vec3 trunk_at(float y, int style) {
	vec3 s = sweater_at(style == 0 ? y : max(y, 1085.0));
	if (style > 0) s += vec3(-3.0, 4.0, 27.0) * smoothstep(1070.0, 930.0, y);                              // room for the seat
	if (style == 2) {
		float waist = bell(y - BELT, 85.0);
		s += vec3(-9.0, 8.0, 9.0) * smoothstep(1452.0, 1380.0, y) + waist * vec3(17.0, -17.0, -12.0) + smoothstep(1035.0, 870.0, y) * vec3(-12.0, 25.0, 6.0) + smoothstep(880.0, 520.0, y) * vec3(-8.0, 14.0, 6.0);
	}
	return s;
}

float trunk(vec3 p, vec3 q, int style, float plain) {
	float y = clamp(p.y, HEM[style] + 6.0, 1452.0);
	vec3 s = trunk_at(y, style);
	float mid = (s.x + s.z) * 0.5, deep = (s.z - s.x) * 0.5, a = around(p, mid);
	float f = 0.0, high = 1.0;
	if (plain < 0.5) {
		vec3 n = g_slow;
		vec3 pit = q - vec3(158.0, 1290.0, 0.0);                                                   // two or three soft pulls from the arm to the middle
		float pull = ridge(dot(pit, normalize(vec3(0.55, 0.83, 0.0))) / 17.0 + 1.6 * n.z) * bell(dot(pit, vec3(0.83, -0.55, 0.0)) + 30.0, 70.0) * bell(dot(pit.xy, vec2(0.55, 0.83)), 60.0);
		if (style == 0) {
			float low = smoothstep(1120.0, 975.0, p.y) * smoothstep(922.0, 950.0, p.y);
			float rolls = ridge((p.y - 926.0) / 21.0 + 0.8 * sin(a * 2.0 + 0.7) + 2.6 * n.x) * smoothstep(-0.5, 0.4, n.y);
			float hang = ridge(a * 3.0 + 2.2 * n.x + p.y * 0.003) * smoothstep(1330.0, 1080.0, p.y) * smoothstep(926.0, 990.0, p.y);
			f = 9.0 * (rolls - 0.45) * low + 6.0 * (hang - 0.5);
		} else if (style == 1) {
			float hang = ridge(a * 4.0 + 1.9 * n.x + 0.5 * n.z) * smoothstep(1370.0, 1000.0, p.y);
			float across = ridge((p.y - 1010.0) / 19.0 + 1.6 * sin(a * 2.0) + 2.4 * n.x) * bell(p.y - 1040.0, 70.0) * smoothstep(0.0, 0.5, n.y);
			f = 8.5 * (hang - 0.45) + 5.0 * across;
		} else {
			float gather = ridge(a * 8.0 + 1.8 * n.z) * bell(p.y - BELT, 95.0) * smoothstep(3.0, 24.0, abs(p.y - BELT));
			float w = a * 9.0 + 2.6 * noise(vec3(p.x, p.y * 0.22, p.z) * 0.011 + 3.0), hang = 0.5 + 0.5 * sin(w + 0.55 * sin(w));      // heavy cloth hangs in soft pipes
			f = 6.0 * (gather - 0.3) + 12.0 * (hang - 0.55) * smoothstep(1035.0, 720.0, p.y);
		}
		f += 5.0 * pull + 5.0 * n.z;
		high = clamp(0.62 + f / 15.0, 0.0, 1.0);
	}
	float d = oval(vec2(p.x, p.z - mid), vec2(s.y, deep) - 12.0, 2.35) - 12.0 - f;
	g_fold = high;
	d = smax(d, HEM[style] - p.y + (style == 2 ? 5.0 * sin(a * 3.0 + 1.0) : 0.0), style == 0 ? 5.0 : 2.5);
	return smax(d, p.y - 1456.0, 6.0);
}

const float ARM_1 = length(J_FOREARM - J_UPPERARM);
const float ARM_2 = length(J_HAND - J_FOREARM);

// Where a sleeve ends, from the wrist. The left sleeve of the sweater is pushed back a little, because there is a watch.
float sleeve_end(float x, int style) { return ARM_1 + ARM_2 + (style > 0 ? 10.0 : x < 0.0 ? -38.0 : 18.0); }

// thick: radius at shoulder, elbow, above the cuff, at the cuff
float sleeve(vec3 p, vec3 q, vec4 thick, float cuff, int style, float plain) {
	vec4 l = arm(q);
	float s = l.x, end = sleeve_end(p.x, style), at_cuff = end - cuff;
	float r = s < ARM_1 ? mix(thick.x, thick.y, smoothstep(-20.0, ARM_1, s)) : mix(thick.y, thick.z, smoothstep(ARM_1, at_cuff, s));
	r = mix(r, thick.w, smoothstep(at_cuff - 16.0, at_cuff + 4.0, s));
	r -= 17.0 * clamp(dot(q - J_UPPERARM, vec3(0.786, 0.617, 0.0)) / 60.0, 0.0, 1.0) * smoothstep(170.0, 10.0, s);          // a shoulder is flat on top
	float f = 0.0, high = 1.0;
	if (plain < 0.5) {
		vec2 n = g_soft;
		float in_ = 0.5 + 0.5 * cos(l.z);                                                           // the inner side of the elbow
		float elbow = ridge((s - ARM_1) / 14.0 + 1.0 * sin(l.z) + 2.0 * n.x) * bell(s - ARM_1, 58.0) * (0.15 + 0.85 * in_);
		float stack = ridge((s - at_cuff) / (15.0 + 0.06 * (at_cuff - s)) + 1.2 * sin(l.z + 1.9) + 2.2 * n.y) * smoothstep(at_cuff - 150.0, at_cuff - 40.0, s) * smoothstep(at_cuff - 2.0, at_cuff - 14.0, s);
		if (style > 0) stack *= 0.45;
		float drop = ridge(l.z * 1.5 + s / 38.0 + 1.5 * n.x) * smoothstep(-10.0, 60.0, s) * smoothstep(ARM_1 + 10.0, 120.0, s);
		float own = max(max(bell(s - ARM_1, 62.0), smoothstep(at_cuff - 150.0, at_cuff - 40.0, s)), 0.0);
		f = 8.0 * elbow + 8.5 * stack + 4.5 * drop - 3.6 * own - 1.6 + 2.0 * n.y;
		if (style == 0) f *= smoothstep(at_cuff + 2.0, at_cuff - 12.0, s);
		high = clamp(0.45 + f / 11.0, 0.0, 1.0);
		if (style == 2) f += 5.5 * smoothstep(end - 68.0, end - 65.5, s);                            // turned back at the end
		if (style == 1) f += 1.4 * smoothstep(end - 46.0, end - 45.0, s);
	}
	g_fold = high;
	float d = l.y - r - f;
	d = smax(d, s - end, style == 0 ? 4.0 : 1.8);
	return smax(d, -35.0 - s, 30.0);
}

float top_piece(vec3 p, int style, float plain) {
	vec3 q = vec3(abs(p.x), p.yz);
	vec4 thick = style == 0 ? vec4(64.0, 57.0, 52.0, 37.0) : style == 1 ? vec4(63.0, 58.0, 55.0, 51.0) : vec4(72.0, 68.0, 68.0, 68.0);
	g_a = trunk(p, q, style, plain);
	float f1 = g_fold;
	g_b = sleeve(p, q, thick, style == 0 ? 62.0 : 0.0, style, plain);
	float f2 = g_fold;
	float d = smin(g_a, g_b, 13.0);
	g_fold = mix(f1, f2, smoothstep(-20.0, 20.0, g_a - g_b));
	if (plain > 0.5) return d;
	vec3 c = p - vec3(0.0, 1447.0, 22.0);
	c.yz = vec2(c.y * 0.955 - c.z * 0.296, c.z * 0.955 + c.y * 0.296);                          // the neck leans ahead
	if (style == 0) {
		// the neck: a hole and a thick ribbed ring around it
		float ring = oval(c.xz, vec2(77.0, 74.0), 2.0);
		d = smax(d, -max(ring + 4.0, -c.y - 60.0), 5.0);
		float band = length(vec2(max(abs(c.y - 5.0) - 9.0, 0.0), ring)) - 7.2;
		d = smin(d, band, 2.5);
	} else {
		// a V in front that becomes a ring behind the neck. Everything sewn on lies as a second layer on the cloth: collar, lapels, belt.
		bool robe = style == 2;
		float whole = d, deep = robe ? 1322.0 : 1378.0, slope = robe ? 0.50 : 0.84, front = smoothstep(10.0, -10.0, p.z);
		float vee = (abs(p.x) - (p.y - deep) * slope) / sqrt(1.0 + slope * slope), ring = oval(c.xz, vec2(70.0, 68.0), 2.0);
		float hole = smin(max(ring, -c.y - 60.0), max(vee, p.z + 10.0), 5.0);
		float over = robe ? mix(74.0, 26.0, smoothstep(1045.0, 1330.0, p.y)) : 12.0;                 // where the upper side of the front ends
		whole -= (robe ? 4.5 : 1.7) * smoothstep(0.0, robe ? 2.5 : 1.2, over - p.x) * smoothstep(-160.0, -60.0, p.x) * front * smoothstep(deep + 4.0, deep - 16.0, p.y);
		d = smax(whole, -hole, 1.5);
		float wide = robe ? 58.0 : 40.0, e = smin(ring, mix(1e3, vee, front), 5.0);
		float flap = max(abs(whole - (robe ? 6.5 : 3.6)) - (robe ? 5.0 : 1.7), abs(e - wide * 0.5) - wide * 0.5);
		if (!robe) {
			vec2 k = vec2(abs(p.x), p.y) - vec2(66.0, 1408.0);                                      // the notch between collar and lapel
			flap = max(flap, -(abs(dot(k, vec2(0.42, 0.907))) - 0.10 * max(k.x + 14.0, 0.0) - 0.6) * step(-14.0, k.x) - 1e3 * step(k.x, -14.0) - 1e3 * step(0.0, p.z));
			d = smin(d, max(max(abs(whole - 1.0) - 1.1, abs(p.x + 88.0) - 36.0), max(abs(p.y - 1262.0) - 42.0, p.z)), 0.4);        // pocket
		}
		d = smin(d, flap, robe ? 2.0 : 0.6);
		if (robe) {
			float mid_x = 38.0, belt = max(abs(whole - 4.0) - 4.0, abs(p.y - BELT) - 21.0);
			d = smin(d, belt, 1.6);
			vec2 u = vec2(p.x - mid_x + 12.0 + 0.05 * (BELT - p.y), p.x - mid_x - 10.0 - 0.09 * (BELT - p.y));
			float ends = min(max(abs(u.x) - 17.0, abs(p.y - 935.0) - 108.0), max(abs(u.y) - 17.0, abs(p.y - 955.0) - 88.0));
			d = smin(d, max(max(abs(whole - 7.0) - 3.2, ends), p.z), 1.4);
			d = smin(d, max(abs(whole - 11.0) - 9.0, max(abs(p.x - mid_x) - 21.0, max(abs(p.y - BELT + 1.0) - 18.0, p.z))), 7.0);  // knot
		}
	}
	// look into the hem and into the cuffs
	vec3 s = trunk_at(max(p.y, HEM[style]), style);
	float inner = oval(vec2(p.x, p.z - (s.x + s.z) * 0.5), vec2(s.y, (s.z - s.x) * 0.5) - (style == 0 ? 9.0 : style == 1 ? 12.0 : 17.0), 2.35);
	float in_hem = max(inner, p.y - HEM[style] - (style == 2 ? 330.0 : 80.0));
	vec4 l = arm(q);
	float in_cuff = max(l.y - thick.w + 5.5, sleeve_end(p.x, style) - 44.0 - l.x);
	g_in = max(smoothstep(3.0, 0.0, in_hem), smoothstep(2.0, 0.0, in_cuff));
	d = smax(d, -in_hem, 2.5);
	return smax(d, -in_cuff, 2.0);
}

// ---- trousers: hips and two legs. thick: radius at groin, knee, hem. end: height of the hem
const float LEG_1 = length(J_SHIN - J_THIGH);

float trouser_leg(vec3 p, vec3 q, vec3 thick, float end, float plain) {
	vec4 l = leg(q);
	float s = l.x, last = LEG_1 + J_SHIN.y - end;
	float r = s < LEG_1 ? mix(thick.x, thick.y, smoothstep(40.0, LEG_1, s)) : mix(thick.y, thick.z, smoothstep(LEG_1, last, s));
	float back = 0.5 - 0.5 * cos(l.z);
	r += 5.0 * back * bell(s - LEG_1 - 115.0, 85.0) + 5.0 * (1.0 - back) * bell(s - 170.0, 120.0);           // calf and thigh
	float f = 0.0, high = 1.0;
	if (plain < 0.5) {
		vec2 n = g_soft;
		float at_knee = bell(s - LEG_1, 66.0);
		float knee = ridge((s - LEG_1) / 13.0 + 0.8 * cos(l.z) + 2.0 * n.x) * at_knee * (0.12 + 0.88 * back);
		float stack = ridge((s - last) / (13.0 + 0.07 * (last - s)) + 1.3 * sin(l.z - 0.6) + 2.2 * n.y) * smoothstep(last - 150.0, last - 30.0, s);
		float drop = ridge(l.z * 1.0 + s / 55.0 + 1.6 * n.y) * smoothstep(60.0, 150.0, s) * smoothstep(LEG_1 - 20.0, LEG_1 - 160.0, s);
		f = 8.5 * knee + 7.5 * stack + 4.0 * drop - 3.2 * max(at_knee, smoothstep(last - 150.0, last - 30.0, s)) + 2.2 * n.x;
		high = clamp(0.45 + f / 11.0, 0.0, 1.0);
	}
	g_fold = high;
	float d = l.y - r - f;
	return smax(d, end - q.y + 3.0 * cos(l.z), 3.0);
}

float trousers(vec3 p, vec3 thick, float end, float loose, float plain) {
	vec3 q = vec3(abs(p.x), p.yz);
	float d = ell(p - vec3(0.0, 925.0, 8.0), vec3(166.0 + loose, 128.0, 104.0 + loose));
	d = smin(d, ell(q - vec3(58.0, 893.0, 52.0), vec3(76.0 + loose, 84.0, 70.0 + loose)), 10.0);         // seat
	d = smin(d, ell(p - vec3(0.0, 960.0, -8.0), vec3(140.0, 90.0, 92.0)), 12.0);
	float n = g_slow.z;
	vec3 c = q - vec3(12.0, 846.0, -70.0);                                                               // creases that start at the crotch
	if (plain < 0.5) d -= 3.2 * (ridge(atan(c.y, c.x) * 4.5 + 1.8 * n) - 0.5) * smoothstep(15.0, 50.0, length(c.xy)) * bell(length(c.xy), 100.0) * smoothstep(20.0, -40.0, p.z);
	g_a = d;
	g_b = trouser_leg(p, q, thick, end, plain);
	float f2 = g_fold;
	d = smin(g_a, g_b, 14.0);
	g_fold = mix(0.75, f2, smoothstep(-20.0, 20.0, g_a - g_b));
	d = smax(d, p.y - 1012.0, 4.0);
	if (plain > 0.5) return d;
	vec4 l = leg(q);
	float in_leg = max(l.y - thick.z + 14.0, q.y - end - 85.0);
	g_in = smoothstep(3.0, 0.0, in_leg);
	return smax(d, -in_leg, 2.0);
}

// ---- a foot in a thick wool sock
float sock(vec3 p, float fat) {
	vec3 q = vec3(abs(p.x), p.yz), f = q - vec3(J_FOOT.x, 0.0, J_FOOT.z);                          // from the ankle, on the floor
	float d = ell(f - vec3(0.0, 35.0, 18.0), vec3(33.0, 37.0, 39.0));                               // heel
	d = smin(d, flat_cone(f, vec3(0.0, 62.0, 2.0), vec3(6.0, 32.0, -96.0), 38.0, 27.0, vec3(0, 1, 0), 0.92), 8.0);
	d = smin(d, ell(f - vec3(8.0, 25.0, -112.0), vec3(46.0, 26.0, 50.0)), 9.0);                     // ball of the foot
	d = smin(d, ell(f - vec3(3.0, 20.0, -152.0), vec3(39.0, 19.5, 32.0)), 9.0);                     // toes
	d = smin(d, ell(f - vec3(-14.0, 21.0, -166.0), vec3(19.0, 17.5, 24.0)), 6.0);
	d = smin(d, cone(q, J_FOOT + vec3(0, 6, 2), mix(J_FOOT, J_SHIN, 0.42), 33.0, 39.0), 9.0);       // shaft
	d = smin(d, ball(f - vec3(33.0, 72.0, 6.0), 9.0), 9.0);                                         // ankle bones
	d = smin(d, ball(f - vec3(-33.0, 76.0, 0.0), 9.0), 9.0);
	d = smax(d, -ell(f - vec3(-46.0, 6.0, -44.0), vec3(30.0, 17.0, 46.0)), 9.0);                    // arch
	float n = noise(p * 0.026 + 5.0);
	float s = q.y;
	float wrinkle = ridge((s - 100.0) / 9.0 + 0.6 * sin(4.0 * f.z / 40.0) + 1.5 * n) * bell(s - 112.0, 28.0) * 3.4 + ridge(length(f - vec3(0, 66, -30)) / 8.0 + n) * bell(length(f - vec3(0.0, 82.0, -30.0)), 24.0) * 2.6;
	d -= fat + 1.6 * n + wrinkle * step(0.0, fat);
	g_fold = clamp(0.5 + wrinkle * 0.16, 0.0, 1.0);
	d = smax(d, 1.2 - p.y, 5.0);
	return smax(d, q.y - 214.0, 3.0);
}

// ------------------------------------------------------------------------------------------------------------------------
// PART + 10: the same piece plain and 2.5 mm thinner. All of them together throw the shadow.
float map(vec3 p) {
	p *= 1000.0;
	float d = 1e3, plain = PART >= 10 ? 1.0 : 0.0;
	int piece = PART % 10;
	if (plain < 0.5 && piece > 1) {
		g_slow = vec3(noise(p * 0.009), noise(p * 0.009 + 31.0), noise(p * 0.019 + 7.0));
		g_soft = vec2(noise(p * 0.016 + 3.0), noise(p * 0.016 + 50.0));
	}
	g_a = 1e3;
	g_b = 1e3;
	g_in = 0.0;
	if (piece == 0) {
		d = head(p - EYES, plain);
		d = smax(d, 1344.0 - p.y, 3.0);
	} else if (piece == 1) {
		d = hand(transpose(HAND_AXES) * (vec3(abs(p.x), p.yz) - J_HAND));
	} else if (piece == 3 || piece == 6) {
		d = piece == 3 ? 0.0 : 1.0;
		d = trousers(p, mix(vec3(91.0, 66.0, 63.0), vec3(97.0, 84.0, 82.0), d), mix(108.0, 66.0, d), 5.0 * d, plain);
	} else if (piece == 4) {
		d = sock(p, 2.5);
	} else {
		d = top_piece(p, piece == 2 ? 0 : piece == 5 ? 1 : 2, plain);
	}
	d += 2.5 * plain;
	more[0] = g_a;
	more[1] = g_b;
	more[2] = g_fold;
	more[3] = g_in;
	return d * 0.001;
}

// ---------------------------------------------------------------------------------------------------------------------------------
// What every point knows: bone weights, and for the shaders
// o.color: r openness to the light, g nail or inside of a hem, b inside of the mouth, a height of the fold (1 = on top)
// o.custom0: rest place in metres, w which piece (the number of the PART).
// o.custom1: free
float gate(float half_width, float x) { return smoothstep(-half_width, half_width, x); }

// Shares "amount" between a bone and what follows. Returns the rest for the next bone.
float share(int bone, float amount, float beyond) {
	weight_of[bone] += amount * (1.0 - beyond);
	return amount * beyond;
}

void weigh_trunk(vec3 p, float amount) {
	float r = share(B_HIPS, amount, gate(45.0, p.y - J_SPINE1.y));
	r = share(B_SPINE1, r, gate(60.0, p.y - J_SPINE2.y));
	r = share(B_SPINE2, r, gate(60.0, p.y - J_CHEST.y));
	weight_of[B_CHEST] += r;
}

const int ARM_BONES = 24;        // how many bones one arm with its hand has, how many one leg has
const int LEG_BONES = 6;

void weigh_arm(vec3 q, int side, float amount) {
	int o = side * ARM_BONES;
	vec4 l = arm(q);
	float r = share(B_CLAVICLE_L + o, amount, gate(34.0, l.x + 18.0));
	r = share(B_SHOULDER_L + o, r, gate(32.0, l.x - 48.0));
	r = share(B_ARM1_L + o, r, gate(50.0, l.x - 140.0));
	r = share(B_UPPERARM_L + o, r, gate(26.0, l.x - ARM_1 + 26.0));
	r = share(B_ELBOW_L + o, r, gate(26.0, l.x - ARM_1 - 26.0));
	r = share(B_FOREARM_L + o, r, gate(45.0, l.x - ARM_1 - 95.0));
	r = share(B_TWIST1_L + o, r, gate(45.0, l.x - ARM_1 - 180.0));
	weight_of[B_TWIST2_L + o] += r;
}

void weigh_leg(vec3 q, int side, float amount) {
	int o = side * LEG_BONES;
	vec4 l = leg(q);
	float r = share(B_GROIN_L + o, amount, gate(38.0, l.x - 62.0));
	r = share(B_THIGH_L + o, r, gate(30.0, l.x - LEG_1 + 32.0));
	r = share(B_KNEE_L + o, r, gate(30.0, l.x - LEG_1 - 32.0));
	weight_of[B_SHIN_L + o] += r;
}

void weigh_hand(vec3 q, int side) {
	int o = side * ARM_BONES;
	vec3 h = transpose(HAND_AXES) * (q - J_HAND);
	float r = share(B_TWIST2_L + o, 1.0, gate(15.0, h.z + 4.0));
	// the finger that is nearest, and how far along it
	float best = 1e3, near[5];
	for (int f = 0; f < 5; f++) {
		vec3 a = FINGER[f * 4], b = FINGER[f * 4 + 1], c = FINGER[f * 4 + 2], e = FINGER[f * 4 + 3];
		near[f] = min(cone(h, a, b, FINGER_R[f * 4], FINGER_R[f * 4 + 1]), cone(h, b, e, FINGER_R[f * 4 + 1], FINGER_R[f * 4 + 3]));
		best = min(best, near[f]);
	}
	float all = 0.0;
	for (int f = 0; f < 5; f++) { near[f] = exp(-max(near[f] - best, 0.0) * 1.1); all += near[f]; }
	for (int f = 0; f < 5; f++) {
		vec3 a = FINGER[f * 4], b = FINGER[f * 4 + 1], c = FINGER[f * 4 + 2], e = FINGER[f * 4 + 3];
		int bone = B_THUMB1_L + o + f * 3;
		vec3 from = f == 0 ? vec3(0.0, 0.0, 0.0) : vec3(a.x * 0.6, a.y, a.z - 50.0);
		float w = r * near[f] / all;
		w = share(B_HAND_L + o, w, gate(f == 0 ? 15.0 : 10.0, dot(h - a, normalize(normalize(a - from) + normalize(b - a)))));
		w = share(bone, w, gate(5.5, dot(h - b, normalize(c - a))));
		w = share(bone + 1, w, gate(4.5, dot(h - c, normalize(e - b))));
		weight_of[bone + 2] += w;
	}
}

float nail_at(vec3 h) {
	float m = 0.0;
	for (int f = 0; f < 5; f++) {
		vec3 c = FINGER[f * 4 + 2], e = FINGER[f * 4 + 3];
		float re = FINGER_R[f * 4 + 3];
		vec3 way = normalize(e - c), side = f == 0 ? normalize(cross(vec3(0.35, 1.0, 0.0), way)) : normalize(cross(vec3(0.0, 1.0, 0.0), way)), top = cross(way, side);
		vec3 n = h - (e - way * re + top * (re - 0.95) - way * 1.2), l = vec3(dot(n, side), dot(n, top), dot(n, way));
		l.y += 0.055 * l.x * l.x;
		m = max(m, smoothstep(0.35, -0.05, box(l, vec3(re * 0.74, 1.3, re * 0.98), 0.6)) * step(0.0, l.y + 0.8));
	}
	return m;
}

void paint(inout Point o) {
	vec3 p = o.p * 1000.0, q = vec3(abs(p.x), p.yz), h = q - EYES;
	int right = p.x > 0.0 ? 1 : 0, piece = PART % 10;
	g_a = more[0];
	g_b = more[1];
	o.custom0 = vec4(o.p, float(piece));
	o.color = vec4(smoothstep(0.25, 0.95, sky), 0.0, 0.0, more[2]);
	o.along = vec3(0.0, 1.0, 0.0);
	if (piece == 0) {
		float up = share(B_CHEST, 1.0, gate(26.0, dot(p - J_NECK - vec3(0.0, 6.0, 0.0), normalize(vec3(0.0, 1.0, -0.25)))));
		up = share(B_NECK, up, gate(24.0, dot(p - J_HEAD + vec3(0.0, 22.0, 0.0), normalize(vec3(0.0, 1.0, -0.42)))));
		// the lower jaw: all below the line of the lips, and less and less towards the ear and the throat
		float line = mouth_y(q.x), back = smoothstep(62.0, -4.0, h.z), below = h.x < MOUTH ? step(h.y, line) : smoothstep(6.0, -8.0, h.y - line - 2.0);
		float corner = smoothstep(16.0, 30.0, h.x);
		below = mix(below, smoothstep(13.0, -13.0, h.y - line), corner);
		float chew = below * back * smoothstep(-150.0, -112.0, h.y - 0.35 * max(h.z, 0.0));
		up = share(B_HEAD, up, chew);
		weight_of[B_JAW] += up;
		o.color.b = smoothstep(-0.7, -2.2, g_b) * smoothstep(-50.0, -54.0, h.y) * step(h.z, 45.0);          // deeper than the lips
	} else if (piece == 1) {
		weigh_hand(q, right);
		o.color.g = nail_at(transpose(HAND_AXES) * (q - J_HAND));
	} else if (piece != 3 && piece != 4 && piece != 6) {
		float on_arm = gate(17.0, g_a - g_b) * smoothstep(60.0, 120.0, q.x) * smoothstep(1000.0, 1060.0, p.y + 0.6 * max(q.x - 200.0, 0.0));
		float top = smoothstep(1360.0, 1420.0, p.y) * smoothstep(70.0, 130.0, q.x) * (1.0 - on_arm);           // the cloth on the shoulder goes with the collar bone
		float down = 0.75 * smoothstep(piece == 2 ? 985.0 : 960.0, piece == 2 ? 890.0 : 850.0, p.y) * smoothstep(0.0, -70.0, p.z) * smoothstep(20.0, 80.0, q.x), rest_ = (1.0 - on_arm) * (1.0 - top);
		if (piece == 7) {                                                                                      // the skirt of the robe goes with both thighs, in the middle with half of each
			down = smoothstep(960.0, 800.0, p.y);
			float to_right = gate(75.0, p.x);
			weigh_leg(q, 1, rest_ * down * to_right);
			weigh_leg(q, 0, rest_ * down * (1.0 - to_right));
		} else {
			weight_of[B_GROIN_L + right * LEG_BONES] += rest_ * down;                                          // the front of the hem comes to lie on the lap
		}
		weigh_trunk(p, rest_ * (1.0 - down));
		weight_of[B_CLAVICLE_L + right * ARM_BONES] += top;
		weigh_arm(q, right, on_arm);
		o.color.g = more[3];
	} else if (piece == 3 || piece == 6) {
		float on_leg = gate(26.0, g_a - g_b);
		on_leg = mix(on_leg, 1.0, smoothstep(845.0, 815.0, p.y));
		weigh_trunk(p, 1.0 - on_leg);
		weigh_leg(q, right, on_leg);
		o.color.g = more[3];
	} else if (piece == 4) {
		int o_ = right * LEG_BONES;
		float r = share(B_SHIN_L + o_, 1.0, gate(26.0, dot(q - J_FOOT, normalize(vec3(0.0, -0.80, -0.60)))));
		r = share(B_FOOT_L + o_, r, gate(13.0, dot(q - J_TOES, normalize(vec3(0.0, -0.10, -1.0)))));
		weight_of[B_TOES_L + o_] += r;
	}
}
