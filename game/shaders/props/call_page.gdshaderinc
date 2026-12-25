// The video call on the desk screen (src/goat/office/video_call.gd): six people drawn from circles and lines, the picture of the camera over the screen, and four buttons for paws.
// Needs dots(), disc() and bar() of set_screen.gdshader. Only the face under the pixel is worked out.
uniform float call = 0.0;
uniform float ring = 0.0;            // somebody calls: a card with a green button
uniform sampler2D lens : filter_linear, repeat_disable;       // what the camera sees
uniform float pin = 0.0;             // 1: all of them have made the picture of the cat big
uniform float mood[6];               // 0 bored 1 smile 2 aww 3 shock 4 laugh 5 waits for an answer 6 cannot hear you 7 sad
uniform float talk[6];
uniform float here[6];               // 0 not in the call, 1 there
uniform vec2 look = vec2(0.0);
uniform float clap = 0.0;
uniform float dog = 0.0;             // 0 asleep, 1 looks at the cat, 2 barks
uniform float dip = 0.0;             // the man who shows his forehead only comes down
uniform float cam5 = 0.0;            // the one without a camera switches it on
uniform float froze = 0.0;           // which face the connection has stopped at
uniform float muted = 0.0;
uniform float hand = 0.0;
uniform float back = 0.0;            // 0 the room, 1 a beach, 2 space
uniform float share = 0.0;
uniform float key = -1.0;            // the button under the paw
uniform vec4 body[8];                // places on the picture where somebody is: x, y, radius, 1 = there
uniform sampler2D names : filter_nearest;     // 8 x 7 letters

float arc(vec2 p, vec2 at, float r, float w, float up) {      // up 1: like a smile, -1: like a frown
	vec2 q = p - at;
	return smoothstep(0.008, -0.004, abs(length(q) - r) - w) * step(0.0, -q.y * up - r * 0.25);
}
float rect(vec2 p, vec2 at, vec2 h, float r) { return smoothstep(0.006, -0.006, length(max(abs(p - at) - h + r, 0.0)) - r); }

float name_of(int who, vec2 g) {
	if (g.x < 0.0 || g.y < 0.0 || g.x >= 8.0 || g.y >= 1.0) return 0.0;
	int id = int(texture(names, (vec2(floor(g.x), float(who)) + 0.5) / vec2(8.0, 7.0)).r * 255.0 + 0.5);
	return dots(id, fract(g));
}

vec3 dog_head(vec2 p, vec3 c, float t) {
	float up = dog > 0.5 ? 0.0 : -0.13, bark = dog > 1.5 ? abs(sin(t * 9.0)) : 0.0;
	p -= vec2(0.27, -0.27 + up + 0.05 * bark);
	float a = dog > 0.5 && dog < 1.5 ? 0.38 * sin(floor(t * 0.7) * 2.4) : 0.0;       // it holds its head to one side, and then to the other
	p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
	vec3 gold = vec3(0.86, 0.62, 0.32), dark = vec3(0.62, 0.38, 0.17);
	c = mix(c, gold * 0.93, disc(p, vec2(0.0, -0.22), vec2(0.15, 0.17)));
	c = mix(c, gold, disc(p, vec2(0.0), vec2(0.125, 0.13)));
	for (float s = -1.0; s < 2.0; s += 2.0) c = mix(c, dark, disc(p, vec2(s * (0.125 + 0.02 * bark), -0.01 + 0.05 * bark), vec2(0.042, 0.10)));
	c = mix(c, vec3(0.35, 0.12, 0.12), disc(p, vec2(0.0, -0.095 - 0.03 * bark), vec2(0.045, 0.02 + 0.045 * bark)));
	if (dog > 0.5 && dog < 1.5) c = mix(c, vec3(0.93, 0.45, 0.48), disc(p, vec2(0.012, -0.115), vec2(0.022, 0.045)));
	c = mix(c, vec3(0.96, 0.84, 0.64), disc(p, vec2(0.0, -0.05), vec2(0.070, 0.052)));
	c = mix(c, vec3(0.07), disc(p, vec2(0.0, -0.022), vec2(0.026, 0.018)));
	for (float s = -1.0; s < 2.0; s += 2.0) c = mix(c, vec3(0.08, 0.05, 0.04), dog < 0.5 ? bar(p, vec2(s * 0.05 - 0.014, 0.035), vec2(s * 0.05 + 0.014, 0.035), 0.003) : disc(p, vec2(s * 0.05, 0.035), vec2(0.017, 0.019)));
	return c;
}

