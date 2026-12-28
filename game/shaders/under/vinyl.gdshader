shader_type spatial;
// A pressed record, thirty times as big. Each groove is a small hollow mirror: across the grooves it scatters a lamp into a long line that points at the middle, and splits it into colours.
// The shine stays where the lamps are while the record turns below it. Dust, scratches and the label turn with it.
#include "res://shaders/under/cave.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D close_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float radius = 4.5;
uniform vec2 spindle = vec2(0.0); // The record peeking out of its jacket shares the jacket's origin.
uniform int number = 0;
uniform vec3 paper : source_color = vec3(0.78, 0.20, 0.09);
uniform vec3 ink : source_color = vec3(0.96, 0.86, 0.63);
uniform vec3 second : source_color = vec3(0.13, 0.16, 0.19);
varying vec3 place;
varying vec3 up;
varying vec3 across;          // away from the middle, in the space of the eye
varying float groove;         // 1 where the vinyl is cut

void vertex() {
	place = VERTEX;
	place.xz -= spindle;
	up = NORMAL;
}

float hash(float n) { return fract(sin(n * 91.345) * 47453.5453); }

// Ink of the label, p in millimetres of the real record, y downwards. x: light ink, y: dark ink.
vec2 words(vec2 p, float aa) {
	float light = 0.0, dark = 0.0;
	if (number == 0) {
		light = pk_type(p - vec2(0.0, -25.5), 1.37, aa, 9, ivec4(3, 1, 20, 5), ivec4(18, 23, 1, 21), ivec4(12, 0, 0, 0));          // CATERWAUL
		light = max(light, pk_type(p - vec2(0.0, 20.0), 0.86, aa, 11, ivec4(20, 8, 5, 0), ivec4(14, 9, 14, 5), ivec4(0, 1, 13, 0)));   // THE NINE AM
		light = max(light, pk_type(p - vec2(0.0, 27.5), 0.86, aa, 9, ivec4(15, 18, 3, 8), ivec4(5, 19, 20, 18), ivec4(1, 0, 0, 0)));    // ORCHESTRA
		dark = pk_type(p - vec2(-30.0, 0.0), 0.84, aa, 6, ivec4(19, 9, 4, 5), ivec4(0, 1, 0, 0), ivec4(0));                          // SIDE A
		dark = max(dark, pk_type(p - vec2(29.0, 0.0), 1.55, aa, 2, ivec4(30, 30, 0, 0), ivec4(0), ivec4(0)));                          // 33
	} else if (number == 1) {
		light = pk_type(p - vec2(0.0, -25.5), 1.72, aa, 7, ivec4(16, 21, 18, 18), ivec4(9, 14, 7, 0), ivec4(0));                       // PURRING
		light = max(light, pk_type(p - vec2(0.0, 23.5), 0.95, aa, 9, ivec4(9, 14, 0, 19), ivec4(20, 5, 18, 5), ivec4(15, 0, 0, 0)));  // IN STEREO
		dark = pk_type(p - vec2(-30.0, 0.0), 0.84, aa, 6, ivec4(19, 9, 4, 5), ivec4(0, 2, 0, 0), ivec4(0));                          // SIDE B
		dark = max(dark, pk_type(p - vec2(29.0, 0.0), 1.55, aa, 2, ivec4(31, 32, 0, 0), ivec4(0), ivec4(0)));                          // 45
	} else {
		light = pk_type(p - vec2(0.0, -26.0), 1.7, aa, 7, ivec4(6, 5, 5, 4), ivec4(0, 13, 5, 0), ivec4(0));                            // FEED ME
		light = max(light, pk_type(p - vec2(0.0, 23.5), 0.82, aa, 10, ivec4(20, 8, 5, 0), ivec4(19, 9, 14, 7), ivec4(12, 5, 0, 0)));   // THE SINGLE
		dark = pk_type(p - vec2(-28.0, 0.0), 1.0, aa, 4, ivec4(12, 15, 21, 4), ivec4(0), ivec4(0));                                    // LOUD
		dark = max(dark, pk_type(p - vec2(29.0, 0.0), 1.55, aa, 2, ivec4(34, 35, 0, 0), ivec4(0), ivec4(0)));                          // 78
	}
	return vec2(light, dark);
}

