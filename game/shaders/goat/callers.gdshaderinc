// The shapes of the people who ring the bell, written behind the shape of Robin (shaders/human/shape.gdshaderinc, whose map() and paint() are called robin_map and robin_paint here).
// Same bones, same eyes, a face that moves the same way. Millimetres inside, metres outside.
// Pat, the plumber:  PART 0 head, 41 hands with bare forearms, 50 sweatshirt with pushed up sleeves, 51 dungarees, 52 boots, 53 flat cap, 54 moustache.
// Alex, the guest:   PART 40 head, 1 hands, 60 fine roll-neck, 61 trousers, 62 shoes, 7 the coat (Robin's bathrobe, of camel wool).      Plus 100: plain and a little thinner, for the shadow.

// x: height, y: front, z: half width, w: back
const int BURLY_N = 10;
const vec4 BURLY[BURLY_N] = vec4[](
	vec4(860.0, -126.0, 188.0, 130.0), vec4(940.0, -164.0, 194.0, 130.0), vec4(1020.0, -188.0, 196.0, 120.0), vec4(1100.0, -194.0, 194.0, 114.0), vec4(1180.0, -184.0, 190.0, 115.0),
	vec4(1270.0, -160.0, 186.0, 119.0), vec4(1350.0, -130.0, 178.0, 117.0), vec4(1400.0, -99.0, 164.0, 109.0), vec4(1434.0, -68.0, 130.0, 105.0), vec4(1462.0, -40.0, 82.0, 102.0));
TABLE(burly_at, BURLY_N, BURLY)
const int SLIM_N = 10;
const vec4 SLIM[SLIM_N] = vec4[](
	vec4(862.0, -80.0, 132.0, 92.0), vec4(945.0, -80.0, 134.0, 92.0), vec4(1004.0, -100.0, 150.0, 106.0), vec4(1080.0, -102.0, 143.0, 97.0), vec4(1160.0, -110.0, 147.0, 97.0),
	vec4(1250.0, -117.0, 153.0, 102.0), vec4(1330.0, -109.0, 157.0, 104.0), vec4(1395.0, -86.0, 153.0, 98.0), vec4(1434.0, -58.0, 119.0, 98.0), vec4(1462.0, -34.0, 74.0, 98.0));
TABLE(slim_at, SLIM_N, SLIM)

float hull(vec3 p, vec3 s, float n) {
	float mid = (s.x + s.z) * 0.5, deep = (s.z - s.x) * 0.5;
	return oval(vec2(p.x, p.z - mid), vec2(s.y, deep) - 12.0, n) - 12.0;
}

// A sleeve that ends anywhere on the arm. thick: radius at shoulder, elbow, end. bunch: how much it is pushed together before its end.
float any_sleeve(vec3 q, vec3 thick, float end, float bunch, float plain) {
	vec4 l = arm(q);
	float s = l.x, r = s < ARM_1 ? mix(thick.x, thick.y, smoothstep(-20.0, ARM_1, s)) : mix(thick.y, thick.z, smoothstep(ARM_1, max(end, ARM_1 + 1.0), s));
	r -= 15.0 * clamp(dot(q - J_UPPERARM, vec3(0.786, 0.617, 0.0)) / 60.0, 0.0, 1.0) * smoothstep(170.0, 10.0, s);
	float f = 0.0, high = 1.0;
	if (plain < 0.5) {
		vec2 n = g_soft;
		float in_ = 0.5 + 0.5 * cos(l.z);
		float elbow = ridge((s - ARM_1) / 13.0 + 1.0 * sin(l.z) + 2.0 * n.x) * bell(s - ARM_1, 56.0) * (0.15 + 0.85 * in_);
		float stack = ridge((s - end) / 11.0 + 1.3 * sin(l.z + 1.9) + 2.2 * n.y) * smoothstep(end - 120.0, end - 24.0, s) * smoothstep(end - 1.0, end - 9.0, s);
		float drop = ridge(l.z * 1.5 + s / 38.0 + 1.5 * n.x) * smoothstep(-10.0, 60.0, s) * smoothstep(ARM_1 + 10.0, 120.0, s);
		f = 6.5 * elbow + 9.5 * bunch * stack + 3.6 * drop - 2.4 * bell(s - ARM_1, 60.0) - 3.0 * bunch * smoothstep(end - 120.0, end - 24.0, s) + 1.6 * n.y;
		high = clamp(0.45 + f / 11.0, 0.0, 1.0);
	}
	g_fold = high;
	return smax(smax(l.y - r - f, s - end, 3.0), -35.0 - s, 30.0);
}

