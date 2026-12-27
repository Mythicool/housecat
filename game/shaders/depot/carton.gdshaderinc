// Cardboard: a carton that has travelled. One material for all cartons of the hall, so hundreds are one draw. What makes each one different comes with its corners (src/depot/carton.gd, _face):
// UV.x = width in 2 cm + 256 * face + 2048 * tape + 4096 * hand hole, UV.y = height in 2 cm + 256 * label + 1024 * wet + 4096 * worn, both plus the place on the face in the fraction. COLOR.a = seed.
// Faces: 0 long side, 1 short side, 2 top, 3 bottom, 4 cut edge of the board, 5 inside, 6 flap from outside, 7 flap from inside. Millimetres from the middle of the face, y goes up.
#include "res://shaders/depot/steel_light.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

uniform sampler2D board_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D board_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_relief : filter_linear_mipmap_anisotropic, repeat_enable;

varying flat int v_face;
varying flat ivec3 v_flags;          // tape, hole, label
varying flat vec3 v_life;            // seed, worn, wet
varying flat vec2 v_size;
varying vec2 v_uv;
#ifdef OPEN
instance uniform float flaps : hint_range(0.0, 1.0) = 0.0;
#endif
#ifdef MANY
uniform vec3 whole;                  // metres
#endif

float roll(float seed, float n) { return fract(sin(seed * 12.9898 + n * 78.233) * 43758.5453); }

void vertex() {
	int a = int(floor(UV.x)), b = int(floor(UV.y));
	v_uv = (fract(UV) - 0.02) / 0.96;
	v_size = vec2(float(a & 255), float(b & 255)) * 20.0;
	v_face = (a >> 8) & 7;
	v_flags = ivec3((a >> 11) & 1, (a >> 12) & 1, (b >> 8) & 3);
	v_life = vec3(floor(COLOR.a * 255.0 + 0.5), float((b >> 12) & 3) / 3.0, float((b >> 10) & 3) / 3.0);
#ifdef MANY
	int f = int(INSTANCE_CUSTOM.w + 0.5);
	v_life = INSTANCE_CUSTOM.xyz;
	v_flags = ivec3(f & 1, (f >> 1) & 1, (f >> 2) & 3);
	// its own crushed corners
	vec3 way = sign(VERTEX - vec3(0.0, whole.y * 0.5, 0.0));
	float hit = roll(v_life.x, dot(way, vec3(1.0, 2.0, 4.0)) + 9.0), reach = 0.35 * min(whole.x, min(whole.y, whole.z));
	float near = smoothstep(reach, 0.0, length(VERTEX - vec3(way.x * whole.x * 0.5, way.y > 0.0 ? whole.y : 0.0, way.z * whole.z * 0.5)));
	VERTEX -= way * near * hit * hit * v_life.y * 0.10 * reach;
#endif
#ifdef OPEN
	// a flap turns about its edge: CUSTOM0 = place of the hinge, number of the flap (0 none, 1 2 long ones, 3 4 short ones)
	int flap = int(CUSTOM0.w + 0.5);
	if (flap > 0) {
		float own = roll(COLOR.a * 255.0, float(flap));
		float share = flap < 3 ? smoothstep(0.0, 0.72, flaps) : smoothstep(0.28, 1.0, flaps);
		float turn = share * mix(3.45, 4.15, own) + 0.03 * own;
		vec3 axis = flap == 1 ? vec3(1.0, 0.0, 0.0) : flap == 2 ? vec3(-1.0, 0.0, 0.0) : flap == 3 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 0.0, 1.0);
		float c = cos(turn), s = sin(turn);
		vec3 q = VERTEX - CUSTOM0.xyz;
		VERTEX = CUSTOM0.xyz + q * c + cross(axis, q) * s + axis * dot(axis, q) * (1.0 - c);
		NORMAL = NORMAL * c + cross(axis, NORMAL) * s + axis * dot(axis, NORMAL) * (1.0 - c);
		TANGENT = TANGENT * c + cross(axis, TANGENT) * s + axis * dot(axis, TANGENT) * (1.0 - c);
	}
