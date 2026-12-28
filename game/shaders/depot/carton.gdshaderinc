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
varying flat int v_flap;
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
	v_flap = flap;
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

// Resolve the wide and narrow bars separately until the whole code is a few pixels.
float tracking_bars(vec2 p, vec2 half_, float aa) {
	float area = pk_ink(pk_rect(p, half_, 0.0), aa);
	float band = floor(p.x * 0.25);
	float width = 0.115 + 0.09 * mod(band + floor(0.37 * band), 4.0);
	float bars = pk_ink(abs(fract(p.x * 0.25) - 0.5) - width, aa * 0.22);
	return area * mix(bars, 0.50, smoothstep(0.85, 2.0, aa));
}

ivec4 serial_number(float seed) {
	float n = floor(roll(seed, 5.0) * 9999.0);
	return ivec4(27 + int(mod(n / 1000.0, 10.0)), 27 + int(mod(n / 100.0, 10.0)), 27 + int(mod(n / 10.0, 10.0)), 27 + int(mod(n, 10.0)));
}

// The paper slip repeats the number stencilled on the box. A large reversed
// routing code and the paired bars stay legible on the moving belts.
float manifest(vec2 q, float seed, float aa) {
	ivec4 no = serial_number(seed);
	float frame = abs(pk_rect(q, vec2(70.0, 48.0), 1.0)) - 0.7;
	float ink = pk_ink(min(frame, min(abs(q.y - 17.0), abs(q.y + 14.0)) - 0.7), aa);
	if (q.y > 17.0) {
		vec2 h = vec2(q.x, 32.5 - q.y);
		if (q.x < 15.0) {
			// PARCEL POST
			ink = max(ink, pk_type((h + vec2(27.0, 0.0)) * vec2(1.25, 1.0), 1.8, aa, 11, ivec4(16, 1, 18, 3), ivec4(5, 12, 0, 16), ivec4(15, 19, 20, 0)));
		} else {
			float plate = pk_ink(pk_rect(h - vec2(42.5, 0.0), vec2(27.5, 15.5), 0.0), aa);
			float code = pk_type(h - vec2(42.5, 0.0), 3.3, aa, 3, ivec4(4, no.z, no.w, 0), ivec4(0), ivec4(0));
			ink = max(ink, plate * (1.0 - code));
		}
	} else if (q.y > -14.0) {
		ink = max(ink, pk_type(vec2((q.x + 33.0) * 1.16, 1.5 - q.y), 2.1, aa, 7, ivec4(4, 16, 0, no.x), no.yzww, ivec4(0)));
		ink = max(ink, tracking_bars(q - vec2(35.0, 1.5), vec2(28.0, 10.5), aa));
	} else {
		ink = max(ink, tracking_bars(q - vec2(-15.0, -31.0), vec2(48.0, 12.0), aa));
		vec2 cell = (q - vec2(52.0, -31.0)) / 3.0;
		float code = step(0.48, fract(dot(floor(cell), vec2(0.73, 0.37)) + floor(cell.x * 0.5) * floor(cell.y * 0.5) * 0.17));
		code = max(code, step(3.0, max(cell.x, -cell.y)));
		ink = max(ink, pk_ink(pk_rect(cell, vec2(4.0), 0.0), aa / 3.0) * mix(code, 0.52, smoothstep(0.8, 1.8, aa)));
	}
	return ink;
}

#ifdef OPEN
// Board mill stamp with a cross section of the fluting and the edge crush rating.
float mill_stamp(vec2 q, float aa) {
	float radius = length(q);
	float ring = min(abs(radius - 43.0) - 1.6, abs(radius - 38.0) - 0.85);
	float liner = abs(abs(q.y) - 5.5) - 0.95;
	float flute = abs(q.y - 4.5 * sin(q.x * 0.40)) - 1.35;
	float ink = pk_ink(min(ring, max(min(liner, flute), abs(q.x) - 33.0)), aa);
	// DP / 32 ECT
	ink = max(ink, pk_type(vec2(q.x, 19.0 - q.y), 3.2, aa, 2, ivec4(4, 16, 0, 0), ivec4(0), ivec4(0)));
	return max(ink, pk_type(vec2(q.x, -18.0 - q.y), 1.85, aa, 6, ivec4(30, 29, 0, 5), ivec4(3, 20, 0, 0), ivec4(0)));
}
#endif

