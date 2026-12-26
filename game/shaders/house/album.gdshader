shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

uniform int product = 0;

const vec3 INDIGO = vec3(0.009, 0.033, 0.064);
const vec3 RUST = vec3(0.593, 0.083, 0.032);
const vec3 IVORY = vec3(0.938, 0.811, 0.579);
const vec3 AMBER = vec3(0.968, 0.48, 0.116);

float grain(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1248, 0.1083, 0.1321));
	q += dot(q, q.zxy + 32.14);
	return fract((q.y + q.z) * q.x);
}

float flake(vec2 p, float aa) {
	vec2 v = abs(p);
	v = vec2(max(v.x, dot(v, vec2(0.5, 0.8660254))),
			min(v.y, abs(dot(v, vec2(-0.8660254, 0.5)))));
	return pk_ink(min(pk_line(v, vec2(0.0), vec2(7.0, 0.0)),
			pk_line(v, vec2(3.5, 0.0), vec2(5.8, 1.9))) - 0.51, aa);
}

// A miniature winter landscape printed in successive screens. Keep
// the drawing continuous around the sleeve's physical circular window.
float grove(vec2 p, float spacing, float height) {
	float j = floor(p.x / spacing);
	vec2 q = vec2(abs(fract(p.x / spacing) - 0.5) * spacing, p.y);
	q.y += height * (0.57 + 0.46 * grain(vec2(j, spacing)));
	float tier = max(0.0, floor(q.y / (height * 0.105)));
	float span = (q.y / height + 0.048 * sin(j)) * spacing * 0.54;
	float branch = q.x - span - mod(q.y, height * 0.105) * 0.41;
	return min(max(-q.y, branch + 0.08 * tier), -p.y);
}

vec3 landscape(vec2 p, float aa) {
	vec3 sky = mix(vec3(0.009, 0.033, 0.089), vec3(0.036, 0.278, 0.407), smoothstep(0.0, 151.0, p.y));
	sky = mix(sky, vec3(0.72, 0.294, 0.163), smoothstep(104.0, 191.0, p.y));
	vec2 tile = floor(p / 19.0);
	vec2 star = (fract(p / 19.0) - 0.5) * 19.0;
	star += (vec2(grain(tile), grain(tile + 11.0)) - 0.5) * 16.2;
	sky = mix(sky, IVORY, 0.82 * pk_ink(length(star) - 0.94 * grain(tile - 0.43), aa));
	float moon = length(p - vec2(246.0, 62.0));
	sky = mix(sky, AMBER, pk_ink(abs(moon - 35.5) - 0.53, aa));
	sky = mix(sky, IVORY, pk_ink(moon - 31.0, aa));
	float x = p.x;
	float ridge = 123.0 + 0.79 * abs(x - 66.0) - p.y;
	ridge = min(ridge, 88.0 + 1.14 * abs(x - 243.0) - p.y);
	ridge = min(ridge, 105.0 + 0.67 * abs(x - 102.0) - p.y);
	ridge += 1.99 * sin(x * 0.32) + 0.85 * sin(x * 0.93);
	float snow = smoothstep(0.0, 1.0, ridge + 13.0 + 7.0 * sin(x * 0.25));
	vec3 rocks = mix(vec3(0.086, 0.235, 0.339), IVORY, snow);
	sky = mix(sky, rocks, pk_ink(ridge, aa));
	float shore = 164.0 + 24.0 * sin(x * 0.021 - 1.2);
	sky = mix(sky, vec3(0.013, 0.119, 0.183), pk_ink(shore - p.y, aa));
	float edge = grove(vec2(x, p.y - 208.0 - 14.0 * sin(x * 0.033)), 9.6, 35.0);
	sky = mix(sky, INDIGO, pk_ink(edge, aa));
	// Open the foreground in the centre. The gaps reveal pale, broken
	// strokes from the reflection of the sky in the lake.
	float water = pk_ink(228.0 + 5.0 * sin(x * 0.026) - p.y, aa);
	float ripple = mod(p.y + sin(0.11 * x) * 0.9, 5.7);
	float glint = pk_ink(abs(ripple - 2.7) - 0.71, aa) * smoothstep(-0.2, 0.9, sin(0.28 * x + p.y * 0.44));
	vec3 lake = mix(vec3(0.018, 0.165, 0.22), vec3(0.23, 0.51, 0.52), glint);
	sky = mix(sky, lake, water);
	float bank = 324.0 - abs(147.0 - x) * 0.89;
	float forest = grove(vec2(x + 6.0, p.y - bank), 24.0, 78.0);
	sky = mix(sky, vec3(0.004, 0.045, 0.063), pk_ink(forest, aa));
	float foreground = 276.0 + 6.0 * sin(0.028 * x) - p.y;
	return mix(sky, vec3(0.003, 0.014, 0.024), pk_ink(foreground, aa));
}