// p: middle of the tile is 0, y up, the tile is 1 high
vec3 person(int who, vec2 p, float t) {
	const vec3 SKIN[6] = vec3[6](vec3(0.96, 0.79, 0.68), vec3(0.90, 0.70, 0.55), vec3(0.93, 0.72, 0.60), vec3(0.66, 0.44, 0.30), vec3(0.95, 0.76, 0.66), vec3(0.55, 0.36, 0.25));
	const vec3 HAIR[6] = vec3[6](vec3(0.78, 0.78, 0.80), vec3(0.72, 0.38, 0.14), vec3(0.20, 0.12, 0.08), vec3(0.08, 0.06, 0.07), vec3(0.85, 0.72, 0.45), vec3(0.95, 0.95, 0.98));
	const vec3 SHIRT[6] = vec3[6](vec3(0.16, 0.19, 0.28), vec3(0.34, 0.55, 0.72), vec3(0.82, 0.36, 0.20), vec3(0.94, 0.77, 0.28), vec3(0.38, 0.58, 0.40), vec3(0.96, 0.74, 0.80));
	const vec3 WALL[6] = vec3[6](vec3(0.55, 0.42, 0.34), vec3(0.74, 0.80, 0.84), vec3(0.86, 0.84, 0.74), vec3(0.62, 0.76, 0.74), vec3(0.92, 0.91, 0.88), vec3(0.62, 0.78, 0.86));
	float m = mood[who], say = talk[who], tt = t;
	vec3 skin = SKIN[who], hair = HAIR[who];
	if (who == 1) {                                               // the picture has stopped, always at the worst moment
		p = (floor(p * 30.0) + 0.5) / 30.0;
		tt = froze * 3.7;
		say = 0.35 + 0.35 * sin(froze * 5.0);
		m = 8.0;
	}
	vec3 c = WALL[who] * (0.92 + 0.16 * p.y);
	if (who == 0) {                                               // books, all of them the same colour
		float row = fract((p.y + 0.5) * 3.2);
		c = mix(c, c * 0.55, step(row, 0.10));
		c = mix(c, 0.35 + 0.22 * cos(vec3(0.0, 1.0, 2.0) + floor(p.x * 26.0) * 1.7), 0.75 * step(0.10, row) * step(row, 0.72 + 0.12 * sin(floor(p.x * 26.0) * 3.0)));
	} else if (who == 2) c = mix(c, vec3(0.95), rect(p, vec2(-0.42, 0.0), vec2(0.20, 0.42), 0.03));
	else if (who == 3) for (int i = 0; i < 5; i++) c = mix(c, vec3(0.24, 0.46, 0.27), bar(p, vec2(-0.55, -0.4), vec2(-0.72 + 0.13 * float(i), 0.20 - 0.05 * abs(float(i) - 2.0)), 0.022));
	else if (who == 4) {                                          // a ceiling and a lamp
		c = mix(c, vec3(0.80, 0.79, 0.76), step(0.0, abs(p.x) - 0.9 + p.y * 0.3));
		c = mix(c, vec3(1.0, 0.97, 0.82), disc(p, vec2(0.34, 0.26), vec2(0.16, 0.06)));
		p.y += 0.50 * (1.0 - dip);
	} else if (who == 5) c = mix(c, c * 0.88, max(step(fract(p.x * 6.0), 0.05), step(fract(p.y * 6.0), 0.05)));
	float bounce = m > 3.5 && m < 4.5 ? 0.018 * abs(sin(tt * 13.0 + float(who))) : 0.006 * sin(tt * 1.3 + float(who) * 2.0);
	float lean = m > 4.5 && m < 6.5 ? 1.18 : m > 1.5 && m < 2.5 ? 1.12 : 1.0;                    // they come closer to see it better
	p = (p - vec2(0.03 * sin(tt * 0.5 + float(who) * 1.7), bounce)) / lean;
	if (m > 5.5 && m < 6.5) p = mat2(vec2(0.97, 0.24), vec2(-0.24, 0.97)) * p;
	// hair behind, shoulders, neck, head
	if (who == 0) c = mix(c, hair * 0.92, rect(p, vec2(0.0, -0.02), vec2(0.225, 0.22), 0.10));
	if (who == 3) c = mix(c, hair, max(disc(p, vec2(0.0, 0.27), vec2(0.085)), disc(p, vec2(0.0, 0.05), vec2(0.205, 0.225))));
	c = mix(c, SHIRT[who], disc(p, vec2(0.0, -0.56), vec2(0.36, 0.27)));
	c = mix(c, skin * 0.86, bar(p, vec2(0.0, -0.20), vec2(0.0, -0.30), 0.062));
	if (who == 0) c = mix(c, vec3(0.94), step(abs(p.x), 0.05 + 0.4 * (p.y + 0.42)) * step(-0.44, p.y) * step(p.y, -0.30));
	for (float s = -1.0; s < 2.0; s += 2.0) c = mix(c, skin * 0.90, disc(p, vec2(s * 0.185, -0.01), vec2(0.028, 0.045)));
	c = mix(c, skin, disc(p, vec2(0.0, -0.01), vec2(0.182, 0.225)));
	if (who == 5) c = mix(c, vec3(0.42, 0.72, 0.50), 0.92 * disc(p, vec2(0.0, -0.01), vec2(0.165, 0.205)) * (1.0 - disc(p, vec2(0.0, -0.105), vec2(0.075, 0.04))));      // an evening mask at ten in the morning
	if (who == 2) c = mix(c, hair, disc(p, vec2(0.0, -0.13), vec2(0.150, 0.125)) * step(p.y, -0.05 + 0.4 * p.x * p.x * 6.0));
	// hair in front
	if (who == 0) c = mix(c, hair, disc(p, vec2(0.0, 0.135), vec2(0.205, 0.115)) * step(0.085 + 0.25 * p.x, p.y));
	if (who == 1) for (int i = 0; i < 6; i++) c = mix(c, hair, disc(p, vec2(-0.15 + 0.06 * float(i), 0.17 + 0.035 * sin(float(i) * 1.3)), vec2(0.06, 0.07)));
	if (who == 2) c = mix(c, hair, disc(p, vec2(0.0, 0.17), vec2(0.185, 0.085)));
	if (who == 3) c = mix(c, hair, disc(p, vec2(0.0, 0.16), vec2(0.180, 0.080)) * step(0.10 + 0.35 * abs(p.x), p.y));
	if (who == 4) for (float s = -1.0; s < 2.0; s += 2.0) c = mix(c, hair, disc(p, vec2(s * 0.165, 0.07), vec2(0.040, 0.085)));       // there is not much left of it
	if (who == 4) c = mix(c, vec3(1.0), 0.45 * disc(p, vec2(-0.05, 0.165), vec2(0.045, 0.020)));
	if (who == 5) { c = mix(c, hair, max(disc(p, vec2(0.0, 0.20), vec2(0.20, 0.10)), disc(p, vec2(0.03, 0.29), vec2(0.13, 0.09)))); c = mix(c, hair * 0.82, bar(p, vec2(-0.15, 0.17), vec2(0.12, 0.29), 0.006)); }
	// eyes
	float blink = step(0.965, fract(tt * 0.23 + float(who) * 0.37)), big = m > 1.5 && m < 3.5 ? 1.45 : m > 4.5 && m < 6.5 ? 1.15 : 1.0;
	float shut = m < 0.5 ? 0.45 : m > 7.5 ? 0.72 : m > 6.5 ? 0.30 : 0.0;
	for (float s = -1.0; s < 2.0; s += 2.0) {
		vec2 at = vec2(s * 0.072, 0.025);
		float raise = m > 1.5 && m < 3.5 ? 0.030 : m > 4.5 && m < 6.5 ? 0.018 : 0.0, slope = m > 6.5 || m > 1.5 && m < 2.5 ? -0.016 : 0.004;
		if (m > 3.5 && m < 4.5) c = mix(c, vec3(0.12, 0.08, 0.08), arc(p, at - vec2(0.0, 0.012), 0.030, 0.005, -1.0));
		else if (blink > 0.5 && m < 7.5) c = mix(c, skin * 0.55, bar(p, at - vec2(0.030, 0.0), at + vec2(0.030, 0.0), 0.004));
		else {
			vec2 e = vec2(0.033, 0.028) * big;
			float open_ = who == 1 && s > 0.0 ? 0.35 : shut;
			float white = disc(p, at, e) * step(p.y, at.y + e.y * (1.0 - 2.0 * open_));
			c = mix(c, vec3(0.98), white);
			vec2 pu = at + (who == 1 ? vec2(s * 0.014, 0.010 * sin(froze)) : look * vec2(0.013, 0.010));
			float r = m > 1.5 && m < 2.5 ? 0.034 : m > 2.5 && m < 3.5 ? 0.011 : 0.017;
			c = mix(c, vec3(0.10, 0.07, 0.06), white * disc(p, pu, vec2(r)));
			c = mix(c, vec3(1.0), white * disc(p, pu + vec2(-0.30, 0.38) * r, vec2(r * 0.34)));
			if (m > 1.5 && m < 2.5) c = mix(c, vec3(1.0), white * disc(p, pu + vec2(0.35, -0.35) * r, vec2(r * 0.18)));
			c = mix(c, skin * 0.62, bar(p, at + vec2(-e.x, e.y * (1.0 - 2.0 * open_)), at + vec2(e.x, e.y * (1.0 - 2.0 * open_)), 0.004) * step(0.1, open_));
		}
		c = mix(c, hair * 0.55, bar(p, at + vec2(-0.034, 0.052 * big + raise + slope * s), at + vec2(0.034, 0.052 * big + raise - slope * s), 0.007));
		if (m > 1.5 && m < 2.5 || m > 3.5 && m < 4.5) c = mix(c, vec3(0.94, 0.42, 0.40), 0.45 * disc(p, vec2(s * 0.115, -0.055), vec2(0.036, 0.022)));
		if (who == 0) c = mix(c, vec3(0.12), smoothstep(0.007, 0.002, abs(length((p - at) / vec2(1.15, 1.0)) - 0.047)));
	}
	if (who == 0) c = mix(c, vec3(0.12), bar(p, vec2(-0.02, 0.03), vec2(0.02, 0.03), 0.003));
	c = mix(c, skin * 0.80, arc(p, vec2(0.0, -0.035), 0.018, 0.004, 1.0));
	// mouth
	vec2 mo = vec2(0.0, -0.110);
	vec3 in_ = vec3(0.42, 0.10, 0.12);
	if (who == 2 && dog > -1.0 && m < 2.5) say = max(say, 0.35 * abs(sin(tt * 7.0)) * step(0.35, fract(tt * 0.21)));         // he eats
	if (m > 2.5 && m < 3.5) c = mix(c, in_, disc(p, mo - vec2(0.0, 0.012), vec2(0.030, 0.042)));
	else if (m > 3.5 && m < 4.5) { float d = disc(p, mo + vec2(0.0, 0.012), vec2(0.070, 0.066)) * step(p.y, mo.y + 0.012); c = mix(c, in_, d); c = mix(c, vec3(0.97), d * step(mo.y - 0.004, p.y)); }
	else if (say > 0.06) { c = mix(c, in_, disc(p, mo, vec2(0.042, 0.008 + 0.042 * say))); c = mix(c, vec3(0.97), disc(p, mo, vec2(0.036, 0.008 + 0.042 * say)) * step(mo.y + 0.018 * say, p.y)); }
	else if (m > 0.5 && m < 2.5) c = mix(c, in_, arc(p, mo + vec2(0.0, 0.040), 0.050, 0.005, 1.0));
	else if (m > 6.5 && m < 7.5) c = mix(c, in_, arc(p, mo - vec2(0.0, 0.045), 0.045, 0.005, -1.0));
	else c = mix(c, in_, bar(p, mo - vec2(0.032, 0.0), mo + vec2(0.032, 0.0), 0.005));
	// hands
	if (who != 1 && clap > 0.05) {
		float o = 0.018 + 0.085 * abs(sin(t * (10.5 + float(who)) + float(who)));
		for (float s = -1.0; s < 2.0; s += 2.0) { c = mix(c, skin * 0.72, disc(p, vec2(s * o, -0.300), vec2(0.045, 0.082) * clap)); c = mix(c, skin * 1.04, disc(p, vec2(s * o, -0.296), vec2(0.038, 0.075) * clap)); }
	} else if (m > 1.5 && m < 2.5 && who != 1) for (float s = -1.0; s < 2.0; s += 2.0) { c = mix(c, skin * 0.76, disc(p, vec2(s * 0.180, -0.125), vec2(0.044, 0.068))); c = mix(c, skin * 1.04, disc(p, vec2(s * 0.180, -0.120), vec2(0.037, 0.061))); }
	else if (m > 5.5 && m < 6.5) { c = mix(c, skin * 0.76, disc(p, vec2(0.225, 0.0), vec2(0.040, 0.075))); c = mix(c, skin * 1.04, disc(p, vec2(0.228, 0.0), vec2(0.032, 0.066))); }
	if (who == 2 && clap < 0.05) {                                 // a bag of crisps, always
		vec2 q = p - vec2(-0.24, -0.33 + 0.05 * sin(tt * 1.9));
		c = mix(c, vec3(0.80, 0.14, 0.12), rect(q, vec2(0.0), vec2(0.095, 0.13), 0.015));
		c = mix(c, vec3(0.98, 0.84, 0.30), disc(q, vec2(0.0), vec2(0.062, 0.050)));
		c = mix(c, skin, disc(q, vec2(0.085, -0.03), vec2(0.035, 0.05)));
	}
	if (who == 3) c = dog_head(p, c, t);
	if (who == 1) c = mix(c, vec3(dot(c, vec3(0.33))), 0.45);
	return c;
}

