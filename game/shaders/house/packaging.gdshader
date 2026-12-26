shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

uniform int panel = 0;

// A short dotted batch stamp on the pressed gable fin. The start
// of the UV strip is the corner which unfolds into a pouring spout.
vec3 fin_print(vec2 p, float aa) {
	vec3 green = vec3(0.036, 0.19, 0.108);
	float arrow = min(max(abs(p.y) - 0.78, abs(p.x + 19.5) - 7.0),
			max(abs(abs(p.y) - 0.61 * (p.x + 27.0)) - 0.93, abs(p.x + 24.3) - 3.0));
	vec3 c = mix(vec3(0.96, 0.941, 0.85), green, pk_ink(arrow, aa));
	return mix(c, green, pk_type(p - vec2(9.00, 0.00), 0.794, aa, 9, // 26 DEC 04
			ivec4(29, 33, 0, 4), ivec4(5, 3, 0, 27), ivec4(31, 0, 0, 0)));
}

vec3 milk_print(vec2 p, float aa) {
	vec3 green = vec3(0.063, 0.26, 0.14);
	vec3 dark = vec3(0.028, 0.13, 0.085);
	vec3 paper = vec3(0.96, 0.944, 0.87);
	vec3 c = mix(paper, green, pk_ink(p.y + 62.5, aa));
	c = mix(c, paper, pk_type(p - vec2(0.00, -78.00), 1.000, aa, 11, // DAILY DAISY
			ivec4(4, 1, 9, 12), ivec4(25, 0, 4, 1), ivec4(9, 19, 25, 0)));
	vec2 q = p - vec2(0.0, -45.0);
	vec2 petals = abs(q);
	float petal = min(length(petals - vec2(0.0, 7.0)), length(petals - vec2(7.0, 0.0)));
	petal = min(petal, length(petals - vec2(4.97)));
	c = mix(c, green, pk_ink(petal - 4.42, aa));
	c = mix(c, vec3(1.0, 0.65, 0.12), pk_ink(length(q) - 4.9, aa));
	float heading = pk_type(p - vec2(0.00, -23.00), 1.010, aa, 10, // PER 100 ML
			ivec4(16, 5, 18, 0), ivec4(28, 27, 27, 0), ivec4(13, 12, 0, 0));
	c = mix(c, dark, heading);
	float margin = abs(pk_rect(p - vec2(0.0, -0.5), vec2(28.1, 29.75), 1.6)) - 0.48;
	float rules = max(abs(mod(p.y + 15.0, 10.25) - 5.125) - 0.21, abs(p.y - 0.5) - 20.7);
	c = mix(c, green, pk_ink(min(margin, max(rules, abs(p.x) - 28.0)), aa));
	float lines = pk_type(p - vec2(0.00, -15.00), 0.860, aa, 11, // KCAL     64
			ivec4(11, 3, 1, 12), ivec4(0, 0, 0, 0), ivec4(0, 33, 31, 0));
	lines += pk_type(p - vec2(0.00, -4.75), 0.860, aa, 11, // FAT   3.6 G
			ivec4(6, 1, 20, 0), ivec4(0, 0, 30, 37), ivec4(33, 0, 7, 0));
	lines += pk_type(p - vec2(0.00, 5.50), 0.860, aa, 11, // CARB  4.7 G
			ivec4(3, 1, 18, 2), ivec4(0, 0, 31, 37), ivec4(34, 0, 7, 0));
	lines += pk_type(p - vec2(0.00, 15.75), 0.860, aa, 11, // PROT  3.3 G
			ivec4(16, 18, 15, 20), ivec4(0, 0, 30, 37), ivec4(30, 0, 7, 0));
	c = mix(c, dark, lines);
	c = mix(c, dark, pk_barcode(p - vec2(0.0, 40.8), vec2(21.75, 8.3), aa));
	float hill = p.y - 54.0 + 5.0 * sin(0.086 * p.x);
	c = mix(c, vec3(0.205, 0.388, 0.184), pk_ink(-hill, aa));
	c = mix(c, green, pk_ink(-p.y + 64.0 - 5.5 * sin(0.067 * p.x - 0.25), aa));
	return mix(c, paper, pk_type(p - vec2(0.00, 78.00), 1.020, aa, 9, // KEEP COLD
			ivec4(11, 5, 5, 16), ivec4(0, 3, 15, 12), ivec4(4, 0, 0, 0)));
}