#endif
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

float arrow_up(vec2 p, float aa) {
	float d = pk_rect(p - vec2(0.0, -4.0), vec2(3.0, 11.0), 0.4);
	d = min(d, max(abs(p.x) * 0.78 + p.y * 0.62 - 12.6, 5.0 - p.y));
	return pk_ink(d, aa);
}

// Three signs in a row, each 40 high: this way up, a glass, an umbrella.
float signs(vec2 p, float aa) {
	float ink = arrow_up(p - vec2(-49.0, 3.0), aa) + arrow_up(p - vec2(-31.0, 3.0), aa) + pk_ink(pk_rect(p - vec2(-40.0, -17.0), vec2(17.0, 1.6), 0.0), aa);
	vec2 g = p;
	float bowl = max(length(g * vec2(1.0, 0.78) - vec2(0.0, 6.0)) - 10.0, g.y - 17.0);
	bowl = min(bowl, pk_rect(g - vec2(0.0, -9.0), vec2(1.4, 7.0), 0.0));
	bowl = min(bowl, pk_rect(g - vec2(0.0, -17.0), vec2(8.0, 1.5), 0.6));
	bowl = max(bowl, -pk_line(g, vec2(3.0, 18.0), vec2(-1.0, 7.0)) + 0.9);          // the crack in it
	ink += pk_ink(bowl, aa);
	g = p - vec2(40.0, 0.0);
	float cover = max(length(g - vec2(0.0, 1.0)) - 16.0, 1.0 - g.y);
	cover = max(cover, -(length(g - vec2(-10.6, -1.0)) - 5.3));
	cover = max(cover, -(length(g - vec2(0.0, -1.0)) - 5.3));
	cover = max(cover, -(length(g - vec2(10.6, -1.0)) - 5.3));
	cover = min(cover, pk_rect(g - vec2(0.0, -6.0), vec2(1.1, 10.0), 0.0));
	cover = min(cover, max(abs(length(g - vec2(4.0, -15.0)) - 4.0) - 1.1, g.y + 15.0));
	return min(ink + pk_ink(cover, aa), 1.0);
}

float printed(vec2 p, vec2 half_, float seed, float aa) {
	float s = clamp(min(half_.x, half_.y) * 2.0 / 330.0, 0.5, 1.5), kind = roll(seed, 3.0), ink = 0.0;
	if (kind < 0.62) {
		vec2 at = vec2(half_.x - 78.0 * s, half_.y - 40.0 * s);
		if (roll(seed, 4.0) < 0.3) at.x = -at.x;
		if (max(abs(p.x - at.x) - 62.0 * s, abs(p.y - at.y) - 24.0 * s) < 0.0) ink = signs((p - at) / s, aa / s);
	}
	if (kind > 0.25 && kind < 0.9) {
		float n = floor(roll(seed, 5.0) * 9999.0);
		ivec4 no = ivec4(27 + int(mod(n / 1000.0, 10.0)), 27 + int(mod(n / 100.0, 10.0)), 27 + int(mod(n / 10.0, 10.0)), 27 + int(mod(n, 10.0)));
		vec2 q = vec2(p.x + half_.x - 70.0 * s, -(p.y + half_.y - 26.0 * s));
		ink = max(ink, pk_type(q, 2.5 * s, aa, 7, ivec4(4, 16, 0, no.x), no.yzww, ivec4(0)));
		q = vec2(p.x - half_.x + 52.0 * s, p.y + half_.y - 28.0 * s);
		ink = max(ink, pk_barcode(q / s, vec2(34.0, 12.0), aa / s));
	}
	if (kind > 0.72) {
		// what it says. The machines mean it
		int w = int(floor(roll(seed, 6.0) * 5.0));
		ivec4 a = w == 0 ? ivec4(14, 15, 20, 0) : w == 1 ? ivec4(20, 8, 9, 19) : w == 2 ? ivec4(11, 5, 5, 16) : w == 3 ? ivec4(28, 0, 15, 6) : ivec4(19, 15, 6, 20);
		ivec4 b = w == 0 ? ivec4(1, 0, 2, 5) : w == 1 ? ivec4(0, 19, 9, 4) : w == 2 ? ivec4(0, 4, 18, 25) : ivec4(0, 28, 0, 0);
		ivec4 c = w == 0 ? ivec4(4, 0, 0, 0) : w == 1 ? ivec4(5, 0, 21, 16) : ivec4(0);
		int count = w == 0 ? 9 : w == 1 ? 12 : w == 2 ? 8 : w == 3 ? 6 : 4;
		float size = min(half_.x * 1.5 / (5.0 * float(count)), half_.y * 0.075);
		ink = max(ink, pk_type(vec2(p.x, -p.y + half_.y * 0.05), size, aa, count, a, b, c));
	}
	return ink;
}