vec3 tile(int who, vec2 q, float w, float t, float close) {                    // q: 0..1 in the tile, w: how wide it is when it is 1 high
	vec2 p = vec2((q.x - 0.5) * w, 0.5 - q.y);
	vec3 c;
	if (here[who] < 0.5) c = vec3(0.13, 0.15, 0.17);
	else if (who == 5 && cam5 < 0.5) {
		c = vec3(0.16, 0.18, 0.21);
		c = mix(c, vec3(0.52, 0.36, 0.62) * (1.0 + 0.5 * talk[5]), disc(p, vec2(0.0, 0.03), vec2(0.21 + 0.02 * talk[5])));
		c = mix(c, vec3(1.0), dots(9, vec2(p.x, 0.03 - p.y) * 3.2 + 0.5));
	} else c = person(who, p / mix(1.0, 1.28, close) - vec2(0.0, 0.03 * close), t);
	if (who == 1 && here[1] > 0.5) {                               // it is still loading
		float a = atan(p.y, p.x), r = abs(length(p) - 0.10);
		c = mix(c, vec3(1.0), 0.85 * smoothstep(0.020, 0.012, r) * smoothstep(0.1, 0.9, fract(a / 6.2832 + t * 0.9)));
	}
	vec2 g = (vec2(p.x + w * 0.5, 0.5 - p.y) - vec2(0.03, 0.835)) / vec2(0.080, 0.140);
	if (here[who] > 0.5 && g.x > -0.5 && g.x < 8.0 && g.y > -0.2) { c *= 0.45; c = mix(c, vec3(1.0), name_of(who, g)); }
	return c;
}