// A top with sleeves. s: the numbers of the trunk at this height, folds: how deep.
float top_of(vec3 p, vec3 s, float low, vec3 thick, float end, float bunch, float folds, float plain) {
	vec3 q = vec3(abs(p.x), p.yz);
	float a = around(p, (s.x + s.z) * 0.5), f = 0.0;
	if (plain < 0.5) {
		vec3 pit = q - vec3(158.0, 1290.0, 0.0);
		float pull = ridge(dot(pit, normalize(vec3(0.55, 0.83, 0.0))) / 16.0 + 1.6 * g_slow.z) * bell(dot(pit, vec3(0.83, -0.55, 0.0)) + 30.0, 64.0) * bell(dot(pit.xy, vec2(0.55, 0.83)), 58.0);
		float hang = ridge(a * 3.0 + 2.2 * g_slow.x + p.y * 0.003) * smoothstep(1330.0, 1080.0, p.y);
		float waist = ridge((p.y - 985.0) / 15.0 + 1.3 * sin(a * 2.0 + 0.7) + 2.2 * g_slow.x) * bell(p.y - 1000.0, 62.0);
		f = folds * (4.5 * pull + 5.0 * (hang - 0.5) + 5.0 * (waist - 0.3) * step(low, 990.0) + 4.0 * g_slow.z);
	}
	float high = clamp(0.62 + f / 13.0, 0.0, 1.0);
	g_a = hull(p, s, 2.3) - f;
	g_a = smax(g_a, low - p.y, 3.5);
	g_a = smax(g_a, p.y - 1456.0 - 0.31 * clamp(p.z - 22.0, 0.0, 90.0), 6.0);
	g_b = any_sleeve(q, thick, end, bunch, plain);
	float f2 = g_fold;
	g_fold = mix(high, f2, smoothstep(-20.0, 20.0, g_a - g_b));
	return smin(g_a, g_b, 12.0);
}

// The place in the frame of the neck, which leans ahead.
vec3 at_neck(vec3 p) {
	vec3 c = p - vec3(0.0, 1447.0, 22.0);
	return vec3(c.x, c.y * 0.955 - c.z * 0.296, c.z * 0.955 + c.y * 0.296);
}

float sweatshirt(vec3 p, float plain) {
	float d = top_of(p, burly_at(clamp(p.y, 930.0, 1462.0)), 960.0, vec3(74.0, 64.0, 55.0), ARM_1 + 74.0, 1.0, 1.0, plain);
	if (plain > 0.5) return d;
	vec3 c = at_neck(p);
	float ring = oval(c.xz, vec2(73.0, 71.0), 2.0);
	d = smax(d, -max(ring + 3.0, -c.y - mix(60.0, 6.0, smoothstep(0.0, 45.0, p.z))), 4.0);
	d = smin(d, length(vec2(max(abs(c.y - 1.0) - 7.0, 0.0), ring)) - 4.4, 2.0);
	vec4 l = arm(vec3(abs(p.x), p.yz));
	float in_cuff = max(l.y - 47.0, ARM_1 + 40.0 - l.x);
	g_in = smoothstep(2.0, 0.0, in_cuff);
	return smax(d, -in_cuff, 1.6);
}

// Dungarees: trousers, a bib in front, a panel behind, two straps over the shoulders with their buckles, a pocket.
const vec2 BUCKLE = vec2(93.0, 1296.0);
float strap_x(vec3 p) { return p.z < 25.0 ? mix(97.0, BUCKLE.x, smoothstep(1420.0, 1290.0, p.y)) : mix(97.0, 44.0, smoothstep(1440.0, 1240.0, p.y)); }