// The trade mark: a paw.
float paw(vec2 p, float aa) {
	float d = length(p * vec2(0.86, 1.05) - vec2(0.0, 1.4)) - 2.7;
	d = min(d, length(vec2(abs(p.x) - 1.5, p.y + 3.6) * vec2(1.35, 1.0)) - 1.35);
	d = min(d, length(vec2(abs(p.x) - 3.9, p.y + 1.6) * vec2(1.35, 1.0)) - 1.25);
	return pk_ink(d, aa);
}

vec3 label(vec2 p, float r, float aa, vec2 q, out float shiny) {
	vec3 c = paper;
	c = mix(c, ink, pk_ink(max(abs(p.y) - 6.6, r - 44.6), aa));                    // a band across, for the numbers
	c = mix(c, second, pk_ink(abs(r - 44.6) - 0.42, aa));
	c = mix(c, ink, pk_ink(abs(r - 46.6) - 0.28, aa));
	// Three stepped wings on either side of the trademark. The same stamp and
	// catalogue numbering tie all three differently coloured pressings together.
	float detail = 1.0 - smoothstep(0.42, 1.3, aa);
	vec2 wing = vec2(abs(p.x), p.y + 12.5);
	float bar = clamp(floor(wing.y / 2.2 + 0.5), -1.0, 1.0);
	float stripe = max(abs(wing.y - bar * 2.2) - 0.46, max(18.0 - wing.x, wing.x - 33.0 + 3.2 * bar));
	c = mix(c, ink, pk_ink(stripe, aa) * detail);
	vec2 arc = vec2(40.5 * atan(p.x, p.y), r - 40.5);
	float cat = pk_type(arc, 0.53, aa, 7, ivec4(3, 1, 20, 0), ivec4(27, 27, 28 + number, 0), ivec4(0));
	float diamond = abs(abs(arc.x) - 12.0) + abs(arc.y) - 1.1;
	float rule = max(abs(arc.y) - 0.20, abs(abs(arc.x) - 20.0) - 5.3);
	c = mix(c, ink, max(cat, pk_ink(min(diamond, rule), aa) * detail));
	c = mix(c, paper, pk_ink(r - 16.4, aa));
	c = mix(c, second, pk_ink(abs(r - 16.4) - 0.36, aa));
	c = mix(c, ink, pk_ink(abs(r - 15.4) - 0.17, aa) * detail);
	vec2 w = words(p, aa);
	c = mix(c, ink, max(w.x, 0.0));
	c = mix(c, second, w.y);
	c = mix(c, ink, paw(p - vec2(0.0, -9.6), aa));
	// forty years: worn by fingers around the hole, one ring of a cup, foxed, faded to one side
	vec4 far = texture(close_map, q / 1.9), near = texture(close_map, q / 0.31);
	float worn = smoothstep(12.0, 3.0, r + 5.0 * (far.g - 0.5)) * 0.75;
	c = mix(c, vec3(0.60, 0.50, 0.38), worn * smoothstep(0.35, 0.62, near.r));
	float torn = max(r - 49.75, 4.25 - r) + (near.g - 0.5) * 1.6;
	c = mix(c, vec3(0.54, 0.43, 0.31), pk_ink(-torn, aa) * 0.72);
	c *= 0.52 + 0.48 * smoothstep(3.65, 5.1, r);
	c *= 1.0 - 0.16 * pk_ink(abs(r - 37.0) - 0.38, aa) * detail;
	float cup = abs(length(p - vec2(13.0, 21.0)) - 17.5 + 1.2 * (far.r - 0.5));
	c *= 1.0 - 0.34 * smoothstep(1.3, 0.2, cup) * smoothstep(0.30, 0.55, far.a);
	c *= mix(vec3(0.80, 0.74, 0.64), vec3(1.05), smoothstep(0.25, 0.62, far.g));
	c *= mix(0.86, 1.10, near.r);
	shiny = 0.16 * (1.0 - worn);
	return c * 0.80;
}

vec3 spectrum(float nm) {
	vec3 x = (vec3(nm) - vec3(612.0, 541.0, 452.0)) / vec3(48.0, 42.0, 34.0);
	return exp(-x * x);
}