vec3 behind(vec2 q, vec3 c, float t) {                            // the background that hides the room, and half of the cat
	if (back < 0.5) return c;
	float keep = 0.0;
	for (int i = 0; i < 8; i++) {
		if (body[i].w < 0.5) continue;
		float wob = 0.18 * sin(q.x * 40.0 + t * 3.0 + float(i)) + 0.15 * sin(q.y * 31.0 - t * 2.0);
		float gone = step(0.42, fract(sin(floor(t * 1.4) * 7.1 + float(i) * 3.3) * 43.7));      // a part of somebody is always missing
		keep = max(keep, gone * smoothstep(1.0, 0.86, length((q - body[i].xy) * vec2(1.78, 1.0)) / body[i].z + wob));
	}
	vec3 b;
	if (back < 1.5) {
		float sea = 0.46 + 0.006 * sin(q.x * 30.0 + t * 2.0), sand = 0.66 + 0.03 * sin(q.x * 5.0 + t * 0.7);
		b = mix(vec3(0.36, 0.68, 0.93), vec3(0.80, 0.92, 0.97), q.y / 0.46);
		b = mix(b, vec3(1.0, 0.93, 0.62), disc(q * vec2(1.78, 1.0), vec2(1.40, 0.16), vec2(0.075)));
		if (q.y > sea) b = mix(vec3(0.08, 0.50, 0.66), vec3(0.42, 0.83, 0.82), (q.y - sea) / 0.2);
		if (q.y > sand) b = vec3(0.95, 0.86, 0.66);
		if (abs(q.y - sand) < 0.012) b = vec3(1.0);
		vec2 p = vec2(q.x * 1.78, -q.y);
		b = mix(b, vec3(0.50, 0.34, 0.20), max(bar(p, vec2(0.20, -0.86), vec2(0.27, -0.50), 0.022), bar(p, vec2(0.27, -0.50), vec2(0.40, -0.24), 0.018)));
		for (int i = 0; i < 6; i++) { float a = float(i) * 1.05 + 0.3; b = mix(b, vec3(0.16, 0.50, 0.24), bar(p, vec2(0.40, -0.24), vec2(0.40, -0.24) + 0.19 * vec2(cos(a), 0.62 * sin(a) + 0.02 * sin(t)), 0.017)); }
	} else {
		b = vec3(0.02, 0.02, 0.07) + vec3(0.12, 0.03, 0.18) * smoothstep(0.7, 0.0, length(q - vec2(0.7, 0.3)));
		vec2 s = floor(q * vec2(88.0, 50.0));
		b += step(0.985, fract(sin(dot(s, vec2(12.9, 78.2))) * 43758.5));
		vec2 p = (q - vec2(0.24, 0.30)) * vec2(1.78, 1.0);
		b = mix(b, vec3(0.90, 0.68, 0.42) * (0.75 + 0.25 * sin(p.y * 70.0)), disc(p, vec2(0.0), vec2(0.13)));
		vec2 r = vec2(p.x + p.y * 0.3, (p.y - p.x * 0.3) * 3.6);
		b = mix(b, vec3(0.95, 0.85, 0.65), smoothstep(0.03, 0.01, abs(length(r) - 0.21)) * (p.y - p.x * 0.3 > 0.0 ? 1.0 : step(0.13, length(p))));
	}
	return mix(b, c, keep);
}