void fragment() {
	float seed = v_life.x, worn = v_life.y, wet = v_life.z;
	vec2 half_ = v_size * 0.5, p = (v_uv - 0.5) * v_size;
	float aa = max(length(fwidth(p)) * 0.6, 0.05), close = smoothstep(2.6, 0.7, aa);
	bool outside = v_face < 4 || v_face == 6;
	vec2 shift = vec2(roll(seed, 1.0), roll(seed, 2.0) + float(v_face) * 0.37);
	vec2 tuv = vec2(p.x, -p.y) / 560.0 + shift;
	vec4 c = texture(board_col, tuv), r = texture(board_relief, tuv);
	vec4 m = texture(wear_map, vec2(p.x, -p.y) / 1400.0 + shift.yx), fine = texture(wear_map, vec2(p.y, p.x) / 420.0 + shift);
	vec2 dent = texture(wear_relief, vec2(p.x, -p.y) / 1400.0 + shift.yx).xy * 2.0 - 1.0;
	vec2 tilt = (r.xy * 2.0 - 1.0) / 3.0 * 1.25 + dent * (0.08 + 0.34 * worn);
	vec3 a = mix(vec3(dot(c.rgb, vec3(0.2126, 0.7152, 0.0722))), c.rgb, 0.80) * COLOR.rgb;
	float ro = 0.88, ao = 1.0, shine = 0.28;
	// every sheet of board has its own brown
	a *= mix(vec3(0.86, 0.85, 0.83), vec3(1.10, 1.08, 1.05), roll(seed, 7.0)) * mix(0.93, 1.05, m.g);

	// --- one or two real dents: a soft bowl with a fold on one side
	if (outside && v_face != 3) for (int i = 0; i < 2; i++) {
		float n = float(i) * 5.0 + float(v_face) * 11.0;
		if (roll(seed, n + 20.0) > 0.25 + 0.6 * worn) continue;
		vec2 at = (vec2(roll(seed, n + 21.0), roll(seed, n + 22.0)) - 0.5) * v_size * 0.8;
		float wide = mix(25.0, 85.0, roll(seed, n + 23.0));
		vec2 q = (p - at) / wide;
		float an = roll(seed, n + 24.0) * 3.14;
		q = vec2(q.x * cos(an) + q.y * sin(an), q.y * cos(an) - q.x * sin(an)) * vec2(1.0, 1.7);
		float d2 = dot(q, q), deep = exp(-d2 * 2.2);
		tilt += q * deep * 0.55 * (0.4 + worn);
		float fold = exp(-abs(q.y - 0.12 * sin(q.x * 5.0)) * wide * 0.55) * smoothstep(1.2, 0.2, abs(q.x));
		a *= 1.0 + 0.16 * fold * close;
		ao -= 0.10 * deep;
	}

	vec2 rim = half_ - abs(p);
	float edge = min(rim.x, rim.y), corner = length(max(vec2(60.0) - rim, 0.0));
	float ragged = (m.r - 0.5) * 16.0 + (fine.r - 0.5) * 9.0;
	if (outside) {
		// rubbed edges: the paper is fuzzy and paler there, and the outermost line is dark from hands and belts
		float rub = smoothstep(4.0 + 14.0 * worn, 0.5, edge + ragged * (0.35 + 0.5 * worn));
		a = mix(a, a * vec3(1.20, 1.17, 1.12) + 0.012, rub * 0.55);
		a *= 1.0 - 0.30 * smoothstep(2.2, 0.0, edge) * (0.4 + 0.6 * fine.g);
		// soft corners with folds that run out of them
		float limp = smoothstep(62.0 - 46.0 * worn, 86.0, corner + ragged * 0.6) * (0.35 + worn);
		if (limp > 0.01) {
			vec2 o = normalize(rim + 0.01);
			float fan = sin(atan(o.y, o.x) * (9.0 + 5.0 * roll(seed, 8.0)) + ragged * 0.25);
			tilt += vec2(-o.y, o.x) * fan * limp * 0.12;
			a *= 1.0 + 0.10 * fan * limp - 0.10 * limp;
		}
		// the outer paper is torn off: the waves of the board lie open
		float torn_at = roll(seed, float(v_face) + 30.0);
		if (torn_at < 0.05 + 0.32 * worn) {
			vec2 at = (vec2(roll(seed, 41.0 + float(v_face)), roll(seed, 42.0 + float(v_face))) - 0.5) * v_size * 0.85;
			vec2 q = (p - at) * vec2(1.0, 2.1) / mix(16.0, 46.0, roll(seed, 43.0));
			float d = length(q) - 1.0 + (fine.r - 0.5) * 1.5 + (m.r - 0.5);
			float open_ = smoothstep(0.03 + aa * 0.03, -0.03, d), lip = smoothstep(0.22, 0.0, abs(d)) * (1.0 - open_);
			float wave = sin(p.x * 0.8976);
			a = mix(a, vec3(0.42, 0.265, 0.145) * COLOR.rgb * mix(0.72, 1.12, 0.5 + 0.5 * wave * close), open_);
			a = mix(a, vec3(0.60, 0.47, 0.34) * COLOR.rgb, lip * 0.8);
			tilt.x += open_ * cos(p.x * 0.8976) * 0.75 * close;
		}
	}
	if (v_face == 4) {
		// the cut edge: two papers and the wave between them
		float high = v_uv.y * 2.0 - 1.0, wave = high - 0.62 * sin(p.x * 0.8976), line = 1.0 - smoothstep(0.16, 0.34, abs(wave));
		float liner = smoothstep(0.60, 0.80, abs(high));
		a *= mix(0.80, mix(0.16, 1.12, max(line, liner)), close);
	} else if (v_face == 5) {
		a *= vec3(0.94, 0.92, 0.88);
		ao = mix(0.34, 1.0, smoothstep(0.0, 0.85, v_uv.y)) * mix(0.72, 1.0, smoothstep(0.0, 70.0, rim.x));
	}

	// --- top and bottom: two flaps meet, and lie never quite level
	if (v_face == 2 || v_face == 3) {
		float side = sign(p.y), gap = abs(p.y + 0.6 * sin(p.x * 0.011 + seed));
		tilt.y += side * (roll(seed, 50.0 + side) - 0.35) * 0.055;
		a *= 1.0 - 0.80 * smoothstep(1.4 + aa, 0.4, gap) * min(1.0, 1.4 / aa);
		a *= 0.975 + 0.05 * step(0.0, p.y) * roll(seed, 52.0);
		if (v_face == 2) a = mix(a, vec3(0.30, 0.28, 0.25), 0.10 + 0.16 * m.g * worn);          // dust
	}
	if (v_flags.y == 1 && (v_face == 1 || v_face == 5)) {
		vec2 q = p - vec2(0.0, half_.y - max(62.0, v_size.y * 0.24));
		float d = pk_rect(q, vec2(43.0, 15.0), 14.9);
#ifdef OPEN
		if (d < 0.0) discard;
#else
		float under_ = smoothstep(-1.0, -6.0, pk_rect(q + vec2(0.0, 3.5), vec2(43.0, 15.0), 14.9));
		a = mix(a, mix(a * 0.6, vec3(0.012, 0.008, 0.005), under_), pk_ink(d, aa));
#endif
		a *= 1.0 + 0.18 * smoothstep(4.0, 0.0, abs(d - 1.5)) * worn;
	}

	// --- print: ink that the waves of the board let through in stripes
	if (v_face == 0 && aa < 6.0) {
		float ink = printed(p, half_, seed, aa);
		float even = clamp(0.80 + 0.34 * (fine.a - 0.5) + 0.12 * sin(p.x * 0.8976) * close - 0.9 * smoothstep(0.62, 0.85, fine.r) * worn - 0.35 * m.b, 0.0, 0.95);
		vec3 colour = roll(seed, 9.0) < 0.8 ? vec3(0.030, 0.026, 0.024) : (roll(seed, 10.0) < 0.5 ? vec3(0.26, 0.030, 0.018) : vec3(0.018, 0.055, 0.16));
		a = mix(a, colour, ink * even);
		ro = mix(ro, 0.72, ink);
	}
	// scratches and grime
	if (outside) {
		a = mix(a, a * 1.28 + 0.01, m.b * 0.45 * (0.3 + worn));
		a *= mix(vec3(1.0), vec3(0.70, 0.66, 0.61), smoothstep(0.50, 0.95, m.g * 0.7 + fine.g * 0.35) * (0.25 + 0.6 * worn));
	}

	// --- brown tape over the seam, and down the short sides
	float tape = 0.0;
	if (v_flags.x == 1 && (v_face == 2 || v_face == 3 || v_face == 1)) {
		float across = v_face == 1 ? p.x : p.y, along = v_face == 1 ? half_.y - p.y : p.x;
		float skew = (roll(seed, 60.0) - 0.5) * 7.0 + (roll(seed, 61.0) - 0.5) * 0.014 * along;
		float x = across - skew;
		float end = 62.0 + 26.0 * roll(seed, 62.0) + 1.6 * abs(fract(across * 0.33) - 0.5) + across * 0.10 * (roll(seed, 63.0) - 0.5);
		float d = v_face == 1 ? max(abs(x) - 24.0, along - end) : abs(x) - 24.0;
		tape = pk_ink(d, aa);
		if (tape > 0.0) {
			// wrinkles run askew over it, air is caught below them, and dust sticks to its rims
			float pull = texture(wear_map, vec2(along * 0.0016, x * 0.012) + shift).r;
			float crease = exp(-abs(x * 0.5 + (along - 260.0 * roll(seed, 64.0) + 60.0) * 0.8) * 0.9) + exp(-abs(x * 0.9 - (along + 240.0 * roll(seed, 65.0) - 130.0)) * 0.8);
			float blister = smoothstep(0.56, 0.72, pull + 0.25 * (fine.r - 0.5));
			vec3 film = mix(a * vec3(0.62, 0.47, 0.30), vec3(0.36, 0.20, 0.085), 0.60);
			film = mix(film, film * 1.30 + 0.018, blister * 0.75);
			film = mix(film, vec3(0.30, 0.27, 0.23), smoothstep(5.0, 0.0, 24.0 - abs(x)) * (0.18 + 0.4 * worn) * fine.g);
			film *= 1.0 + 0.25 * min(crease, 1.0) * close;
			a = mix(a, film, tape);
			ro = mix(ro, 0.22 + 0.16 * blister + 0.24 * fine.g * worn, tape);
			shine = mix(shine, 0.5, tape);
			tilt = mix(tilt, tilt * 0.55 + vec2(0.0, crease * 0.22) + (vec2(pull, fine.r) - 0.5) * 0.16, tape);
		}
		a *= 1.0 - 0.22 * smoothstep(1.8, 0.0, abs(d)) * close;
	}

	// --- a white label, a red band, or what is left of a label
	if (v_flags.z > 0 && (v_face == 0 || v_face == 2)) {
		float s = clamp(min(v_size.x, v_size.y) / 300.0, 0.42, 1.25);
		bool here = (roll(seed, 70.0) < 0.55) == (v_face == 0) || min(v_size.x, v_size.y) < 90.0;
		if (here) {
			vec2 at = (vec2(roll(seed, 71.0), roll(seed, 72.0)) - 0.5) * (v_size - vec2(175.0, 125.0) * s) * 0.75;
			float an = (roll(seed, 73.0) - 0.5) * 0.16;
			vec2 q = p - at;
			q = vec2(q.x * cos(an) + q.y * sin(an), q.y * cos(an) - q.x * sin(an)) / s;
			float la = aa / s, d = pk_rect(q, vec2(74.0, 52.0), 3.0);
			if (v_flags.z == 3) d = max(d, 18.0 * (fine.r + m.r - 1.0) + q.x * 0.25 - 4.0);          // somebody has torn it off
			float on = pk_ink(d, la);
			vec3 paper = vec3(0.80, 0.79, 0.75) * mix(0.9, 1.0, fine.a);
			float ink = 0.0;
			if (v_flags.z == 2) {
				paper = vec3(0.56, 0.030, 0.022);
				float white = pk_type(vec2(q.x, -q.y + 14.0), 3.4, la, 7, ivec4(6, 18, 1, 7), ivec4(9, 12, 5, 0), ivec4(0));
				white = max(white, pk_rect(q - vec2(0.0, -26.0), vec2(60.0, 1.2), 0.0) < 0.0 ? 1.0 : 0.0);
				paper = mix(paper, vec3(0.80), white * 0.95);
			} else {
				ink = pk_barcode(q - vec2(-14.0, -30.0), vec2(48.0, 14.0), la);
				ink = max(ink, pk_ink(pk_rect(q - vec2(0.0, -10.5), vec2(70.0, 0.5), 0.0), la));
				ink = max(ink, pk_ink(pk_rect(q - vec2(56.0, 36.0), vec2(11.0, 11.0), 0.0), la));
				float row = floor((q.y + 6.0) / 9.0);
				if (row >= 0.0 && row < 6.0 && q.x > -66.0 && q.x < -60.0 + 74.0 * roll(seed + row, 75.0) + 20.0) {
					float letter = step(0.30, roll(floor(q.x * 0.36) + row * 31.0, seed)) * step(0.28, fract(q.x * 0.36));
					ink = max(ink, letter * pk_ink(abs(fract((q.y + 6.0) / 9.0) * 9.0 - 4.5) - (row > 3.0 ? 2.6 : 1.7), la) * mix(1.0, 0.5, smoothstep(0.3, 1.5, la)));
				}
				ink = max(ink, pk_ink(abs(pk_rect(q, vec2(70.0, 48.0), 1.0)) - 0.35, la));
			}
			paper = mix(paper, vec3(0.035), ink * 0.92);
			a = mix(a, paper, on);
			ro = mix(ro, 0.52, on);
			tilt = mix(tilt, tilt * 0.6, on);
			a *= 1.0 - 0.28 * smoothstep(2.5, 0.0, abs(d - 0.8)) * close;
		}
	}

	// --- it has stood in the wet: a dark tide with a rim, soft waves in the board
	if (wet > 0.0 && v_face != 2) {
		float line = v_face == 3 ? 1.0 : smoothstep(18.0, -18.0, p.y + half_.y - v_size.y * wet * 0.55 - (m.g - 0.5) * 130.0 - ragged * 1.5);
		float tide = line * (1.0 - line) * 4.0;
		a *= mix(vec3(1.0), vec3(0.50, 0.44, 0.38), line) * (1.0 - 0.22 * tide);
		ro = mix(ro, 0.56, line * (1.0 - tape));
		tilt += line * vec2(sin(p.x * 0.045 + seed), sin(p.y * 0.06 + p.x * 0.02)) * 0.045;
	}

	vec3 n = normalize(NORMAL + (TANGENT * tilt.x + BINORMAL * tilt.y) * (FRONT_FACING ? 1.0 : -1.0));
	ALBEDO = a;
	ROUGHNESS = ro;
	SPECULAR = shine;
	NORMAL = n;
	AO = ao;
	AO_LIGHT_AFFECT = 0.6;
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * n);
	IRRADIANCE = vec4(hall_light(wp, wn) * ao, 1.0);
	RADIANCE = vec4(hall_mirror(wp, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn), ro), 1.0);
}