vec3 cover(vec2 p, float aa) {
	vec3 c = landscape(p, aa);
	vec2 q = abs(p - 157.5);
	float border = max(q.x, q.y);
	float ring = length(q);
	c = mix(c, RUST, pk_ink(150.5 - border, aa));
	c = mix(c, IVORY, pk_ink(abs(border - 147.5) - 0.62, aa));
	c = mix(c, AMBER, pk_ink(abs(ring - 67.3) - 1.13, aa));
	float title = pk_type(p - vec2(112.0, 47.0), 4.01, aa, 9, ivec4(2, 12, 21, 5), ivec4(0, 8, 15, 21), ivec4(18, 0, 0, 0));
	float by = pk_type(p - vec2(81.0, 76.0), 1.90, aa, 10, ivec4(1, 12, 4, 5), ivec4(18, 0, 17, 21), ivec4(1, 25, 0, 0));
	float line = pk_rect(p - vec2(112.0, 24.0), vec2(89.0, 0.88), 0.0);
	float name = pk_type(p - vec2(157.5, 293.0), 1.39, aa, 12, ivec4(14, 15, 18, 20), ivec4(8, 0, 18, 5), ivec4(3, 15, 18, 4));
	c = mix(c, IVORY, max(title, name));
	return mix(c, AMBER, max(by, pk_ink(line, aa)));
}

vec3 notes(vec2 p, float aa) {
	vec2 q = abs(p - 157.5);
	float border = max(q.x, q.y);
	float r = length(q);
	vec3 c = mix(IVORY * 0.69, RUST, pk_ink(148.0 - border, aa));
	c = mix(c, INDIGO, pk_ink(abs(border - 141.0) - 0.68, aa));
	c = mix(c, RUST, pk_ink(abs(r - 70.0) - 1.4, aa));
	float title = pk_type(p - vec2(157.5, 42.0), 3.26, aa, 10, ivec4(1, 12, 4, 5), ivec4(18, 0, 17, 21), ivec4(1, 25, 0, 0));
	float name = pk_type(p - vec2(157.5, 67.0), 1.74, aa, 9, ivec4(2, 12, 21, 5), ivec4(0, 8, 15, 21), ivec4(18, 0, 0, 0));
	float a = pk_type(p - vec2(59.0, 111.0), 1.92, aa, 1, ivec4(1, 0, 0, 0), ivec4(0), ivec4(0));
	float b = pk_type(p - vec2(256.0, 111.0), 1.92, aa, 1, ivec4(2, 0, 0, 0), ivec4(0), ivec4(0));
	c = mix(c, RUST * 0.38, max(max(a, b), name));
	float listing = pk_type(p - vec2(59.0, 137.0), 1.21, aa, 5, ivec4(6, 18, 15, 19), ivec4(20, 0, 0, 0), ivec4(0));
	listing += pk_type(p - vec2(59.0, 152.0), 1.21, aa, 5, ivec4(6, 5, 18, 18), ivec4(25, 0, 0, 0), ivec4(0));
	listing += pk_type(p - vec2(59.0, 167.0), 1.21, aa, 9, ivec4(2, 12, 21, 5), ivec4(0, 8, 15, 21), ivec4(18, 0, 0, 0));
	listing += pk_type(p - vec2(256.0, 137.0), 1.21, aa, 8, ivec4(18, 5, 4, 0), ivec4(16, 9, 14, 5), ivec4(0));
	listing += pk_type(p - vec2(256.0, 152.0), 1.21, aa, 5, ivec4(23, 8, 1, 18), ivec4(6, 0, 0, 0), ivec4(0));
	listing += pk_type(p - vec2(256.0, 167.0), 1.21, aa, 7, ivec4(9, 3, 5, 0), ivec4(15, 21, 20, 0), ivec4(0));
	float foot = pk_type(p - vec2(157.5, 257.0), 1.43, aa, 12, ivec4(14, 15, 18, 20), ivec4(8, 0, 18, 5), ivec4(3, 15, 18, 4));
	foot += pk_type(p - vec2(157.5, 275.0), 1.27, aa, 11, ivec4(19, 20, 5, 18), ivec4(5, 15, 0, 0), ivec4(27, 28, 31, 0));
	foot += pk_barcode(p - vec2(259.0, 266.0), vec2(24.0, 10.0), aa);
	c = mix(c, RUST, flake(p - vec2(55.0, 266.0), aa));
	return mix(c, INDIGO, max(max(foot, title), listing));
}