float dungarees(vec3 p, float plain) {
	float d = trousers(p, vec3(108.0, 88.0, 84.0), 62.0, 17.0, plain);
	float hips = g_a, leg_ = g_b, fold = g_fold, in_ = g_in;
	vec3 s = burly_at(clamp(p.y, 862.0, 1462.0));
	float a = around(p, (s.x + s.z) * 0.5), f = 0.0, side = abs(p.x);
	if (plain < 0.5) f = 3.4 * (ridge(a * 3.0 + 2.0 * g_slow.x) - 0.5) + 5.0 * (ridge((p.y - 1010.0) / 18.0 + 1.5 * sin(a * 2.0 + 0.4) + 2.2 * g_slow.x) - 0.35) * bell(p.y - 1030.0, 70.0) + 2.4 * g_slow.z;
	float shirt = hull(p, s, 2.3), over = shirt - 6.0 - f;
	float front = smoothstep(25.0, -25.0, p.z);
	float top = mix(mix(1072.0, 1252.0, smoothstep(152.0, 62.0, side)), mix(1072.0, 1318.0, smoothstep(158.0, 112.0, side)), front);
	float up = smax(smax(over, p.y - top, 3.0), 930.0 - p.y, 20.0);
	d = smin(d, up, 16.0);
	g_a = min(hips, up);
	g_b = leg_;
	g_fold = mix(clamp(0.62 + f / 10.0, 0.0, 1.0), fold, smoothstep(1000.0, 900.0, p.y));
	g_in = in_ * step(p.y, 700.0);
	if (plain > 0.5) return d;
	float x = strap_x(p), band = max(abs(side - x) - 19.0, 1215.0 - p.y), on_top = smax(shirt, p.y - 1449.0 - 0.10 * (97.0 - side), 9.0);
	d = min(d, smax(max(abs(on_top - 5.5) - 3.6, band), -max(over - 1.0, p.y - top + 8.0), 1.0));
	vec2 b = abs(vec2(p.x, p.y - 1208.0)) - vec2(64.0, 54.0);                                      // the pocket on the bib
	d = min(d, max(max(abs(over - 1.6) - 1.8, max(b.x, b.y)), p.z));
	vec2 u = abs(vec2(side, p.y) - BUCKLE);
	float buckle = max(max(abs(over - 5.5) - 2.6, max(u.x - 21.0, u.y - 17.0)), -max(u.x - 16.0, u.y - 6.0) - 100.0 * step(p.y, BUCKLE.y - 9.0));
	return min(d, max(buckle, p.z));
}

// neat: 0 a boot for building sites .. 1 a shoe for visits
float shoe(vec3 p, float neat, float plain) {
	vec3 q = vec3(abs(p.x), p.yz), f = q - vec3(J_FOOT.x, 0.0, J_FOOT.z);
	float g = mix(1.0, 0.86, neat), low = mix(18.0, 11.0, neat);
	float d = ell(f - vec3(0.0, 42.0, 18.0), vec3(41.0, 46.0, 47.0) * g);
	d = smin(d, flat_cone(f, vec3(0.0, 80.0 * g, 0.0), vec3(5.0, 42.0 * g, -94.0), 48.0 * g, 37.0 * g, vec3(0, 1, 0), 0.92), 10.0);
	d = smin(d, ell(f - vec3(5.0, mix(39.0, 27.0, neat), mix(-126.0, -132.0, neat)), vec3(51.0, 37.0, 62.0) * vec3(g, mix(1.0, 0.70, neat), mix(1.0, 1.10, neat))), 12.0);
	d = smin(d, cone(q, J_FOOT + vec3(0.0, 8.0, 2.0), mix(J_FOOT, J_SHIN, 0.32), mix(47.0, 37.0, neat), mix(55.0, 40.0, neat)), 10.0);
	float s = q.y, turn = atan(f.x, -f.z), n = noise(p * 0.018 + 5.0), top = mix(205.0, 96.0, neat);
	if (plain < 0.5) {
		float ankle = ridge((s - 112.0) / 13.0 + 0.9 * sin(turn + 0.4) + 2.0 * n) * bell(s - 116.0, 36.0) * (1.0 - 0.7 * neat);
		float step_ = ridge(f.z / 9.0 + 1.5 * n) * bell(f.z + 78.0, 22.0) * smoothstep(30.0, 60.0, s);         // where the foot bends
		d -= mix(5.0, 1.6, neat) * ankle + mix(1.8, 1.2, neat) * step_ + 1.2 * n - 1.4;
		float lace = max(abs(f.x - 2.0) - mix(17.0, 12.0, neat), abs(f.z + 52.0 - 0.55 * (s - 70.0)) - 44.0);
		d -= mix(3.0, 1.2, neat) * smoothstep(3.0, -3.0, lace) * smoothstep(52.0, 66.0, s);                    // the tongue
		g_fold = clamp(0.40 + 0.6 * (ankle + 0.6 * step_), 0.0, 1.0);
	}
	d = smax(d, s - top + 8.0 * neat * smoothstep(0.0, -60.0, f.z), 3.0);
	if (plain < 0.5) {
		float in_ = max(cone(q, J_FOOT + vec3(0.0, 8.0, 2.0), mix(J_FOOT, J_SHIN, 0.32), mix(41.0, 33.0, neat), mix(49.0, 36.0, neat)), top - 40.0 - s);
		g_in = smoothstep(3.0, 0.0, in_);
		d = smax(d, -in_, 2.0);
	}
	d = smax(d, low - 5.0 - p.y, 3.0);
	vec2 o = f.xz;
	float out_ = smin(ell2(o - vec2(5.0, mix(-116.0, -122.0, neat)), vec2(56.0, 74.0) * vec2(g, 1.0)), ell2(o - vec2(0.0, 18.0), vec2(45.0, 54.0) * g), 24.0);
	float sole = max(out_, abs(p.y - low * 0.5) - low * 0.5);
	sole = max(sole, -max(abs(f.z + 28.0) - 24.0, p.y - low * 0.45));                                         // hollow before the heel
	if (neat < 0.5 && plain < 0.5) {
		float lug = max(abs(fract((f.z + abs(f.x - 4.0) * 0.5) / 22.0) - 0.5) * 22.0 - 3.6, 5.0 - p.y);         // the tread, one sees it when he lies on his back
		sole = max(sole, -max(-lug - 4.0, max(p.y - 5.0, abs(f.x - 4.0) - 40.0)));
	}
	return smin(d, sole, 1.4);
}