vec3 basket(vec2 q) {                                             // the shop of the cat, and what lies in the basket: 39 of them
	vec3 c = vec3(0.965, 0.955, 0.93), red = vec3(0.86, 0.33, 0.16);
	int what = int(goods.x + 0.5) > 0 ? int(goods.x + 0.5) : 1;
	vec2 p = (q - vec2(0.27, 0.56)) * vec2(1.78, -1.0);
	c = picture(what, p / 0.92, c);                               // a big one, so that nobody can say it was something else
	vec2 g = vec2((q.x - 0.52) / 0.46 * 7.0, (q.y - 0.18) / 0.46 * 6.0);
	int n = int(floor(g.y)) * 7 + int(floor(g.x));
	if (g.x > 0.0 && g.x < 7.0 && g.y > 0.0 && n < 39) c = picture(what, (vec2(fract(g.x), 1.0 - fract(g.y)) - 0.5) * vec2(1.15, 1.25), c);
	if (q.y < 0.13) {
		c = red;
		vec2 b = (q - vec2(0.88, 0.07)) * vec2(1.78, 1.0);
		c = mix(c, vec3(1.0), max(step(abs(b.y - 0.010), 0.024) * step(abs(b.x), 0.050 - 0.4 * max(b.y, 0.0)), bar(b, vec2(-0.050, -0.014), vec2(-0.080, -0.036), 0.006)));
	}
	vec2 d = (q - vec2(0.465, 0.79)) * vec2(1.78, 1.0);           // so many
	c = mix(c, vec3(0.85, 0.13, 0.11), disc(d, vec2(0.0), vec2(0.150)));
	vec2 l = (d + vec2(0.105, 0.085)) / vec2(0.110, 0.180);
	if (l.x > 0.0 && l.x < 2.0 && l.y > 0.0 && l.y < 1.0) c = mix(c, vec3(1.0), dots(l.x < 1.0 ? 39 : 45, fract(l)));
	return c;
}