vec3 label(vec2 p, float aa) {
	float d = length(p);
	// Oxblood stock holds the reversed lettering in strong lamplight.
	vec3 c = mix(AMBER, vec3(0.227, 0.012, 0.009), pk_ink(d - 45.9, aa));
	c = mix(c, INDIGO, pk_ink(abs(d - 43.7) - 0.54, aa));
	c = mix(c, IVORY, pk_ink(max(abs(p.y) - 7.2, d - 44.1), aa));
	c = mix(c, AMBER, pk_ink(abs(d - 9.4) - 0.64, aa));
	float mark = pk_type(p - vec2(0.0, -19.0), 1.39, aa, 9, ivec4(2, 12, 21, 5), ivec4(0, 8, 15, 21), ivec4(18, 0, 0, 0));
	mark += pk_type(p - vec2(0.0, -31.0), 0.89, aa, 5, ivec4(14, 15, 18, 20), ivec4(8, 0, 0, 0), ivec4(0));
	mark += pk_type(p - vec2(0.0, 20.0), 1.08, aa, 10, ivec4(1, 12, 4, 5), ivec4(18, 0, 17, 21), ivec4(1, 25, 0, 0));
	mark += pk_type(p - vec2(0.0, 31.0), 0.75, aa, 10, ivec4(19, 20, 5, 18), ivec4(5, 15, 0, 27), ivec4(28, 31, 0, 0));
	c = mix(c, IVORY, mark);
	float side = pk_type(p - vec2(-26.0, 0.0), 0.89, aa, 5, ivec4(12, 16, 0, 30), ivec4(30, 0, 0, 0), ivec4(0));
	side += pk_type(p - vec2(25.0, 0.0), 0.92, aa, 3, ivec4(27, 28, 31, 0), ivec4(0), ivec4(0));
	return mix(c, INDIGO, side);
}

// Decorative grand staves. These are small printing ornaments laid out
// directly in page space, independent of the playable keyboard.
float clefs(vec2 p, float aa) {
	vec2 q = p - vec2(5.7, -7.25);
	float d = abs(length(q) - 2.54) - 0.46;
	d = min(d, abs(length(q - vec2(0.28, 0.27)) - 1.17) - 0.28);
	d = min(d, pk_line(q, vec2(-0.92, -6.73), vec2(0.74, 4.03)) - 0.30);
	d = min(d, abs(length((q + vec2(0.54, 4.18)) * vec2(1.7, 1.0)) - 2.41) - 0.40);
	d = min(d, length(q - vec2(0.19, 4.38)) - 0.88);
	q = p - vec2(4.57, 8.53);
	d = min(d, max(abs(length(q) - 2.56) - 0.59, -q.x + q.y * 0.57 - 0.21));
	d = min(d, length(q - vec2(-1.02, -1.00)) - 1.04);
	d = min(d, length(vec2(q.x - 4.43, abs(q.y + 0.54) - 1.04)) - 0.41);
	return pk_ink(d, aa);
}

