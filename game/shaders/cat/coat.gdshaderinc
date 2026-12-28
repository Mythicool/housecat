// The colours of the coat, worked out from the rest place of a hair. Another cat only needs other numbers.
group_uniforms coat;
uniform vec3 fur_color : source_color = vec3(0.488, 0.515, 0.565);
uniform vec3 fur_dark : source_color = vec3(0.300, 0.321, 0.364);
uniform vec3 fur_pale : source_color = vec3(0.675, 0.713, 0.778);
uniform vec3 fur_under : source_color = vec3(0.592, 0.632, 0.698);
uniform float stripes : hint_range(0.0, 1.0) = 0.50;
uniform float white : hint_range(0.0, 1.0) = 0.0;       // 1: white bib, belly, muzzle and paws
group_uniforms;

float band(float x, float a, float b) { return smoothstep(a, b, sin(x * 6.28318)); }

// How dark the tabby pattern is here. p: rest place in millimetres, part: share of head, leg, tail.
float tabby(vec3 p, vec4 part, float wob) {
	vec3 q = vec3(abs(p.x), p.yz);
	float d = 0.0;
	if (part.x < 1.0 && part.z < 1.0) {
		// Broken bars over the ribs sweep into the dark line along the spine.
		float broken = 0.68 + 0.47 * noise(p * vec3(0.03, 0.055, 0.03) + 31.0);
		float lean = 0.22 * (p.y - 200.0) + 0.38 * part.y * (p.y - 175.0) * sign(p.z);
		float phase = (p.z + lean) / 25.5 + wob * 0.24;
		d = band(phase, 0.18, 0.94) * smoothstep(118.0, 168.0, p.y) * broken * smoothstep(5.0, 19.0, q.x);
		d = max(d, smoothstep(14.0, 5.0, q.x + wob * 3.0) * smoothstep(205.0, 222.0, p.y) * 0.85);
		float leg = band(p.y / 18.0 + wob * 0.21 + 0.012 * p.z, 0.20, 0.90) * smoothstep(20.0, 45.0, p.y) * broken;
		d = mix(d, leg, part.y * smoothstep(150.0, 108.0, p.y));
	}
	if (part.z > 0.0) {
		float t = (p.z - 166.0) / 0.973;
		float rings = band(t / 34.0 + 0.000018 * t * t + wob * 0.095, -0.04, 0.76);
		d = mix(d, max(rings * 0.92, smoothstep(229.0, 249.0, t)), part.z);
	}
	if (part.x > 0.0) {
		// The inner two strokes of the M meet over the bridge. The outer strokes
		// fork above the eyes and splay towards the ears as the skull widens.
		vec3 h = q - vec3(0.0, 288.0, -234.0);
		float v = (h.x + 1.5 * wob) / (1.0 + 0.017 * max(h.z + 5.0, 0.0));
		float center = 4.0 * smoothstep(8.0, 18.0, h.y);
		float outside = 8.7 + 3.1 * smoothstep(11.0, 22.0, h.y);
		float m = min(abs(v - center), abs(v - outside));
		m = min(m, abs(v - (6.4 + 0.58 * (h.y - 13.0))) + 0.63 * abs(h.y - 13.0));
		float brow = smoothstep(3.1, 0.35, m) * smoothstep(5.5, 14.0, h.y + 2.4 * wob);
		float side = h.y + 1.6 * wob;
		float sweep = smoothstep(3.6, 0.55, abs(side - 1.4 + 0.11 * h.z));
		float cheek = smoothstep(4.4, 0.9, abs(side + 9.2 + 0.28 * h.z));
		float streaks = max(sweep, 0.83 * cheek) * smoothstep(21.0, 30.0, h.x) * smoothstep(36.0, 12.0, h.z);
		d = mix(d, max(brow, streaks) * (1.04 + 0.27 * wob), part.x);
	}
	return clamp(d, 0.0, 1.0);
}

// Same four staggered rows as CatBodyHair._pad_root. Work in arc length on the rounded whisker pad.
float whisker_spots(vec3 p) {
	vec3 h = vec3(abs(p.x), p.yz) - vec3(0.0, 288.0, -234.0);
	if (h.x < 7.0 || h.x > 19.0 || h.z > -16.0 || h.y > -9.0 || h.y < -19.0) return 0.0;
	float a = atan((h.x - 7.9) / 9.0, -(h.z + 17.4) / 10.1);
	float v = (0.38 * a - 11.15 - h.y) / 2.12;
	int row = int(clamp(round(v), 0.0, 3.0));
	vec4 starts = vec4(0.38, 0.13, 0.26, 0.45);
	float u = (a - starts[row]) / 0.36;
	vec2 d = vec2(u - clamp(round(u), 0.0, row == 0 || row == 3 ? 2.0 : 3.0), v - float(row));
	float r = length(d * vec2(3.1, 2.6));
	float core = smoothstep(0.88, 0.05, r);
	// A darker centre and a soft outer ring, with slight variation along a row.
	float shade = 0.90 + 0.10 * sin(2.7 * float(row) + 4.1 * round(u));
	return mix(core, smoothstep(1.26, 0.12, r), 0.32) * shade;
}

