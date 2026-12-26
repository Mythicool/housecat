shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

uniform int product = 0;

// Self-adhesive labels and removable spine cards. Coordinates in mm
// measured from the middle of the card, positive Y towards its foot.
const vec3 black = vec3(0.017, 0.023, 0.027);
const vec3 red = vec3(0.57, 0.041, 0.017);
const vec3 green = vec3(0.017, 0.139, 0.112);
const vec3 navy = vec3(0.02, 0.072, 0.131);
const vec3 paper = vec3(0.875, 0.799, 0.61);
const vec3 tab[6] = {
	green, red, vec3(0.61, 0.266, 0.035), green, navy, vec3(0.098, 0.066, 0.063)
};

float ruled_box(vec2 p, vec2 size, float width, float aa) {
	return pk_ink(abs(pk_rect(p, size, 0.72)) - width, aa);
}

vec3 spine_card(vec2 p, float aa) {
	vec3 dye = tab[product];
	vec3 base = mix(paper, dye, pk_ink(abs(abs(p.y) - 53.0) - 6.66, aa));
	float small = pk_type(p + vec2(0.0, 53.0), 1.220, aa, 4, // HOME
			ivec4(8, 15, 13, 5), ivec4(0), ivec4(0));
	small += pk_type(p - vec2(0.0, 53.0), 1.220, aa, 4, // FILE
			ivec4(6, 9, 12, 5), ivec4(0), ivec4(0));
	base = mix(base, paper, small);
	float rule = pk_ink(max(abs(p.x) - 17.0, abs(p.y + 14.2) - 0.75), aa);
	rule += pk_ink(max(abs(p.x) - 17.0, abs(p.y - 5.8) - 0.35), aa);
	float line = abs(mod(p.y + 0.6, 10.0) - 5.0);
	float ruled = pk_ink(max(max(abs(p.x) - 17.0, line - 0.22), abs(p.y - 24.4) - 11.0), aa);
	base = mix(base, dye, max(rule, max(0.42 * ruled, ruled_box(p, vec2(19.4, 60.0), 0.385, aa))));
	float digits = pk_type(p + vec2(0.0, 30.4), 3.28, aa, 2, ivec4(27, 28 + product, 0, 0), ivec4(0), ivec4(0));
	vec2 q = p + vec2(0.0, 4.0);
	float text;
	if (product == 0) text = pk_type(q, 1.254, aa, 5, // BILLS
			ivec4(2, 9, 12, 12), ivec4(19, 0, 0, 0), ivec4(0));
	else if (product == 1) text = pk_type(q, 1.254, aa, 4, // HEAT
			ivec4(8, 5, 1, 20), ivec4(0), ivec4(0));
	else if (product == 2) text = pk_type(q, 1.254, aa, 3, // TAX
			ivec4(20, 1, 24, 0), ivec4(0), ivec4(0));
	else if (product == 3) text = pk_type(q, 1.104, aa, 6, // GARDEN
			ivec4(7, 1, 18, 4), ivec4(5, 14, 0, 0), ivec4(0));
	else if (product == 4) text = pk_type(q, 1.254, aa, 3, // VET
			ivec4(22, 5, 20, 0), ivec4(0), ivec4(0));
	else text = pk_type(q, 1.254, aa, 3, // CAR
			ivec4(3, 1, 18, 0), ivec4(0), ivec4(0));
	return mix(base, black, max(text, digits));
}

// Three pictograms identify the box contents from across the office.
float emblem(vec2 p, float aa) {
	float d;
	if (product == 6) {
		float coil = abs(length(p) - 9.5);
		d = min(coil, abs(length(p) - 5.5));
		d = min(d, pk_line(p, vec2(0.0, 9.5), vec2(9.0, 9.5)));
		d = min(d, pk_rect(p - vec2(9.0, 6.6), vec2(1.9, 1.74), 0.555));
		d = min(d, pk_line(vec2(abs(p.x - 9.0), p.y), vec2(1.46, 6.0), vec2(1.46, 2.0)));
	} else if (product == 7) {
		vec2 q = vec2(abs(p.x) - 5.48, p.y - 0.21 * abs(p.x));
		d = abs(pk_rect(q, vec2(5.48, 8.72), 0.64));
		float row = abs(mod(q.y + 2.0, 4.0) - 2.0);
		d = min(d, max(max(abs(q.x) - 2.04, row + 0.35), abs(q.y) - 4.0));
	} else {
		d = length(p - vec2(0.0, 4.1)) - 6.7;
		d = min(d, max(abs(p.x) - 0.51 * (p.y + 10.9), p.y - 3.0));
		d = max(d, 1.87 - length(p - vec2(2.69, 5.81)));
	}
	return pk_ink(d - 0.89, aa);
}