vec3 paw_sign(vec2 p, vec3 c, vec3 ink) {
	float m = disc(p, vec2(0.0, -0.10), vec2(0.23, 0.18));
	for (int i = 0; i < 4; i++) { float s = float(i) - 1.5; m = max(m, disc(p, vec2(s * 0.17, 0.20 - 0.035 * s * s), vec2(0.075, 0.105))); }
	return mix(c, ink, m);
}

vec3 mic(vec2 p, vec3 c, vec3 ink, float crossed) {
	c = mix(c, ink, max(bar(p, vec2(0.0, 0.02), vec2(0.0, 0.24), 0.10), max(arc(p, vec2(0.0, 0.03), 0.20, 0.025, 1.0), bar(p, vec2(0.0, -0.17), vec2(0.0, -0.30), 0.025))));
	return mix(c, vec3(0.92, 0.16, 0.14), crossed * bar(p, vec2(-0.27, -0.27), vec2(0.27, 0.32), 0.045));
}

vec3 self_view(vec2 q, float t) {
	vec3 c = behind(q, texture(lens, vec2(1.0 - q.x, q.y)).rgb, t);       // people see themselves as in a mirror
	if (share > 0.5) {
		vec2 s = (q - vec2(0.60, 0.58)) / vec2(0.38, 0.40);
		c = basket(q);
		if (s.x > 0.0 && s.x < 1.0 && s.y > 0.0 && s.y < 1.0) c = behind(s, texture(lens, vec2(1.0 - s.x, s.y)).rgb, t);
	}
	vec2 g = (q - vec2(0.02, 0.885)) / vec2(0.040, 0.090);
	if (g.x > -0.5 && g.x < 8.0 && g.y > -0.2) { c *= 0.45; c = mix(c, vec3(1.0), name_of(6, g)); }
	if (muted > 0.5) { vec2 p = vec2((q.x - 0.90) * 1.78, 0.17 - q.y) / 0.22; if (length(p) < 0.62) c = mic(p, vec3(0.16, 0.05, 0.05), vec3(1.0), 1.0); }
	if (hand > 0.5) { vec2 p = vec2((q.x - 0.12) * 1.78, 0.20 + 0.02 * sin(t * 6.0) - q.y) / 0.26; if (length(p) < 0.56) c = paw_sign(p, vec3(0.98, 0.80, 0.20), vec3(0.20, 0.13, 0.05)); }
	return c;
}