// Colours of the coat at a place: of the hair (result) and of the soft wool below it. Costly, so ask only once.
vec3 coat_color_at(vec3 p, vec3 surface, vec4 part, float pale, float bend, out vec3 below) {
	float dark = stripes > 0.0 ? tabby(p, part, (bend - 0.5) * 3.0) * stripes * (1.0 - 0.75 * pale) : 0.0;
	vec3 c = mix(fur_color, fur_dark, dark);
	below = fur_under;
	c = mix(c, fur_pale, pale * mix(0.80, 0.92, part.x));
	if (white > 0.0) {
		float fleck = noise(p * 0.11), wob = 0.14 * (fleck - 0.5), sock = p.z < 0.0 ? 46.0 : 70.0;
		float w = max(smoothstep(0.36, 0.48, pale + wob), smoothstep(sock + 3.0, sock - 3.0, p.y + 50.0 * wob));
		if (part.x > 0.0) {
			// A slanting white blaze runs between the eyes, widens over the pads
			// and drops again at the cheeks, where it meets the bib.
			vec3 h = p - vec3(0.0, 288.0, -234.0);
			float x = abs(h.x + 0.17 * h.y + 0.85 + 0.7 * fleck);
			float edge = -10.8 + 17.0 * smoothstep(10.0, 1.0, x) + 2.0 * smoothstep(5.0, 1.0, abs(x - 12.5));
			edge -= 0.44 * max(x - 15.0, 0.0);
			float bib = smoothstep(-1.2, 1.2, edge + 2.1 * fleck + 1.7 * (bend - 0.5) - h.y);
			w = mix(w, bib, part.x * smoothstep(12.0, -8.0, h.z));
		}
		w *= white;
		c = mix(c, vec3(0.84, 0.82, 0.79), w);
		below = mix(below, vec3(0.80, 0.78, 0.75), w);
	}
	if (part.x > 0.5) {
		vec3 h = vec3(abs(p.x), p.yz) - vec3(0.0, 288.0, -234.0);
		vec2 e = h.xy - vec2(18.0, 0.0);
		// A dark outline, pale lower crescent and a little furrow from the
		// tear duct down the side of the bridge. All three move with the lids.
		float dist = length(vec2(e.x, (e.y - 0.14 * e.x) * 1.38));
		float face = smoothstep(4.0, -6.0, h.z);
		float crescent = smoothstep(6.3, 1.6, abs(dist - 13.7)) * smoothstep(3.0, -7.5, e.y);
		float brow = smoothstep(4.0, 0.5, abs(e.y - 11.7 + 0.16 * e.x)) * smoothstep(12.0, 4.0, abs(e.x));
		float bib = smoothstep(-8.5, -14.0, h.y) * smoothstep(24.0, 13.0, h.x) * smoothstep(-4.0, -18.0, h.z);
		c = mix(c, fur_pale, (1.0 - white) * max(face * (0.53 * crescent + 0.22 * brow), 0.60 * bib));
		float rim = smoothstep(11.8, 8.4, dist) * smoothstep(-18.0, -10.0, h.z);
		float tear = smoothstep(2.8, 0.5, abs(h.x - 9.2 - 0.35 * h.y)) * smoothstep(0.0, -3.0, h.y) * smoothstep(-11.0, -5.0, h.y);
		float shade = max(0.63 * rim, 0.47 * tear) * face;
		if (h.z < -10.0) {
			float lips = smoothstep(1.9, 0.25, abs(h.y - mouth_line(h))) * smoothstep(15.0, 7.0, h.x);
			shade = max(shade, max(0.68 * lips, 0.74 * whisker_spots(surface)));
		}
		c *= 1.0 - shade;
		below *= 1.0 - shade;
	}
	return c;
}

// Skin and single hairs take their colour at the root.
vec3 coat_color(vec3 p, vec4 part, float pale, float bend, out vec3 below) {
	return coat_color_at(p, p, part, pale, bend, below);
}

// Dense fur falls apart into locks, narrow across the lie of the hair and long along it. They are what one sees of a coat from the distance of the
// camera, where single hairs melt together. p: rest place, lie: of the fur there, metres. wide: metres of one pixel.
// Returns the way to the middle of the lock (xyz, 1 = as far as the next one) and how pale it is (w, 0.5 = middle).
uniform float lock_tile = 0.044;          // 16 locks
uniform float lock_long = 0.0021;         // metres between two looks along the hair
vec4 lock_at(sampler3D tufts_, vec3 p, vec3 lie, float wide) {
	float level = max(log2(wide / lock_tile * 64.0 + 1e-6), 0.8);
	vec4 s = textureLod(tufts_, p / lock_tile, level) * 1.2 + textureLod(tufts_, (p + lie * lock_long) / lock_tile, level) + textureLod(tufts_, (p - lie * lock_long * 0.9) / lock_tile, level);
	s /= 3.2;
	s.xyz = (s.xyz * 2.0 - 1.0) * 1.6;
	return vec4(s.xyz - lie * dot(s.xyz, lie), 0.5 + (s.w - 0.5) * 1.36);
}
// How open the coat is here: 0 in the middle of a lock .. 1 in the parting between two.
float parting(vec4 lock_, vec4 part) { return smoothstep(0.22, 0.60, length(lock_.xyz)) * (1.0 - 0.75 * part.x) * (1.0 - 0.55 * part.y); }

// The tone of one hair. tip: 0 root .. 1 tip, id: random number of the hair.
vec3 hair_tone(vec3 c, vec3 below, vec4 part, float pale, float tip, float id) {
	c = mix(mix(below, c, 0.35), c, smoothstep(0.10, 0.55, tip));
	c *= mix(1.0, 0.74, smoothstep(0.55, 1.0, tip) * (1.0 - 0.8 * pale));
	return c * (0.84 + 0.29 * id + 0.27 * smoothstep(0.935, 0.995, id) * (1.0 - part.x));      // every hair its own tone, a few are silver
}

uniform float lock_tones = 0.61;
// What the locks do to the colour: each has its own tone, and where the coat opens the pale wool shows.
vec3 lock_tone(vec3 c, vec3 below, vec4 lock_, float open_, vec4 part) {
	c *= 1.0 + (lock_.w - 0.5) * lock_tones * (1.0 - 0.7 * part.x);
	return mix(c, below * 1.05, 0.27 * open_);
}