// The reverse of Moon Crunch. A cat drawn in stars above the hills.
float sparkle(vec2 p, float radius, float aa) {
	p = abs(p);
	float d = 0.35 * max(p.x, p.y) + min(p.x, p.y);
	return pk_ink(d - radius * 0.35, aa);
}

vec3 cereal_print(vec2 p, float aa) {
	vec3 night = vec3(0.017, 0.045, 0.167);
	vec3 sky = vec3(0.069, 0.198, 0.456);
	vec3 snow = vec3(1.0, 0.94, 0.78);
	vec3 gold = vec3(1.0, 0.55, 0.055);
	vec3 c = mix(night, sky, smoothstep(-116.0, 107.0, p.y));
	float frame = abs(pk_rect(p, vec2(84.0, 128.0), 10.0)) - 0.93;
	c = mix(c, gold, pk_ink(frame, aa));
	vec2 tile = floor(p / 20.0);
	float seed = fract(dot(tile, vec2(0.236, 0.616)));
	vec2 mote = mod(p, 20.0) - 5.0 - 10.0 * vec2(seed, fract(seed * 13.16));
	float stars = sparkle(mote, 1.3 + 2.5 * seed, aa) * smoothstep(17.0, 24.0, length(p - vec2(-26.0, -15.0)));
	c = mix(c, snow, 0.43 * stars * pk_ink(pk_rect(p, vec2(79.0, 84.0), 3.0), aa));
	c = mix(c, snow, pk_type(p - vec2(0.00, -108.00), 4.480, aa, 4, // MOON
			ivec4(13, 15, 15, 14), ivec4(0), ivec4(0)));
	c = mix(c, gold, pk_type(p - vec2(0.00, -84.00), 3.030, aa, 6, // CRUNCH
			ivec4(3, 18, 21, 14), ivec4(3, 8, 0, 0), ivec4(0)));
	vec2 moon = p - vec2(48.0, -43.0);
	float crescent = max(length(moon) - 22.0, 19.0 - length(moon - vec2(8.3, -7.5)));
	c = mix(c, gold, pk_ink(crescent, aa));
	const vec2 cat[17] = {
		vec2(-40.0, 63.0), vec2(-37.0, 7.0), vec2(-59.0, -8.0), vec2(-61.0, -53.0),
		vec2(-40.0, -34.0), vec2(-13.0, -34.0), vec2(6.0, -53.0), vec2(7.0, -9.0),
		vec2(-10.0, 9.0), vec2(11.0, 25.0), vec2(24.0, 56.0), vec2(44.0, 50.0),
		vec2(58.0, 29.0), vec2(56.0, 12.0), vec2(41.0, 1.0), vec2(33.0, 12.0), vec2(40.0, 19.0)
	};
	float trace = 160.0;
	float points = 0.0;
	for (int i = 0; i < 17; i++) {
		points = max(points, sparkle(p - cat[i], 6.1, aa));
		if (i > 0) trace = min(trace, pk_line(p, cat[i - 1], cat[i]));
	}
	c = mix(c, mix(snow, sky, 0.48), pk_ink(trace - 0.84, aa));
	c = mix(c, snow, points);
	vec2 face = p - vec2(-26.0, -15.0);
	face.x = abs(face.x);
	float eyes = length((face - vec2(12.0, 0.0)) * vec2(1.3, 0.87)) - 3.0;
	float nose = max(face.y - 11.0, max(7.0 - face.y, face.x + face.y - 11.0));
	c = mix(c, gold, pk_ink(min(eyes, nose), aa));
	float hills = 67.0 - p.y - 12.0 * cos(p.x * 0.037);
	c = mix(c, night, pk_ink(hills, aa));
	c = mix(c, gold, pk_type(p - vec2(0.00, 88.00), 2.150, aa, 9, // TRACE THE
			ivec4(20, 18, 1, 3), ivec4(5, 0, 20, 8), ivec4(5, 0, 0, 0)));
	return mix(c, snow, pk_type(p - vec2(0.00, 108.00), 2.770, aa, 5, // STARS
			ivec4(19, 20, 1, 18), ivec4(19, 0, 0, 0), ivec4(0)));
}

