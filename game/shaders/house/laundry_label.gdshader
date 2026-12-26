shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

// The laundry room's three labels share a cut line, type and palette.
// Use a 76 x 100 design grid, regardless of the size of the container.
uniform int product = 0;

float thread_band(float x, float aa) {
	float periodic = abs(fract(x / 3.35 + 0.5) - 0.5) * 3.35;
	return pk_ink(periodic - 0.44, aa) * (1.0 - smoothstep(0.55, 1.96, aa));
}

vec3 wool_ball(vec3 base, vec2 p, vec3 dark, vec3 dye, float aa) {
	// Three overlapping bands wind in different directions around the ball.
	vec2 q = p + vec2(1.8, 0.6);
	float edge = length(q) - 13.25;
	float thread = abs(p.y - 12.92 + 1.4 * sin(0.49 * p.x)) - 0.75;
	thread = max(thread, abs(p.x - 11.0) - 9.1);
	vec3 c = mix(base, dark, pk_ink(thread, aa));
	float bulge = 0.027 * dot(q, q);
	float upper = q.y - 0.54 * q.x + 0.012 * q.x * q.x + 2.1;
	float right_side = q.x + 0.42 * q.y - 5.7 + 0.015 * q.y * q.y;
	float strand = thread_band(q.y + 0.56 * q.x + bulge, aa);
	strand = mix(strand, thread_band(upper - 0.075 * q.x, aa), pk_ink(upper, aa));
	strand = mix(strand, thread_band(right_side + 0.17 * q.y, aa), pk_ink(-right_side, aa));
	strand = max(strand, pk_ink(min(abs(upper), abs(right_side)) - 0.47, aa));
	c = mix(c, dark, pk_ink(edge - 1.14, aa));
	return mix(c, mix(dye, dark, strand * 0.86), pk_ink(edge + 0.29, aa));
}

float gleam(vec2 p, float r, float aa) {
	vec2 a = abs(p);
	return pk_ink(0.35 * max(a.x, a.y) + min(a.x, a.y) - r * 0.35, aa);
}

vec3 clean_print(vec3 base, vec2 p, vec3 dark, vec3 dye, float aa) {
	vec2 q = p - vec2(-4.0, 1.1);
	float bubble = abs(length(q) - 10.5) - 1.08;
	bubble = min(bubble, abs(length(q - vec2(14.0, 8.0)) - 3.0) - 0.74);
	bubble = min(bubble, abs(length(q - vec2(-8.0, -13.0)) - 2.35) - 0.55);
	vec3 c = mix(base, dye, pk_ink(length(q) - 10.18, aa));
	c = mix(c, dark, pk_ink(bubble, aa));
	c = mix(c, base, gleam(q, 7.65, aa));
	c = mix(c, dark, gleam(q - vec2(14.0, -8.0), 6.28, aa));
	return mix(c, vec3(0.96, 0.50, 0.055), gleam(q - vec2(19.0, 0.0), 3.65, aa));
}

vec3 linen_print(vec3 base, vec2 p, vec3 dark, vec3 dye, float aa) {
	// A folded shirt with a contrast neck and a pair of buttons.
	vec2 q = vec2(abs(p.x), p.y);
	float sleeve = pk_rect(vec2(0.8 * q.x + 0.6 * q.y - 4.85, 0.8 * q.y - 0.6 * q.x + 12.7), vec2(4.5, 6.0), 1.45);
	float seam = min(sleeve, pk_rect(p, vec2(10.2, 12.9), 2.0));
	seam = max(seam, 4.45 - length(p + vec2(0.0, 13.0)));
	base = mix(base, dark, pk_ink(seam - 1.07, aa));
	base = mix(base, dye, pk_ink(seam + 0.62, aa));
	float detail = pk_line(q, vec2(4.0, -11.1), vec2(0.0, -4.0)) - 0.7;
	detail = min(detail, length(vec2(p.x, abs(p.y - 2.3) - 2.37)) - 1.06);
	return mix(base, dark, pk_ink(detail, aa));
}

void fragment() {
	vec3 flat_n = NORMAL;
	vec2 p = (UV - 0.5) * vec2(76.0, 100.0);
	float aa = max(0.035, 0.51 * length(fwidth(p)));
	vec3 cream = vec3(0.965, 0.896, 0.704);
	vec3 dark = product == 1 ? vec3(0.011, 0.055, 0.118) : vec3(0.018, 0.078, 0.056);
	vec3 dye = product == 0 ? vec3(0.85, 0.261, 0.104) : vec3(0.071, 0.47, 0.54);
	float wave = 2.6 * sin(p.x * 0.082 + 1.0);
	vec3 c = mix(cream, dark, pk_ink(33.4 + wave - p.y, aa));
	float line = abs(pk_rect(p, vec2(34.4, 46.4), 7.95)) - 0.65;
	c = mix(c, dye, pk_ink(line, aa));
	float title = pk_type(p - vec2(0.00, -29.00), 2.500, aa, 4, // LOOM
			ivec4(12, 15, 15, 13), ivec4(0), ivec4(0));
	c = mix(c, dark, title);
	vec2 centre = p - vec2(0.0, -1.2);
	float halo = length(centre) - 18.3;
	c = mix(c, mix(cream, dye, 0.19), pk_ink(halo, aa));
	float subtitle = 0.0;
	float qty = 0.0;
	if (product == 0) {
		c = wool_ball(c, centre, dark, dye, aa);
		subtitle = pk_type(p - vec2(0.00, 24.00), 1.290, aa, 9, // WOOL WASH
			ivec4(23, 15, 15, 12), ivec4(0, 23, 1, 19), ivec4(8, 0, 0, 0));
		qty = pk_type(p - vec2(0.00, 40.00), 1.040, aa, 6, // 750 ML
			ivec4(34, 32, 27, 0), ivec4(13, 12, 0, 0), ivec4(0));
	} else if (product == 1) {
		c = clean_print(c, centre, dark, dye, aa);
		subtitle = pk_type(p - vec2(0.00, 24.00), 1.160, aa, 10, // STAIN LIFT
			ivec4(19, 20, 1, 9), ivec4(14, 0, 12, 9), ivec4(6, 20, 0, 0));
		qty = pk_type(p - vec2(0.00, 40.00), 1.040, aa, 6, // 400 ML
			ivec4(31, 27, 27, 0), ivec4(13, 12, 0, 0), ivec4(0));
	} else {
		c = linen_print(c, centre, dark, dye, aa);
		subtitle = pk_type(p - vec2(0.00, 24.00), 1.160, aa, 10, // DAILY WASH
			ivec4(4, 1, 9, 12), ivec4(25, 0, 23, 1), ivec4(19, 8, 0, 0));
		qty = pk_type(p - vec2(0.00, 40.00), 1.040, aa, 5, // 1.5 L
			ivec4(28, 37, 32, 0), ivec4(12, 0, 0, 0), ivec4(0));
	}
	c = mix(c, dark, subtitle);
	ALBEDO = mix(c, cream, qty);
	ROUGHNESS = 0.51;
	SPECULAR = 0.28;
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