vec3 call_page(vec2 uv, float t) {
	vec3 c = vec3(0.075, 0.085, 0.10);
	float k = smoothstep(0.0, 1.0, pin);
	const float A = 1.81;
	if (uv.y > 0.87) {                                             // four buttons, as wide as the keys below
		int b = int(clamp(uv.x * 4.0, 0.0, 3.0));
		vec2 p = vec2((fract(uv.x * 4.0) - 0.5) * 0.25 * A, 0.935 - uv.y) / 0.115;
		bool mine = abs(key - float(b)) < 0.5;
		vec3 plate = b == 0 && muted > 0.5 ? vec3(0.45, 0.10, 0.10) : b == 1 && back > 0.5 || b == 2 && share > 0.5 || b == 3 && hand > 0.5 ? vec3(0.16, 0.42, 0.30) : vec3(0.21, 0.23, 0.27);
		c = mix(c, mine ? plate * 1.9 : plate, rect(p, vec2(0.0), vec2(1.55, 0.47), 0.14));
		vec3 w = vec3(0.95);
		if (b == 0) c = mic(p, c, w, muted);
		else if (b == 1) { c = mix(c, w, rect(p, vec2(0.0), vec2(0.42, 0.30), 0.05)); c = mix(c, vec3(0.30, 0.62, 0.85), rect(p, vec2(0.0), vec2(0.37, 0.25), 0.02)); c = mix(c, vec3(0.98, 0.80, 0.25), disc(p, vec2(0.18, 0.11), vec2(0.08))); c = mix(c, vec3(0.30, 0.60, 0.34), step(abs(p.x + 0.08), 0.22 - (p.y + 0.24)) * step(-0.25, p.y) * step(p.y, 0.1)); }
		else if (b == 2) { c = mix(c, w, rect(p, vec2(0.0, 0.04), vec2(0.42, 0.29), 0.05)); c = mix(c, plate * 0.8, rect(p, vec2(0.0, 0.04), vec2(0.36, 0.23), 0.02)); c = mix(c, w, max(bar(p, vec2(0.0, -0.10), vec2(0.0, 0.16), 0.035), max(bar(p, vec2(0.0, 0.18), vec2(-0.11, 0.06), 0.03), bar(p, vec2(0.0, 0.18), vec2(0.11, 0.06), 0.03)))); }
		else c = paw_sign(p * 1.1, c, w);
		return c;
	}
	for (int i = 0; i < 6; i++) {
		vec4 big = vec4(float(i % 3) / 3.0, float(i / 3) * 0.435, 1.0 / 3.0, 0.435);
		vec4 small = vec4(float(i) / 6.0, 0.0, 1.0 / 6.0, 0.300);
		vec4 r = mix(big, small, k);
		vec2 q = (uv - r.xy - 0.004) / (r.zw - 0.008);
		if (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) continue;
		c = tile(i, q, r.z / r.w * A, t, k);
		vec2 e = min(q, 1.0 - q) * vec2(r.z / r.w * A, 1.0);
		if (talk[i] > 0.06 && min(e.x, e.y) < 0.028) c = vec3(0.35, 0.86, 0.45);
	}
	vec4 r = mix(vec4(0.755, 0.625, 0.235, 0.235), vec4(0.225, 0.306, 0.550, 0.556), k);
	vec2 q = (uv - r.xy) / r.zw;
	if (q.x > -0.012 && q.x < 1.012 && q.y > -0.02 && q.y < 1.02) c = vec3(0.98, 0.80, 0.25);
	if (q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0) c = self_view(q, t);
	return c;
}

