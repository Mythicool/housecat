// The shape of the man in the chimney, written behind the shape of Robin (shaders/human/shape.gdshaderinc, whose map() and paint() are called robin_map and robin_paint here).
// So he has the same bones, the same eyes and a face that moves the same way. Millimetres inside, metres outside.
// PART 0 head (Robin's with round cheeks and a big nose), 20 gloves, 21 coat, 22 white wool on the coat, 23 belt, 24 trousers, 25 boots, 26 beard, 27 cap, 28 wool of the cap, 29 bobble, 30 buckle, 31 the lonely boot.
// Plus 20: plain and a little thinner, for the shadow.
// Cap, wool and bobble lie in the space of the head joint (J_HEAD at the origin), so the cap can be taken off.

const int COAT_N = 12;
// x: height, y: front, z: half width, w: back
const vec4 COAT[COAT_N] = vec4[](
	vec4(655.0, -222.0, 240.0, 208.0), vec4(800.0, -256.0, 250.0, 206.0), vec4(925.0, -298.0, 246.0, 188.0), vec4(1005.0, -314.0, 238.0, 168.0), vec4(1090.0, -314.0, 232.0, 156.0), vec4(1180.0, -288.0, 222.0, 150.0),
	vec4(1270.0, -234.0, 207.0, 144.0), vec4(1340.0, -174.0, 186.0, 134.0), vec4(1395.0, -120.0, 166.0, 118.0), vec4(1430.0, -84.0, 134.0, 106.0), vec4(1452.0, -58.0, 104.0, 102.0), vec4(1470.0, -44.0, 84.0, 100.0));
TABLE(coat_at, COAT_N, COAT)
const float COAT_END = 655.0;
const float WAIST = 1002.0;
const vec4 COAT_ARM = vec4(80.0, 74.0, 69.0, 64.0);
const float COAT_CUFF = 48.0;            // where the wool of the sleeve begins, before the wrist

float g_deep;                            // how far below the coat a point lies (negative: outside)

// The bare trunk of the coat without folds: distance.
float coat_bare(vec3 p, float n) {
	vec3 s = coat_at(clamp(p.y, COAT_END, 1470.0));
	float mid = (s.x + s.z) * 0.5, deep = (s.z - s.x) * 0.5;
	return oval(vec2(p.x, p.z - mid), vec2(s.y, deep) - 14.0, 2.15) - 14.0 - n;
}

float coat_folds(vec3 p) {
	vec3 s = coat_at(clamp(p.y, COAT_END, 1470.0));
	float a = around(p, (s.x + s.z) * 0.5);
	float gather = ridge(a * 10.0 + 1.8 * g_slow.z) * bell(p.y - WAIST, 105.0) * smoothstep(30.0, 52.0, abs(p.y - WAIST));
	float w = a * 8.0 + 2.8 * noise(vec3(p.x, p.y * 0.22, p.z) * 0.011 + 3.0), hang = 0.5 + 0.5 * sin(w + 0.55 * sin(w));
	float pull = ridge((p.y - 1120.0) / 26.0 + 1.5 * sin(a * 2.0 + 0.5) + 2.2 * g_slow.x) * smoothstep(1050.0, 1090.0, p.y) * smoothstep(1300.0, 1200.0, p.y) * smoothstep(0.3, 1.2, abs(a));
	return 6.5 * (gather - 0.3) + 13.0 * (hang - 0.55) * smoothstep(960.0, 760.0, p.y) + 5.0 * (pull - 0.4) + 5.0 * g_slow.z;
}