float printed(vec2 p, vec2 half_, float seed, float aa) {
	float s = clamp(min(half_.x, half_.y) * 2.0 / 330.0, 0.5, 1.5), kind = roll(seed, 3.0), ink = 0.0;
	if (kind < 0.62) {
		vec2 at = vec2(half_.x - 78.0 * s, half_.y - 40.0 * s);
		if (roll(seed, 4.0) < 0.3) at.x = -at.x;
		if (max(abs(p.x - at.x) - 62.0 * s, abs(p.y - at.y) - 24.0 * s) < 0.0) ink = signs((p - at) / s, aa / s);
	}
	if (kind > 0.25 && kind < 0.9) {
		ivec4 no = serial_number(seed);
		vec2 q = vec2(p.x + half_.x - 70.0 * s, -(p.y + half_.y - 26.0 * s));
		ink = max(ink, pk_type(q, 2.5 * s, aa, 7, ivec4(4, 16, 0, no.x), no.yzww, ivec4(0)));
		q = vec2(p.x - half_.x + 52.0 * s, p.y + half_.y - 28.0 * s);
		ink = max(ink, tracking_bars(q / s, vec2(34.0, 12.0), aa / s));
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
	a *= mix(vec3(0.76, 0.72, 0.65), vec3(1.16, 1.17, 1.15), roll(seed, 7.0)) * mix(0.90, 1.09, m.g);
	a *= 1.0 + (fine.a - 0.5) * 0.24;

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
	// Two shallow score marks where the corrugations were crushed for folding.
	// Both sides of an open flap bend at the hinge, never at the free end.
	if (v_face <= 1 || v_face == 6 || v_face == 7) {
		float base = p.y + half_.y;
		float fold = (v_face <= 1 ? rim.y : base) - 5.4 + (m.r - 0.5) * 1.4;
		float crease = pk_ink(abs(fold) - 0.9, aa) + 0.5 * pk_ink(abs(fold - 3.2) - 0.55, aa);
		a *= 1.0 - 0.34 * crease * close;
		tilt.y += close * (v_face <= 1 ? sign(p.y) : -1.0) * clamp(fold, -1.0, 1.0) * 0.16 * smoothstep(3.5, 0.0, abs(fold));
		if (v_face <= 1) {
			// Belt grime catches on the bottom turn of the paper.
			float scuff = smoothstep(29.0, 0.0, base + ragged) * (0.23 + 0.58 * worn);
			a *= 1.0 - scuff * (0.32 + 0.48 * fine.g);
			ao *= mix(0.72, 1.0, smoothstep(0.0, 17.0, base));
		}
	}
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
		float high = v_uv.y * 2.0 - 1.0, wave = high - 0.68 * sin(p.x * 0.8976);
		// The UV size field bottoms out at 20 mm but the exposed edge is 4 mm.
		float coverage = length(fwidth(vec2(p.x, high * 2.0)));
		float line = pk_ink(abs(wave) - 0.18, 0.28 * coverage);
		float liner = pk_ink(0.78 - abs(high), 0.25 * coverage);
		a *= mix(0.61, mix(0.11, 1.22, max(line, liner)), smoothstep(4.2, 1.0, coverage));
	} else if (v_face == 5) {
		a *= vec3(0.94, 0.92, 0.88);
		ao = mix(0.34, 1.0, smoothstep(0.0, 0.85, v_uv.y)) * mix(0.72, 1.0, smoothstep(0.0, 70.0, rim.x));
	} else if (v_face == 7) {
		// The inside of a lid is rubbed pale along the rough sheared edges.
		float raw = smoothstep(7.0, 0.0, min(rim.x, half_.y - p.y) + 0.5 * ragged);
		a = mix(a, a * vec3(1.28, 1.36, 1.47) + 0.018, raw * 0.70);
#ifdef OPEN
		if (v_flap == 3 && aa < 5.0) {
			vec2 q = half_ - p - vec2(79.0, 73.0);
			if (dot(q, q) < 2500.0) {
				float mark = mill_stamp(q, aa) * smoothstep(5.0, 2.0, aa);
				float fade = clamp(0.81 + 0.6 * (fine.a - 0.5) - 0.46 * fine.b - 0.15 * worn, 0.0, 0.92);
				a = mix(a, vec3(0.024, 0.061, 0.096), mark * fade);
			}
		}
#endif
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
		// A pressed rim around the hand opening exposes pale fibres.
		float lip = pk_ink(abs(d - 2.8 + ragged * 0.07) - 1.75, aa);
		a = mix(a, a * vec3(1.38, 1.45, 1.52) + 0.03, lip * (0.5 + 0.44 * worn));
		a *= 1.0 - 0.27 * pk_ink(abs(d - 5.5) - 0.85, aa) * close;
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
		float across = v_face == 1 ? p.x : p.y, along = v_face == 1 ? rim.y : p.x;
		// Centre the strip at each fold so it meets the ends on both sides.
		float settle = v_face == 1 ? along : rim.x;
		float skew = (roll(seed, 60.0) - 0.5) * 7.0 + (roll(seed, 61.0) - 0.5) * 0.014 * along;
		skew *= smoothstep(0.0, 88.0, settle);
		float x = across - skew;
		float end = 58.0 + 29.0 * roll(seed, 62.0);
		if (v_face == 1 && v_flags.y == 1) {
			float handle = max(62.0, v_size.y * 0.24);
			end = min(end, (p.y > 0.0 ? handle : v_size.y - handle) - 24.0);
		}
		end += 3.6 * abs(fract(across * 0.33) - 0.5) * close + across * 0.18 * (roll(seed, 63.0) - 0.5);
		float d = v_face == 1 ? max(abs(x) - 24.0, along - end) : abs(x) - 24.0;
		tape = pk_ink(d, aa);
		if (tape > 0.0) {
			// wrinkles run askew over it, air is caught below them, and dust sticks to its rims
			float pull = texture(wear_map, vec2(along * 0.0016, x * 0.012) + shift).r;
			float crease = exp(-abs(x * 0.5 + (along - 260.0 * roll(seed, 64.0) + 60.0) * 0.8) * 0.9) + exp(-abs(x * 0.9 - (along + 240.0 * roll(seed, 65.0) - 130.0)) * 0.8);
			float blister = smoothstep(0.56, 0.72, pull + 0.25 * (fine.r - 0.5));
			vec3 film = mix(a * vec3(0.60, 0.44, 0.27), vec3(0.26, 0.111, 0.038), 0.52);
			film = mix(film, film * 1.40 + 0.055, blister * 0.85);
			film = mix(film, vec3(0.30, 0.27, 0.23), smoothstep(5.0, 0.0, 24.0 - abs(x)) * (0.18 + 0.4 * worn) * fine.g);
			// Adhesive bridges the gap between the flaps and catches the light
			// in two narrow lips. Normal changes follow the strip over the end.
			float ridge = smoothstep(4.5, 0.0, abs(abs(x) - 22.4));
			float bridge = v_face == 1 ? 0.0 : smoothstep(3.5, 0.0, abs(across));
			film *= 1.0 + 0.44 * min(crease, 1.0) * close + 0.30 * ridge * close - 0.24 * bridge * close;
			float slope = (0.21 * ridge * sign(x) - 0.16 * bridge * sign(across) + crease * 0.22) * close;
			vec2 wrinkle = v_face == 1 ? vec2(slope, 0.0) : vec2(0.0, slope);
			a = mix(a, film, tape);
			ro = mix(ro, 0.19 + 0.18 * blister + 0.22 * fine.g * worn, tape);
			shine = mix(shine, 0.56, tape);
			tilt = mix(tilt, tilt * 0.45 + wrinkle + (vec2(pull, fine.r) - 0.5) * 0.22, tape);
		}
		a *= 1.0 - 0.22 * smoothstep(1.8, 0.0, abs(d)) * close;
	}

	// --- a white label, a red band, or what is left of a label
	if (v_flags.z > 0 && (v_face == 0 || v_face == 2)) {
		float s = clamp(min(v_size.x, v_size.y) / 300.0, 0.42, 1.25);
		bool here = (roll(seed, 70.0) < 0.55) == (v_face == 0);
#ifndef OPEN
		// Do not paper over the large handling instructions.
		if (roll(seed, 3.0) > 0.72) here = v_face == 2;
#endif
		if (here) {
			vec2 at = (vec2(roll(seed, 71.0), roll(seed, 72.0)) - 0.5) * (v_size - vec2(175.0, 125.0) * s) * 0.75;
			float an = (roll(seed, 73.0) - 0.5) * 0.16;
			vec2 q = p - at;
			q = vec2(q.x * cos(an) + q.y * sin(an), q.y * cos(an) - q.x * sin(an)) / s;
			float la = aa / s, d = pk_rect(q, vec2(74.0, 52.0), 3.0);
			if (v_flags.z == 3) d = max(d, 18.0 * (fine.r + m.r - 1.0) + q.x * 0.25 - 4.0);          // somebody has torn it off
			float on = pk_ink(d, la);
			if (on > 0.0) {
				vec3 paper = vec3(0.86, 0.84, 0.78) * mix(0.90, 1.0, fine.a);
				if (v_flags.z == 2) {
					float white = pk_type(vec2(q.x, -q.y - 18.0), 3.6, la, 7, ivec4(6, 18, 1, 7), ivec4(9, 12, 5, 0), ivec4(0));
					white = max(white, signs(q - vec2(0.0, 20.0), la));
					white = max(white, pk_ink(abs(pk_rect(q, vec2(69.0, 47.0), 1.8)) - 1.3, la));
					paper = mix(vec3(0.56, 0.030, 0.022), paper, white * 0.96);
				} else {
					float ink = manifest(q, seed, la);
					ink += 0.66 * ink * (1.0 - ink) * smoothstep(3.5, 1.0, la);
					paper = mix(paper, vec3(0.022, 0.025, 0.030), ink * (0.96 - 0.42 * fine.b * worn));
				}
				a = mix(a, paper, on);
				ro = mix(ro, 0.55, on);
				shine = mix(shine, 0.30, on);
				tilt = mix(tilt, tilt * 0.55, on);
			}
			a *= 1.0 - 0.36 * smoothstep(2.5, 0.0, abs(d - 0.8)) * close;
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
#ifdef HALL_BOX
	// The open lid admits light from above. The warm paper floor returns it
	// to the inside walls, fading into the corners and shutting off in transit.
	if (v_face == 5) {
		vec3 overhead = hall_light(wp, vec3(0.0, 1.0, 0.0));
		vec3 bounce = min(overhead * vec3(3.3, 2.5, 1.7), vec3(0.27, 0.22, 0.17) * depot_light.x);
		EMISSION = a * bounce * ao * smoothstep(0.24, 0.66, flaps);
	}
#endif
}