vec3 ring_card(vec2 uv, vec3 c, float t) {                        // six people wait, and one green button
	vec2 p = (uv - vec2(0.5, 0.34 - 0.75 * (1.0 - ring))) * vec2(1.81, -1.0);
	if (rect(p, vec2(0.0), vec2(0.56, 0.24), 0.05) < 0.5) return c * mix(1.0, 0.55, ring);
	c = vec3(0.11, 0.13, 0.16);
	for (int i = 0; i < 6; i++) {
		vec2 q = p - vec2(-0.415 + 0.112 * float(i), 0.07);
		const vec3 SK[6] = vec3[6](vec3(0.96, 0.79, 0.68), vec3(0.90, 0.70, 0.55), vec3(0.93, 0.72, 0.60), vec3(0.66, 0.44, 0.30), vec3(0.95, 0.76, 0.66), vec3(0.55, 0.36, 0.25));
		c = mix(c, vec3(0.30, 0.36, 0.42), disc(q, vec2(0.0), vec2(0.048)));
		c = mix(c, SK[i], max(disc(q, vec2(0.0, 0.006), vec2(0.020, 0.025)), disc(q, vec2(0.0, -0.045), vec2(0.034, 0.022)) * step(length(q), 0.048)));
	}
	float beat = 0.5 + 0.5 * sin(t * 9.0);
	vec2 b = p - vec2(0.38, 0.03 + 0.008 * beat);
	c = mix(c, vec3(0.20, 0.62, 0.32), 0.35 * disc(b, vec2(0.0), vec2(0.115 + 0.025 * beat)));
	c = mix(c, vec3(0.16, 0.74, 0.34), disc(b, vec2(0.0), vec2(0.105)));
	c = mix(c, vec3(1.0), max(rect(b, vec2(-0.015, 0.0), vec2(0.045, 0.034), 0.010), step(abs(b.y), 0.012 + 0.7 * (b.x - 0.035)) * step(0.035, b.x) * step(b.x, 0.062)));
	for (int i = 0; i < 3; i++) c = mix(c, vec3(0.42, 0.47, 0.52), bar(p, vec2(-0.46, -0.07 - 0.045 * float(i)), vec2(0.10 - 0.12 * float(i), -0.07 - 0.045 * float(i)), 0.010));
	return c;
}