float coat(vec3 p, float plain) {
	vec3 q = vec3(abs(p.x), p.yz);
	float f = plain > 0.5 ? 0.0 : coat_folds(p);
	g_a = coat_bare(p, f);
	float high = clamp(0.62 + f / 18.0, 0.0, 1.0);
	g_a = smax(g_a, COAT_END + 20.0 - p.y, 3.0);
	g_a = smax(g_a, p.y - 1456.0 - 0.31 * clamp(p.z - 22.0, 0.0, 90.0), 6.0);
	g_b = sleeve(p, q, COAT_ARM, 0.0, 1, plain);
	float f2 = g_fold;
	float d = smin(g_a, g_b, 16.0);
	g_fold = mix(high, f2, smoothstep(-20.0, 20.0, g_a - g_b));
	if (plain > 0.5) return d;
	vec3 c = p - vec3(0.0, 1447.0, 22.0);
	c.yz = vec2(c.y * 0.955 - c.z * 0.296, c.z * 0.955 + c.y * 0.296);
	d = smax(d, -max(oval(c.xz, vec2(74.0, 72.0), 2.0), -c.y - mix(60.0, 6.0, smoothstep(0.0, 45.0, p.z))), 5.0);
	float in_hem = max(coat_bare(p, -16.0), p.y - 905.0);
	vec4 l = arm(q);
	float in_cuff = max(l.y - COAT_ARM.w + 10.0, sleeve_end(p.x, 1) - 44.0 - l.x);
	g_in = max(smoothstep(3.0, 0.0, in_hem), smoothstep(2.0, 0.0, in_cuff));
	d = smax(d, -in_hem, 2.5);
	return smax(d, -in_cuff, 2.0);
}

// Curly wool: many small round heaps.
float curls(vec3 p) {
	float a = noise(p * 0.075), b = noise(p * 0.17 + 11.0);
	return 4.2 * a + 2.8 * abs(b) + 1.2 * noise(p * 0.36 + 5.0);
}

float wool(vec3 p, float plain) {
	vec3 q = vec3(abs(p.x), p.yz);
	float c0 = plain > 0.5 ? 0.0 : curls(p), slow = plain > 0.5 ? 0.0 : coat_folds(p) * 0.8;
	float bare = coat_bare(p, slow);
	// hem
	vec2 h = vec2(bare - 2.0, p.y - COAT_END - 34.0);
	float hem = length(max(abs(h) - vec2(13.0, 26.0), 0.0)) - 13.0;
	// down the middle of the front
	vec2 b = vec2(p.x - 4.0, bare - 3.0);
	float band = max(length(max(abs(b) - vec2(24.0, 5.0), 0.0)) - 11.0, max(max(p.z, p.y - 1440.0), COAT_END - p.y + 8.0));
	// round the neck
	vec3 c = p - vec3(0.0, 1449.0, 20.0);
	c.yz = vec2(c.y * 0.955 - c.z * 0.296, c.z * 0.955 + c.y * 0.296);
	float ring = oval(c.xz - vec2(0.0, -4.0), vec2(96.0, 92.0), 2.0);
	float collar = length(max(abs(vec2(ring, c.y + 3.0)) - vec2(8.0, 16.0), 0.0)) - 17.0;
	// round the wrists
	vec4 l = arm(q);
	vec2 u = vec2(l.y - COAT_ARM.w - 1.0, l.x - sleeve_end(p.x, 1) + 26.0);
	float cuff = length(max(abs(u) - vec2(7.0, 24.0), 0.0)) - 14.0;
	cuff = max(cuff, COAT_ARM.w - 14.0 - l.y);
	g_a = smin(smin(hem, band, 6.0), collar, 8.0);
	g_b = cuff;
	g_fold = clamp(0.5 + c0 / 10.0, 0.0, 1.0);
	return min(g_a, g_b) - c0;
}

float belt(vec3 p) {
	float bare = coat_bare(p, 1.0);
	vec2 h = vec2(bare - 3.0 - 15.0 * smoothstep(52.0, 26.0, abs(p.x - 4.0)) * step(p.z, 0.0), p.y - WAIST - 3.0 * sin(p.x * 0.012));       // over the wool of the front
	return length(max(abs(h) - vec2(3.0, 32.0), 0.0)) - 2.6;
}