// Light that has taken a longer way by u from one groove to the next: some colours meet again, some do not.
vec3 split(float u) {
	float way = abs(u) * 1750.0;
	return spectrum(way) + 0.8 * spectrum(way * 0.5) + 0.5 * spectrum(way * 0.3333);
}

void fragment() {
	vec2 q = place.xz;
	float r = length(q);
	float mm = r / radius * 150.0;
	vec2 dir = q / max(r, 0.001);
	bool top = abs(up.y) > 0.3;          // the other side is cut too
	vec3 out_ = normalize(mat3(VIEW_MATRIX * MODEL_MATRIX) * vec3(dir.x, 0.0, dir.y));
	across = out_;
	float aa = max(0.03, 0.55 * length(fwidth(q)) / radius * 150.0);
	vec4 fine = texture(close_map, q / 0.29), mid = texture(close_map, q / 1.35 + 0.37), wide = texture(close_map, q / 6.3 + 0.11);
	vec3 n = NORMAL;
	float cut = top ? smoothstep(50.6, 50.9, mm) * smoothstep(147.4, 147.0, mm) : 0.0;
	// the quiet bands between the songs, and the empty one before the label
	float rest = smoothstep(1.1, 0.9, abs(mm - 73.0)) + smoothstep(1.1, 0.9, abs(mm - 91.5)) + smoothstep(1.1, 0.9, abs(mm - 104.0)) + smoothstep(1.1, 0.9, abs(mm - 127.0)) + smoothstep(58.0, 57.6, mm);
	rest = clamp(rest, 0.0, 1.0);
	// loud and quiet passages, seen from afar as rings of another gray
	float loud = 0.5 + 0.22 * sin(mm * 1.9 + 2.0 * sin(mm * 0.53)) + 0.17 * sin(mm * 5.1 + 1.7 * sin(mm * 1.3)) + 0.11 * (hash(floor(mm * 3.0)) - 0.5);
	// the grooves themselves: 4 mm apart down here. They go before the picture could flicker
	float turn = atan(q.y, q.x);
	float row = r / 0.0042 + turn / TAU;
	float seen = 1.0 - smoothstep(0.16, 0.42, fwidth(r) / 0.0042);
	float wave = sin(row * TAU + 0.8 * loud * sin(turn * 420.0 + row * 3.0));
	groove = cut * (1.0 - 0.8 * rest);
	n = normalize(n + out_ * wave * 0.42 * seen * groove);
	float shiny = 0.0;
	vec3 a = vec3(0.0085, 0.0088, 0.0105) * mix(0.75, 1.45, loud * groove);
	a *= mix(1.0, 0.62 + 0.38 * wave, seen * groove);
	float rough = mix(0.16, 0.23, groove);
	float spec = 0.55;
	// A widely spaced spiral from the last song into the locked groove.
	// Filter by its radial footprint so it fades cleanly in grazing views.
	if (top && mm > 50.5 && mm < 58.0) {
		float pitch = 2.2;
		float run = (fract((mm - 51.4) / pitch + turn / TAU + 0.5) - 0.5) * pitch;
		float v = mm - 51.4;
		if (v > 0.0 && abs(run) < abs(v)) v = run;
		float readable = 1.0 - smoothstep(0.10, 0.65, aa);
		float line = pk_ink(abs(v) - 0.13, aa) * readable;
		n = normalize(n - out_ * v * 2.7 * line);
		a += vec3(0.031, 0.027, 0.022) * line;
		rough += 0.13 * line;
	}
	if (top && mm < 49.6) {
		a = label(vec2(q.x, q.y) / radius * 150.0, mm, aa, q, shiny);
		rough = mix(0.80, 0.52, shiny * 4.0);
		spec = 0.25;
		groove = 0.0;
	}
	// scratches: long shallow bows, and one deep one
	float hurt = 0.0;
	for (int i = 0; i < 5; i++) {
		float f = float(i + number * 7);
		vec2 c = vec2(cos(f * 2.4), sin(f * 2.4)) * radius * (0.45 + 0.5 * hash(f));
		float bow = abs(length(q - c) - radius * (0.25 + 0.5 * hash(f + 9.0)));
		float part = smoothstep(0.55, 0.75, sin(atan(q.y - c.y, q.x - c.x) * 1.5 + f * 1.7));
		hurt = max(hurt, smoothstep(0.004 + fwidth(r), 0.0, bow) * part * smoothstep(0.35, 0.6, mid.r));
	}
	hurt *= cut;
	a = mix(a, vec3(0.10), hurt * 0.7);
	rough = mix(rough, 0.45, hurt);
	// dust: a gray breath over everything, more at the rim and at the label, and lint in the grooves
	float lies = clamp(up.y, 0.0, 1.0);
	float breath = smoothstep(0.32, 0.78, wide.g * 0.55 + mid.r * 0.45) * 0.55 + 0.30 * smoothstep(9.0, 0.0, abs(mm - 52.0)) + 0.35 * smoothstep(138.0, 150.0, mm);
	float lint = smoothstep(0.66, 0.80, fine.r) * (0.35 + 0.65 * smoothstep(0.4, 0.7, mid.g));
	float dust = clamp(breath * 0.20 * mix(0.55, 1.45, fine.g) + lint * 0.30, 0.0, 0.8) * lies;
	a = mix(a, vec3(0.185, 0.160, 0.132), dust * (mm < 49.6 ? 0.5 : 1.0));
	rough = mix(rough, 0.85, dust * 0.7);
	groove *= 1.0 - dust * 0.7;
	if (mm < 3.6) {
		// The polished crown still shows fine lathe marks above the dark socket.
		float tool = sin(mm * 23.0) * (1.0 - smoothstep(0.04, 0.15, aa));
		a = vec3(0.56, 0.45, 0.29) * (0.36 + 0.64 * smoothstep(0.002, 0.024, place.y));
		METALLIC = 0.9;
		rough = 0.26 + 0.06 * tool + 0.10 * (fine.r - 0.5);
		spec = 0.55;
	}
	ALBEDO = a;
	ROUGHNESS = rough;
	SPECULAR = spec;
	NORMAL = n;
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mat3 back = mat3(INV_VIEW_MATRIX);
	vec3 wn = normalize(back * n), look = normalize(back * VERTEX), wo = back * out_;
	IRRADIANCE = vec4(cave_light(w, wn) * (1.0 - 0.25 * groove * seen), 1.0);
	vec3 mirror = cave_mirror(w, reflect(look, wn), rough);
	if (groove > 0.05) {
		// the hall in a fan of small mirrors that lean in and out
		vec3 fan = vec3(0.0);
		for (int i = 0; i < 6; i++) {
			float lean = (float(i) - 2.5) * 0.17;
			vec3 m = reflect(look, normalize(wn + wo * lean));
			m.y = abs(m.y);
			vec3 seen_there = cave_mirror(w, m, 0.22);
			fan += seen_there * (0.35 + 2.1 * split(lean * 0.95 + 0.12 * (loud - 0.5)));
		}
		mirror = mix(mirror, fan / 6.0, groove * 0.72);
	}
	RADIANCE = vec4(mirror, 1.0);
}

void light() {
	float lit = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR / PI;
	if (lit > 0.0) {
		vec3 h = normalize(LIGHT + VIEW);
		float nh = max(dot(NORMAL, h), 0.0);
		float gloss = 2.0 / (ROUGHNESS * ROUGHNESS * ROUGHNESS * ROUGHNESS + 0.0004) - 2.0;
		float fresnel = 0.04 + 0.96 * pow(1.0 - max(dot(VIEW, h), 0.0), 5.0);
		vec3 shine = vec3((gloss + 2.0) / 8.0 * pow(nh, min(gloss, 900.0)) * fresnel) * (1.0 - 0.75 * groove);
		if (groove > 0.01) {
			vec3 sum = LIGHT + VIEW;
			vec3 along = normalize(cross(across, NORMAL));
			float t = dot(sum, along), u = dot(sum, across);
			float line = exp(-t * t * 190.0) + 0.10 * exp(-t * t * 9.0);
			vec3 colours = 0.16 * exp(-u * u * 7.0) + 1.0 * split(u) * exp(-u * u * 0.7);
			shine += colours * line * groove * 0.80;
		}
		SPECULAR_LIGHT += shine * lit * ATTENUATION * LIGHT_COLOR;
	}
}