// h: from the middle between the eyes.
float flat_cap(vec3 h, float plain) {
	float d = ell(h - vec3(0.0, 58.0, 78.0), vec3(90.0, 57.0, 106.0));
	d = smin(d, ell(h - vec3(0.0, 68.0, 22.0), vec3(80.0, 34.0, 66.0)), 14.0);                                  // the crown falls onto the peak
	vec3 k = turn_x(h - vec3(0.0, 53.0, -26.0), 0.30);
	k.y += 0.0030 * k.x * k.x;
	float peak = ell(k, vec3(66.0, 60.0, 46.0));
	peak = max(peak, abs(k.y) - 2.6);
	d = smax(d, -(h.y - 43.0) - 0.16 * (h.z - 20.0) - 0.0012 * h.x * h.x, 4.0);
	if (plain < 0.5) {
		float n = noise(h * 0.024);
		d -= 2.6 * n + 2.0 * ridge(atan(h.x, h.z - 78.0) * 4.0 + n) * smoothstep(100.0, 82.0, h.y);
		g_fold = clamp(0.6 + 0.4 * n, 0.0, 1.0);
	}
	d = smin(d, peak, 3.0);
	return plain > 0.5 ? d : max(d, -ell(h - vec3(0.0, 40.0, 79.0), vec3(76.5, 72.0, 90.0)));
}

float moustache(vec3 h) {
	vec3 q = vec3(abs(h.x), h.yz);
	float m = cone(q, vec3(5.0, -54.5, -35.0), vec3(27.0, -61.0, -28.0), 8.0, 8.5);
	m = smin(m, cone(q, vec3(27.0, -61.0, -28.0), vec3(43.0, -76.0, -14.0), 8.5, 3.5), 5.0);
	return m;
}