float buckle(vec3 p) {
	float bare = coat_bare(vec3(p.x * 0.4, p.yz), 1.0) - 25.0;           // flatter than the belly
	vec2 u = abs(vec2(p.x - 2.0, p.y - WAIST)), o = max(u - vec2(44.0, 36.0), 0.0);
	float frame = abs(length(o) + min(max(u.x - 44.0, u.y - 36.0), 0.0) - 5.0) - 7.5;
	float pin = max(abs(p.y - WAIST) - 4.5, max(p.x - 42.0, -p.x - 46.0));
	float d = max(min(frame, pin), abs(bare) - 4.0);
	return smax(max(d, p.z), abs(bare) - 3.4, 2.5);
}

float glove(vec3 p) {
	vec3 h = transpose(HAND_AXES) * (vec3(abs(p.x), p.yz) - J_HAND);
	float d = hand(h) - 3.4 - 0.7 * noise(p * 0.05);
	d = smin(d, ell(h - vec3(-3.0, 4.0, 50.0), vec3(36.0, 15.0, 44.0)), 6.0);              // thick wool over the back of the hand
	return smax(d, -58.0 - h.z, 2.0);
}

float breeches(vec3 p, float plain) {
	float d = trousers(p, vec3(116.0, 104.0, 76.0), 330.0, 26.0, plain);
	return smax(d, p.y - 960.0, 6.0);
}

// A heavy boot. f: from the ankle, on the floor.
const float SHAFT = 392.0;
float boot(vec3 p, float plain) {
	vec3 q = vec3(abs(p.x), p.yz), f = q - vec3(J_FOOT.x, 0.0, J_FOOT.z);
	float d = ell(f - vec3(0.0, 44.0, 22.0), vec3(44.0, 50.0, 50.0));
	d = smin(d, flat_cone(f, vec3(0.0, 84.0, 4.0), vec3(5.0, 46.0, -96.0), 55.0, 42.0, vec3(0, 1, 0), 0.90), 12.0);
	d = smin(d, ell(f - vec3(6.0, 44.0, -128.0), vec3(57.0, 45.0, 66.0)), 12.0);                                    // a round toe
	vec3 a = J_FOOT + vec3(0.0, 8.0, 4.0), b = mix(J_FOOT, J_SHIN, 0.86);
	d = smin(d, cone(q, a, b, 60.0, 90.0), 14.0);
	float s = q.y, turn = atan(f.x, -f.z), n = noise(p * 0.018 + 5.0);
	if (plain < 0.5) {
		float ankle = ridge((s - 118.0) / 15.0 + 0.9 * sin(turn * 1.0 + 0.4) + 2.0 * n) * bell(s - 128.0, 44.0);
		float shaft = ridge((s - 260.0) / 34.0 + 1.4 * sin(turn * 2.0) + 2.4 * n) * smoothstep(170.0, 230.0, s);
		d -= 5.5 * ankle + 3.5 * shaft + 2.0 * n - 2.0;
		d -= 3.0 * smoothstep(352.0, 356.0, s);                                                                      // the edge is turned back
		g_fold = clamp(0.35 + 0.65 * (ankle * bell(s - 128.0, 50.0) + 0.6 * shaft), 0.0, 1.0);
	}
	d = smax(d, s - SHAFT, 3.0);
	if (plain < 0.5) {
		float in_ = max(cone(q, a, b, 50.0, 82.0), 290.0 - s);
		g_in = smoothstep(3.0, 0.0, in_);
		d = smax(d, -in_, 2.0);
	}
	d = smax(d, 13.0 - p.y, 3.0);
	// the sole stands out all around, with a heel
	vec2 o = f.xz;
	float out_ = smin(ell2(o - vec2(5.0, -118.0), vec2(62.0, 80.0)), ell2(o - vec2(0.0, 18.0), vec2(48.0, 58.0)), 26.0);
	float sole = max(out_, abs(p.y - 9.5) - 9.5);
	sole = max(sole, -max(max(abs(f.z + 28.0) - 24.0, p.y - 9.0), -1e3));                                           // hollow before the heel
	return smin(d, sole, 1.5);
}