vec3 bottle_print(vec2 p, float aa) {
	vec3 paper = vec3(0.96, 0.824, 0.565);
	vec3 ink = vec3(0.039, 0.083, 0.027);
	vec3 accent = vec3(0.41, 0.49, 0.062);
	vec3 foil = vec3(0.83, 0.45, 0.087);
	float title = 0.0;
	if (panel == 2) {
		title = pk_type(p - vec2(0.00, 16.00), 1.400, aa, 9, // OLIVE OIL
			ivec4(15, 12, 9, 22), ivec4(5, 0, 15, 9), ivec4(12, 0, 0, 0));
	} else if (panel == 3) {
		ink = vec3(0.206, 0.038, 0.011);
		accent = vec3(0.78, 0.101, 0.024);
		title = pk_type(p - vec2(0.00, 16.00), 1.610, aa, 7, // VINEGAR
			ivec4(22, 9, 14, 5), ivec4(7, 1, 18, 0), ivec4(0));
	} else if (panel == 4) {
		ink = vec3(0.13, 0.013, 0.031);
		accent = vec3(0.482, 0.028, 0.115);
		title = pk_type(p - vec2(0.00, 16.00), 1.400, aa, 9, // RED GRAPE
			ivec4(18, 5, 4, 0), ivec4(7, 18, 1, 16), ivec4(5, 0, 0, 0));
	} else {
		paper = vec3(0.95, 0.87, 0.70);
		ink = vec3(0.026, 0.078, 0.050);
		accent = vec3(0.20, 0.34, 0.132);
		title = pk_type(p - vec2(0.00, 16.00), 1.460, aa, 8, // BATH OIL
			ivec4(2, 1, 20, 8), ivec4(0, 15, 9, 12), ivec4(0));
	}
	vec3 c = mix(paper, ink, pk_ink(23.5 - p.y, aa));
	c = mix(c, ink, title);
	float rim = abs(pk_rect(p, vec2(35.2, 32.8), 3.5)) - 0.48;
	vec2 q = p - vec2(0.0, -11.0);
	rim = min(rim, abs(length(q) - 17.0) - 0.67);
	c = mix(c, foil, pk_ink(rim, aa));
	c = mix(c, mix(foil, paper, 0.63), pk_ink(length(q) - 15.6, aa));
	if (panel == 3 || panel == 4) {
		float stem = pk_line(q, vec2(0.0, -5.0), vec2(-2.0, -12.0));
		float blade = length(vec2(q.x - 4.3, (q.y + 10.3 + q.x * 0.27) * 2.3));
		c = mix(c, vec3(0.097, 0.222, 0.05), pk_ink(min(stem - 0.91, blade - 5.1), aa));
		if (panel == 3) {
			vec2 apple = vec2(abs(q.x), q.y) - vec2(3.54, 1.52);
			float fruit = length(apple * vec2(1.07, 0.87)) - 8.11;
			c = mix(c, accent, pk_ink(fruit, aa));
			c = mix(c, paper, pk_ink(length((q + vec2(6.0, 2.4)) * vec2(1.6, 1.0)) - 1.75, aa));
		} else {
			float row = clamp(floor((q.y + 7.6) / 6.0), 0.0, 2.0);
			float limit = (2.0 - row) * 3.5;
			float x = min(floor((abs(q.x) + limit + 3.5) / 7.0) * 7.0 - limit, limit);
			float grape = length(q - vec2(sign(q.x) * x, -4.2 + 6.2 * row));
			c = mix(c, mix(ink, accent, 0.44 + 0.22 * row), pk_ink(grape - 3.28, aa));
		}
	} else {
		c = pk_sprig(c, q, ink, accent, aa);
		if (panel == 2) {
			float olive = length(vec2(q.x - 5.5, (q.y - 7.8) * 0.78)) - 3.2;
			c = mix(c, ink, pk_ink(olive, aa));
		}
	}
	return mix(c, paper, pk_type(p - vec2(0.00, 28.00), 1.040, aa, 6, // 750 ML
			ivec4(34, 32, 27, 0), ivec4(13, 12, 0, 0), ivec4(0)));
}

void fragment() {
	vec3 flat_n = NORMAL;
	vec2 size_mm = vec2(76.0, 70.0);
	if (panel == 0) size_mm = vec2(67.0, 187.0);
	if (panel == 1) size_mm = vec2(187.0, 271.0);
	if (panel == 6) size_mm = vec2(63.0, 12.0);
	vec2 p = (UV - 0.5) * size_mm;
	float aa = max(0.03, 0.54 * length(fwidth(p)));
	if (panel == 0) ALBEDO = milk_print(p, aa);
	else if (panel == 1) ALBEDO = cereal_print(p, aa);
	else if (panel == 6) ALBEDO = fin_print(p, aa);
	else ALBEDO = bottle_print(p, aa);
	ROUGHNESS = panel == 0 || panel == 6 ? 0.51 : 0.69;
	SPECULAR = 0.24;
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