float roll_neck(vec3 p, float plain) {
	float d = top_of(p, slim_at(clamp(p.y, 862.0, 1462.0)), 945.0, vec3(57.0, 47.0, 36.0), ARM_1 + ARM_2 - 4.0, 0.18, 0.62, plain);
	if (plain > 0.5) return d;
	vec3 c = at_neck(p);
	float ring = oval(c.xz, vec2(69.0, 71.0), 2.0);
	d = smax(d, -max(ring + 3.0, -c.y - mix(60.0, 6.0, smoothstep(0.0, 45.0, p.z))), 4.0);
	float n = g_slow.x * 2.0;
	d = smin(d, length(vec2(max(abs(c.y - 22.0 - n) - 21.0, 0.0), ring - 3.0)) - 6.5, 5.0);                      // turned down once
	d = smin(d, length(vec2(max(abs(c.y - 30.0) - 24.0, 0.0), ring + 5.0)) - 4.0, 1.0);
	vec4 l = arm(vec3(abs(p.x), p.yz));
	float in_hem = max(hull(p, slim_at(945.0), 2.3) + 7.0, p.y - 985.0), in_cuff = max(l.y - 31.0, ARM_1 + ARM_2 - 40.0 - l.x);
	g_in = max(smoothstep(3.0, 0.0, in_hem), smoothstep(2.0, 0.0, in_cuff));
	return smax(smax(d, -in_hem, 2.0), -in_cuff, 1.5);
}

float slacks(vec3 p, float plain) {
	float d = trousers(p, vec3(89.0, 62.0, 58.0), 74.0, -1.0, plain);
	vec4 l = leg(vec3(abs(p.x), p.yz));
	return d - (plain > 0.5 ? 0.0 : 2.6 * exp(-pow(l.z / 0.16, 2.0)) * smoothstep(120.0, 220.0, l.x));           // a crease down the front
}

float bare_arm(vec3 p) {
	vec3 q = vec3(abs(p.x), p.yz);
	float d = hand(transpose(HAND_AXES) * (q - J_HAND));
	float a = cone(q, mix(J_FOREARM, J_HAND, -0.06), mix(J_FOREARM, J_HAND, 0.42), 43.0, 41.0);
	a = smin(a, cone(q, mix(J_FOREARM, J_HAND, 0.42), mix(J_FOREARM, J_HAND, 0.92), 41.0, 27.5), 16.0);
	return smin(d, a, 9.0);
}

float map(vec3 p) {
	if (PART > 0 && PART < 40 || PART == 107) return robin_map(p);
	float plain = PART >= 100 ? 1.0 : 0.0, d = 1e3;
	int piece = PART >= 100 ? PART - 100 : PART;
	p *= 1000.0;
	g_slow = vec3(noise(p * 0.009), noise(p * 0.009 + 31.0), noise(p * 0.019 + 7.0));
	g_soft = vec2(noise(p * 0.016 + 3.0), noise(p * 0.016 + 50.0));
	g_a = 1e3;
	g_b = 1e3;
	g_in = 0.0;
	g_fold = 0.7;
	vec3 h = p - EYES, k = vec3(abs(h.x), h.yz);
	if (piece == 0) {                                 // Pat: jowls, a nose like a potato, a second chin
		d = smax(head(h, plain), 1344.0 - p.y, 3.0);
		if (plain < 0.5) {
			float e = 1.0 * puff(k, vec3(27.0, -15.0, -13.0), vec3(12.0, 4.0, 14.0));           // tired eyes, friendly
			e -= 4.6 * puff(k, vec3(42.0, -32.0, -6.0), vec3(19.0, 17.0, 26.0)) + 7.0 * puff(k, vec3(54.0, -72.0, 18.0), vec3(25.0, 25.0, 36.0)) + 1.5 * puff(k, vec3(24.0, 24.0, -16.0), vec3(26.0, 8.0, 20.0));
			d += e;
			g_b += e;                             // the paint takes what lies deeper than the skin for the inside of the mouth
			float n = smin(ell(h - vec3(0.0, -34.0, -34.0), vec3(12.8, 11.8, 13.6)), ell(k - vec3(12.5, -38.0, -22.0), vec3(7.4, 8.6, 10.6)), 4.0);
			d = smin(smin(d, n, 4.5), ell(h - vec3(0.0, -121.0, 26.0), vec3(47.0, 20.0, 40.0)), 12.0);
		}
	} else if (piece == 40) {                         // Alex: a narrow face, cheekbones, a small straight chin
		d = smax(head(h, plain), 1344.0 - p.y, 3.0);
		if (plain < 0.5) {
			float e = 3.2 * puff(k, vec3(50.0, -62.0, 16.0), vec3(18.0, 24.0, 34.0)) - 1.8 * puff(k, vec3(52.0, -17.0, 8.0), vec3(17.0, 11.0, 24.0)) - 2.4 * puff(k, vec3(0.0, -103.0, -20.0), vec3(13.0, 9.0, 20.0));
			d += e;
			g_b += e;
		}
	} else if (piece == 41) d = bare_arm(p);
	else if (piece == 50) d = sweatshirt(p, plain);
	else if (piece == 51) d = dungarees(p, plain);
	else if (piece == 52) d = shoe(p, 0.0, plain);
	else if (piece == 53) d = flat_cap(h, plain);
	else if (piece == 54) d = moustache(h);
	else if (piece == 60) d = roll_neck(p, plain);
	else if (piece == 61) d = slacks(p, plain);
	else if (piece == 62) d = shoe(p, 1.0, plain);
	d += plain * (piece == 0 || piece >= 40 && piece < 50 || piece > 51 && piece != 60 && piece != 61 ? 2.5 : 8.0);
	more[0] = g_a;
	more[1] = g_b;
	more[2] = g_fold;
	more[3] = g_in;
	return d * 0.001;
}