// The beard: a mass that parts at the mouth and hangs onto the chest. h: millimetres from the middle between the eyes.
float beard(vec3 h, float plain) {
	vec3 q = vec3(abs(h.x), h.yz);
	float d = ell(q - vec3(0.0, -100.0, -4.0), vec3(72.0, 52.0, 47.0));                                             // jaw
	d = smin(d, ell(q - vec3(0.0, -150.0, -34.0), vec3(68.0, 62.0, 42.0)), 22.0);
	d = smin(d, ell(q - vec3(0.0, -206.0, -66.0), vec3(47.0, 48.0, 30.0)), 24.0);                                   // the end, on the chest
	d = smin(d, cone(q, vec3(70.0, -16.0, 55.0), vec3(58.0, -74.0, 24.0), 11.0, 27.0), 14.0);                       // before the ears
	d = smin(d, cone(q, vec3(56.0, -48.0, 12.0), vec3(40.0, -78.0, -2.0), 9.0, 18.0), 10.0);                        // cheeks
	float lip = cone(vec3(q.x, h.y, h.z), vec3(0.0, -76.0, -38.0), vec3(13.0, -74.5, -36.0), 5.5, 4.0);
	d = smax(d, -lip, 4.0);
	float m = cone(q, vec3(5.0, -57.0, -36.0), vec3(30.0, -64.0, -28.0), 9.0, 10.0);                                 // moustache
	m = smin(m, cone(q, vec3(30.0, -64.0, -28.0), vec3(60.0, -60.0, -10.0), 9.5, 4.0), 5.0);
	m = max(m, 3.0 - q.x);
	d = min(d, m);
	// the hair that is left, from ear to ear
	float back = ell(h - vec3(0.0, 34.0, 82.0), vec3(82.0, 86.0, 97.0));
	back = smax(back, h.y - 30.0 - 6.0 * noise(h * 0.05), 8.0);
	back = smax(back, -(h.z - 74.0 - 0.45 * max(-h.y, 0.0)), 6.0);
	back = smax(back, -100.0 - h.y, 10.0);
	back = smin(back, cone(q, vec3(46.0, -30.0, 120.0), vec3(42.0, -92.0, 116.0), 34.0, 30.0), 16.0);
	d = min(d, back);
	if (plain < 0.5) {
		float way = atan(h.x, 60.0 - h.z) * 26.0;
		vec3 w = vec3(h.x * 0.10 + 1.8 * sin(h.y * 0.035 + h.x * 0.03), h.y * 0.018, h.z * 0.10);
		float locks = ridge(way * 0.62 + 2.6 * noise(w * 0.55) + 1.1 * sin(h.y * 0.05));
		d -= 5.0 * (locks - 0.55) + 2.2 * noise(vec3(h.x, h.y * 0.25, h.z) * 0.22);
		g_fold = clamp(locks, 0.0, 1.0);
	}
	return d;
}