vec3 folio(vec2 p, float aa, float page) {
	vec3 paper = mix(vec3(0.805, 0.686, 0.475), vec3(0.943, 0.871, 0.707),
			smoothstep(0.0, 17.0, min(105.0 - abs(p.x - 105.0), 145.0 - abs(p.y - 145.0))));
	vec3 ink = vec3(0.018, 0.028, 0.031);
	float title = pk_type(p - vec2(105.0, 22.0), 1.77, aa, 10, ivec4(6, 9, 18, 19), ivec4(20, 0, 19, 14), ivec4(15, 23, 0, 0));
	float copy = pk_type(p - vec2(105.0, 36.0), 0.79, aa, 9, ivec4(6, 15, 18, 0), ivec4(16, 9, 1, 14), ivec4(15, 0, 0, 0));
	float page_no = pk_type(p - vec2(105.0, 277.0), 0.90, aa, 1,
			ivec4(28 + product, 0, 0, 0), ivec4(0), ivec4(0));
	vec2 corner = vec2(abs(p.x - 105.0) - 78.0, p.y - 22.0);
	float rule = pk_rect(vec2(abs(p.x - 105.0) - 54.0, p.y - 36.0), vec2(34.0, 0.28), 0.0);
	paper = mix(paper, RUST, max(flake(corner, aa), max(pk_ink(rule, aa), page_no)));
	paper = mix(paper, ink, max(title, copy));
	float row = clamp(round((p.y - 62.0) / 38.2), 0.0, 5.0);
	vec2 q = p - vec2(15.0, row * 38.2 + 62.0);
	float y = abs(q.y) - 8.45;
	float bounds = abs(q.x - 90.0) - 90.0;
	float staff = max(abs(y - 2.0 * clamp(round(y * 0.5), -2.0, 2.0)) - 0.175, bounds);
	float bars = abs(q.x - 12.0 - 42.0 * clamp(round((q.x - 12.0) / 42.0), 1.0, 4.0));
	bars = max(min(bars, abs(q.x)) - 0.285, abs(q.y) - 12.45);
	float stroke = max(pk_ink(min(staff, bars), aa), clefs(q, aa));
	float cell = clamp(floor((q.x - 12.0) / 10.5), 0.0, 15.0);
	float seed = grain(vec2(row + page * 6.0, cell + 27.0 * step(0.0, q.y)));
	vec2 head = vec2(q.x - 17.25 - 10.5 * cell, q.y - sign(q.y) * 8.45);
	head.y -= floor(seed * 7.0) - 3.0;
	float tilt = length(vec2(head.x * 0.68, head.y + 0.21 * head.x));
	float dot_ink = seed > 0.88 ? abs(tilt - 0.88) - 0.26 : tilt - 1.11;
	float side = q.y > 0.0 ? -1.0 : 1.0;
	float stem = pk_rect(head * side - vec2(1.38, -3.44), vec2(0.18, 3.51), 0.0);
	float hook = pk_line(head * side, vec2(1.37, -6.57), vec2(3.44, -4.97)) - 0.44;
	float marks = min(dot_ink, min(stem, seed < 0.42 ? hook : 8.0));
	if (seed < 0.16) marks = pk_rect(head, vec2(1.51, 0.79), 0.14);
	stroke = max(stroke, pk_ink(max(marks, bounds), aa));
	return mix(paper, ink, stroke);
}

void fragment() {
	vec3 flat_n = NORMAL;
	vec2 dims = product < 3 ? vec2(210.0, 290.0) : vec2(product == 5 ? 300.0 : 315.0);
	vec2 p = UV * dims;
	float aa = max(0.038, 0.49 * length(fwidth(p)));
	float r = length(p - 150.0);
	float grooves = r * 3.65;
	float fine = 1.0 - smoothstep(0.21, 0.75, fwidth(grooves));
	float tooth = (grain(floor(p * 3.2)) - 0.5) * (1.0 - smoothstep(0.16, 0.68, aa));
	ROUGHNESS = 0.79;
	SPECULAR = 0.23;
	vec3 dye;
	if (product < 3) {
		dye = folio(p, aa, float(product));
	} else if (product == 3) {
		dye = cover(p, aa);
		SPECULAR = 0.095;
		ROUGHNESS = 0.81;
	} else if (product == 4) {
		dye = notes(p, aa);
		SPECULAR = 0.048;
	} else if (r < 49.09) {
		dye = label(p - 150.0, aa) * 0.88;
		SPECULAR = 0.041;
		ROUGHNESS = 0.85;
	} else {
		vec2 radial = (p - 150.0) / r;
		float land = min(abs(r - 54.7), abs(r - 61.5));
		float band = min(abs(r - 106.0), abs(r - 131.0));
		float pitch = 0.5 + 0.5 * cos(grooves * TAU);
		// Slower changes in groove density stay visible as the fine
		// ridges disappear at a grazing angle.
		float bands = 0.087 * sin(r * 5.3 + sin(r * 1.8)) + 0.045 * cos(r * 7.3);
		float shine = mix(0.5, pitch, fine) + bands * (1.0 - smoothstep(0.15, 0.5, aa));
		float gap = pk_ink(min(land, band) - 0.69, aa);
		float sheen = pow(abs(dot(radial, vec2(0.808, -0.589))), 11.0);
		dye = vec3(0.011, 0.018, 0.027) * (0.6 + 1.13 * shine + 2.08 * sheen - 0.61 * gap);
		ROUGHNESS = 0.27 + 0.083 * shine - 0.107 * gap;
		SPECULAR = 0.51;
		ANISOTROPY = 0.67;
		ANISOTROPY_FLOW = vec2(-radial.y, radial.x);
	}
	ALBEDO = dye * (1.0 + tooth * 0.096);
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		vec4 irr, rad;
		gi_all(wp, wn, normalize((INV_VIEW_MATRIX * vec4(flat_n, 0.0)).xyz), wv, ROUGHNESS, irr, rad);
		IRRADIANCE = irr;
		RADIANCE = rad;
	}
}