void paint(inout Point o) {
	int piece = PART >= 100 ? PART - 100 : PART;
	if (piece < 41) {                                 // both heads, Robin's hands, the coat
		robin_paint(o);
		return;
	}
	vec3 p = o.p * 1000.0, q = vec3(abs(p.x), p.yz);
	int right = p.x > 0.0 ? 1 : 0;
	o.custom0 = vec4(o.p, float(piece));
	o.color = vec4(smoothstep(0.25, 0.95, sky), more[3], 0.0, more[2]);
	o.along = vec3(0.0, 1.0, 0.0);
	if (piece == 41) {
		o.custom0.w = 1.0;                            // skin
		if ((transpose(HAND_AXES) * (q - J_HAND)).z > -14.0) weigh_hand(q, right);
		else weigh_arm(q, right, 1.0);
	} else if (piece == 51 || piece == 61) {
		float on_leg = mix(gate(26.0, more[0] - more[1]), 1.0, smoothstep(845.0, 815.0, p.y)) * smoothstep(960.0, 900.0, p.y), on_top = smoothstep(1390.0, 1430.0, p.y) * smoothstep(60.0, 100.0, q.x);
		weigh_trunk(p, (1.0 - on_leg) * (1.0 - on_top));
		weight_of[B_CLAVICLE_L + right * ARM_BONES] += (1.0 - on_leg) * on_top * 0.6;
		weight_of[B_CHEST] += (1.0 - on_leg) * on_top * 0.4;
		weigh_leg(q, right, on_leg);
	} else if (piece == 52 || piece == 62) {
		int o_ = right * LEG_BONES;
		float r = share(B_SHIN_L + o_, 1.0, gate(28.0, dot(q - J_FOOT - vec3(0.0, 22.0, 0.0), normalize(vec3(0.0, -0.80, -0.60)))));
		r = share(B_FOOT_L + o_, r, gate(15.0, dot(q - J_TOES, normalize(vec3(0.0, -0.10, -1.0)))));
		weight_of[B_TOES_L + o_] += r;
	} else if (piece == 53) {
		weight_of[B_HEAD] += 1.0;
	} else if (piece == 54) {
		weight_of[B_HEAD] += 1.0;
	} else {
		float on_arm = gate(17.0, more[0] - more[1]) * smoothstep(60.0, 120.0, q.x) * smoothstep(1000.0, 1060.0, p.y + 0.6 * max(q.x - 200.0, 0.0));
		float top = smoothstep(1360.0, 1420.0, p.y) * smoothstep(70.0, 130.0, q.x) * (1.0 - on_arm), rest_ = (1.0 - on_arm) * (1.0 - top);
		float down = 0.75 * smoothstep(940.0, 862.0, p.y) * smoothstep(0.0, -70.0, p.z) * smoothstep(20.0, 80.0, q.x);
		weight_of[B_GROIN_L + right * LEG_BONES] += rest_ * down;                                      // the front of the hem comes to lie on the lap
		weigh_trunk(p, rest_ * (1.0 - down));
		weight_of[B_CLAVICLE_L + right * ARM_BONES] += top;
		weigh_arm(q, right, on_arm);
		o.color.b = step(more[1], more[0]);                                                              // on a sleeve
	}
}