// The cap in the space of the head joint. It leans back and falls over to the right.
const vec3 HEAD_EYES = EYES - J_HEAD;
vec3 tail(int i) { return i == 0 ? vec3(0.0, 62.0, 80.0) : i == 1 ? vec3(12.0, 142.0, 112.0) : i == 2 ? vec3(56.0, 168.0, 158.0) : i == 3 ? vec3(98.0, 122.0, 186.0) : vec3(112.0, 62.0, 192.0); }
float cap(vec3 h, float plain) {
	float d = ell(h - vec3(0.0, 52.0, 80.0), vec3(86.0, 74.0, 101.0));
	d = smin(d, cone(h, tail(0) + vec3(0.0, 20.0, 8.0), tail(1), 72.0, 44.0), 16.0);
	d = smin(d, cone(h, tail(1), tail(2), 43.0, 29.0), 12.0);
	d = smin(d, cone(h, tail(2), tail(3), 28.0, 19.0), 10.0);
	d = smin(d, cone(h, tail(3), tail(4), 19.0, 10.0), 8.0);
	if (plain < 0.5) {
		float n = noise(h * 0.02), k = ridge(dot(h, normalize(vec3(0.5, 0.2, 0.8))) / 17.0 + 2.0 * n) * smoothstep(110.0, 150.0, h.y + 0.4 * h.x);
		d -= 5.0 * k + 3.0 * n;
		g_fold = clamp(0.45 + 0.55 * k + 0.2 * n, 0.0, 1.0);
	}
	d = smax(d, -8.0 - (h.y - 33.0) * 0.952 - (h.z - 79.0) * 0.305, 3.0);                   // the rim is higher in front
	return plain > 0.5 ? d : max(d, -ell(h - vec3(0.0, 36.0, 80.0), vec3(80.0, 80.0, 95.0)));
}

float cap_wool(vec3 h, float plain) {
	vec3 c = h - vec3(0.0, 33.0, 79.0);
	c.yz = vec2(c.y * 0.952 + c.z * 0.305, c.z * 0.952 - c.y * 0.305);                     // higher in front
	float ring = oval(c.xz, vec2(83.0, 98.0), 2.1);
	float d = length(max(abs(vec2(ring, c.y)) - vec2(4.0, 15.0), 0.0)) - 14.0;
	return d - (plain > 0.5 ? 0.0 : curls(h + 40.0) * 0.8);
}

float bobble(vec3 h, float plain) { return ball(h - tail(4) - vec3(2.0, -14.0, 2.0), 27.0) - (plain > 0.5 ? 0.0 : curls(h * 1.3) * 0.8); }

float map(vec3 p) {
	if (PART < 20) {
		float d = robin_map(p);
		if (PART != 0) return d;
		vec3 h = p * 1000.0 - EYES, q = vec3(abs(h.x), h.yz);
		// cheeks like apples and a nose like a small potato: laid on as soft bumps, so lids and lips still move
		float f = 7.5 * puff(q, vec3(40.0, -30.0, -8.0), vec3(19.0, 17.0, 24.0)) + 5.0 * puff(q, vec3(52.0, -58.0, 14.0), vec3(24.0, 26.0, 34.0));
		f -= 1.2 * puff(q, vec3(26.0, -14.0, -14.0), vec3(12.0, 4.0, 14.0));                // below the eyes
		d -= f * 0.001;
		float n = ell(h - vec3(0.0, -33.0, -34.0), vec3(14.5, 13.5, 14.5));
		n = smin(n, ell(q - vec3(13.0, -37.0, -22.0), vec3(8.0, 9.0, 11.0)), 4.0);
		return smin(d * 1000.0, n, 5.0) * 0.001;
	}
	p *= 1000.0;
	float d = 1e3, plain = PART >= 40 ? 1.0 : 0.0;
	int piece = PART >= 40 ? PART - 20 : PART;
	g_slow = vec3(noise(p * 0.009), noise(p * 0.009 + 31.0), noise(p * 0.019 + 7.0));
	g_soft = vec2(noise(p * 0.016 + 3.0), noise(p * 0.016 + 50.0));
	g_a = 1e3;
	g_b = 1e3;
	g_in = 0.0;
	g_fold = 0.7;
	if (piece == 20) d = glove(p);
	else if (piece == 21) d = coat(p, plain);
	else if (piece == 22) d = wool(p, plain);
	else if (piece == 23) d = belt(p);
	else if (piece == 24) d = breeches(p, plain);
	else if (piece == 25) d = boot(p, plain);
	else if (piece == 26) d = beard(p - EYES, plain);
	else if (piece == 27) d = cap(p - HEAD_EYES, plain);
	else if (piece == 28) d = cap_wool(p - HEAD_EYES, plain);
	else if (piece == 29) d = bobble(p - HEAD_EYES, plain);
	else if (piece == 30) d = buckle(p);
	else if (piece == 31) d = boot(p + vec3(J_FOOT.x, 0.0, J_FOOT.z), plain);
	d += plain * (piece == 21 || piece == 24 ? 9.0 : 3.0);
	more[0] = g_a;
	more[1] = g_b;
	more[2] = g_fold;
	more[3] = g_in;
	return d * 0.001;
}