vec3 box_card(vec2 p, float aa) {
	vec3 dye = product == 6 ? green : (product == 7 ? navy : red);
	float block = pk_ink(pk_rect(p - vec2(-53.0, 0.0), vec2(22.0, 21.0), 1.14), aa);
	vec3 base = mix(paper, dye, block);
	base = mix(base, paper, emblem(p + vec2(53.0, 0.0), aa));
	base = mix(base, dye, ruled_box(p, vec2(78.1, 24.0), 0.597, aa));
	float text;
	vec2 q = p - vec2(22.0, -6.0);
	if (product == 6) text = pk_type(q, 2.930, aa, 6, // CABLES
			ivec4(3, 1, 2, 12), ivec4(5, 19, 0, 0), ivec4(0));
	else if (product == 7) text = pk_type(q, 2.047, aa, 9, // NOTEBOOKS
			ivec4(14, 15, 20, 5), ivec4(2, 15, 15, 11), ivec4(19, 0, 0, 0));
	else text = pk_type(q, 2.080, aa, 9, // SPARE INK
			ivec4(19, 16, 1, 18), ivec4(5, 0, 9, 14), ivec4(11, 0, 0, 0));
	float divider = pk_ink(max(abs(q.x) - 46.0, abs(q.y - 11.0) - 0.375), aa);
	float code = pk_type(q - vec2(0.0, 19.0), 1.136, aa, 10,
			ivec4(1, 18, 3, 8), ivec4(9, 22, 5, 0), ivec4(27, product + 22, 0, 0)); // ARCHIVE 01..03
	return mix(mix(base, dye, max(code, divider)), black, text);
}

vec3 express(vec2 p, float aa) {
	vec3 stock = vec3(0.928, 0.87, 0.735);
	float stripe = abs(mod(p.x + p.y * 0.77, 9.0) - 4.5);
	float edge = max(abs(p.x) - 79.0, abs(abs(p.y) - 46.0) - 2.5);
	vec3 base = mix(stock, red, pk_ink(max(edge, stripe - 2.59), aa));
	float block = pk_ink(pk_rect(p - vec2(-26.0, -31.0), vec2(49.0, 8.8), 0.8), aa);
	base = mix(base, navy, block);
	base = mix(base, stock, pk_type(p + vec2(26.0, 31.0), 1.608, aa, 11, // WINTER POST
			ivec4(23, 9, 14, 20), ivec4(5, 18, 0, 16), ivec4(15, 19, 20, 0)));
	float border = ruled_box(p - vec2(50.0, -26.0), vec2(23.0, 13.0), 0.59, aa);
	float rush = pk_type(p - vec2(50.0, -26.0), 1.770, aa, 4, // RUSH
			ivec4(18, 21, 19, 8), ivec4(0), ivec4(0));
	base = mix(base, red, max(border, rush));
	float marks = pk_type(p + vec2(40.0, 6.0), 1.528, aa, 9, // TO  ROBIN
			ivec4(20, 15, 0, 0), ivec4(18, 15, 2, 9), ivec4(14, 0, 0, 0));
	marks += pk_type(p - vec2(-35.0, 8.0), 1.283, aa, 12, // NORTH VALLEY
			ivec4(14, 15, 18, 20), ivec4(8, 0, 22, 1), ivec4(12, 12, 5, 25));
	marks += pk_type(p - vec2(49.0, 2.0), 1.522, aa, 6, // 24 DEC
			ivec4(29, 31, 0, 4), ivec4(5, 3, 0, 0), ivec4(0));
	marks += pk_ink(max(abs(p.x) - 74.0, abs(p.y - 17.5) - 0.43), aa);
	marks += pk_barcode((p - vec2(-30.0, 30.0)) * 0.392, vec2(17.17, 3.301), aa * 0.392);
	marks += pk_type(p - vec2(45.0, 31.0), 1.321, aa, 8, // NV  0126
			ivec4(14, 22, 0, 0), ivec4(27, 28, 29, 33), ivec4(0));
	return mix(base, black, clamp(marks, 0.0, 1.0));
}

void fragment() {
	vec3 flat_n = NORMAL;
	vec2 extent = product < 6 ? vec2(44.0, 126.0) : (product == 9 ? vec2(168.0, 104.0) : vec2(164.0, 56.0));
	vec2 p = (UV - 0.5) * extent;
	float aa = max(0.04, 0.47 * length(fwidth(p)));
	vec3 dye;
	if (product < 6) dye = spine_card(p, aa);
	else if (product == 9) dye = express(p, aa);
	else dye = box_card(p, aa);
	vec3 seed = fract(floor(p.xyx * 3.07) * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed, seed.yzx + 33.33);
	float pulp = fract((seed.x + seed.y) * seed.z) - 0.5;
	ALBEDO = dye * (1.0 + 0.099 * pulp * (1.0 - smoothstep(0.12, 0.35, aa)));
	ROUGHNESS = product < 6 ? 0.614 : 0.848;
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