void paint(inout Point o) {
	if (PART < 20) {
		robin_paint(o);
		return;
	}
	vec3 p = o.p * 1000.0, q = vec3(abs(p.x), p.yz);
	int right = p.x > 0.0 ? 1 : 0, piece = PART >= 40 ? PART - 20 : PART;
	o.custom0 = vec4(o.p, float(piece));
	o.color = vec4(smoothstep(0.25, 0.95, sky), more[3], 0.0, more[2]);
	o.along = vec3(0.0, 1.0, 0.0);
	if (piece == 20) {
		weigh_hand(q, right);
	} else if (piece == 24) {
		float on_leg = mix(gate(26.0, more[0] - more[1]), 1.0, smoothstep(845.0, 815.0, p.y));
		weigh_trunk(p, 1.0 - on_leg);
		weigh_leg(q, right, on_leg);
	} else if (piece == 25) {
		int o_ = right * LEG_BONES;
		float r = share(B_SHIN_L + o_, 1.0, gate(30.0, dot(q - J_FOOT - vec3(0.0, 26.0, 0.0), normalize(vec3(0.0, -0.80, -0.60)))));
		r = share(B_FOOT_L + o_, r, gate(16.0, dot(q - J_TOES, normalize(vec3(0.0, -0.10, -1.0)))));
		weight_of[B_TOES_L + o_] += r;
	} else if (piece == 26) {
		vec3 h = p - EYES;
		float chew = 0.75 * smoothstep(-70.0, -84.0, h.y) * smoothstep(60.0, 10.0, h.z) * smoothstep(-230.0, -120.0, h.y);
		weight_of[B_JAW] += chew;
		weight_of[B_HEAD] += 1.0 - chew;
		o.color.b = smoothstep(-110.0, -230.0, h.y);
	} else if (piece >= 27 && piece <= 29) {
		vec3 h = p - HEAD_EYES;
		weight_of[B_HEAD] += 1.0;
		// 0 on the head .. 1 at the bobble
		float a = along(h, tail(1) - vec3(0.0, 40.0, 10.0), tail(2)), b = along(h, tail(2), tail(3)), c = along(h, tail(3), tail(4));
		o.color.b = piece == 28 ? 0.0 : piece == 29 ? 1.0 : clamp((a * 0.35 + b * 0.35 + c * 0.30) * smoothstep(-20.0, 30.0, h.x + 0.5 * (h.y - 120.0)), 0.0, 1.0);
	} else if (piece == 31) {
		weight_of[0] += 1.0;
	} else {
		float on_arm = piece == 22 ? step(more[1], more[0]) : piece == 21 ? gate(17.0, more[0] - more[1]) * smoothstep(60.0, 120.0, q.x) * smoothstep(1000.0, 1060.0, p.y + 0.6 * max(q.x - 200.0, 0.0)) : 0.0;
		float top = smoothstep(1360.0, 1420.0, p.y) * smoothstep(70.0, 130.0, q.x) * (1.0 - on_arm);
		float rest_ = (1.0 - on_arm) * (1.0 - top), down = smoothstep(960.0, 780.0, p.y) * 0.9, to_right = gate(85.0, p.x);
		weigh_leg(q, 1, rest_ * down * to_right);
		weigh_leg(q, 0, rest_ * down * (1.0 - to_right));
		weigh_trunk(p, rest_ * (1.0 - down));
		weight_of[B_CLAVICLE_L + right * ARM_BONES] += top;
		weigh_arm(q, right, on_arm);
	}
}
