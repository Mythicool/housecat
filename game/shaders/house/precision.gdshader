shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

uniform int product = 0;

// Thin markings on enamel and lacquer. Each round dial occupies a unit
// square, with twelve o'clock at the centre of the upper edge.
float figures(vec2 p, int value, float size, float aa) {
	int a = value / 100;
	int b = (value / 10) % 10;
	int c = value % 10;
	ivec4 digits = ivec4(27 + a, 27 + b, value == 10 ? 15 : 27 + c, 0);
	int n = a > 0 ? 3 : (b > 0 ? 2 : 1);
	return pk_type(p, size, aa, n, n == 3 ? digits : (n == 2 ? digits.yzww : digits.zwww), ivec4(0), ivec4(0));
}

vec3 enamel(vec2 p, float aa) {
	float a = atan(p.x + 0.000001, -p.y);
	float r = length(p);
	float sector = round(a * 12.0 / TAU);
	float phi = sector * TAU / 12.0;
	vec2 axis = vec2(sin(phi), -cos(phi));
	int h = int(sector) + (sector <= 0.0 ? 12 : 0);
	vec3 ink = vec3(0.013, 0.024, 0.028);
	vec3 red = vec3(0.42, 0.028, 0.018);
	vec3 face = vec3(0.826, 0.753, 0.602) * (1.0 - smoothstep(0.42, 0.513, r) * 0.36);
	float m = round(a * 60.0 / TAU);
	bool hour = abs(m - 5.0 * sector) < 0.1;
	float alpha = m * TAU / 60.0;
	float dist = abs(dot(p, vec2(cos(alpha), sin(alpha))));
	float ticks = max(dist - (hour ? 0.0082 : 0.0038), max((hour ? 0.393 : 0.422) - r, r - 0.459));
	float line = min(abs(r - 0.463) - 0.0034, abs(r - 0.385) - 0.0021);
	face = mix(face, ink, pk_ink(min(ticks, line), aa));
	float number = figures(p - axis * 0.305, h, 0.0153, aa);
	face = mix(face, h == 12 ? red : ink, number);
	float print = pk_type(p + vec2(0.0, 0.159), 0.007, aa, 5, // FINCH
			ivec4(6, 9, 14, 3), ivec4(8, 0, 0, 0), ivec4(0));
	float dot12 = pk_ink(length(p - vec2(0.0, -0.199)) - 0.011, aa);
	face = mix(face, ink, print);
	return mix(face, red, dot12);
}

vec3 metronome(vec2 p, float aa) {
	vec3 paper = vec3(0.94, 0.824, 0.588);
	vec3 ink = vec3(0.022, 0.018, 0.014);
	vec3 red = vec3(0.53, 0.091, 0.025);
	float rim = pk_rect(p, vec2(18.72, 65.2), 1.51);
	paper = mix(paper, red, pk_ink(abs(rim) - 0.42, aa));
	float rail = abs(abs(p.x) - 1.8) - 0.22;
	float row = clamp(round((p.y + 56.0) / 8.0), 0.0, 14.0);
	float v = p.y + 56.0 - row * 8.0;
	const int beats[15] = {40, 44, 50, 56, 60, 66, 72, 80, 88, 100, 112, 126, 144, 168, 208};
	int bpm = beats[int(row)];
	float ticks = pk_rect(vec2(p.x + 1.0, v), vec2(6.1, 0.34), 0.18);
	float halves = pk_rect(vec2(p.x, abs(v) - 4.0), vec2(3.85, 0.22), 0.18);
	paper = mix(paper, ink, pk_ink(min(rail, min(ticks, halves)), aa) * step(abs(p.y), 60.1));
	float n = figures(vec2(p.x - 11.1, v), bpm, 0.72, aa);
	paper = mix(paper, bpm == 60 || bpm == 100 ? red : ink, n);
	float stud = abs(length(vec2(p.x + 12.2, v)) - 1.23) - 0.42;
	return mix(paper, red, pk_ink(stud, aa) * (mod(row, 3.0) == 1.0 ? 1.0 : 0.0));
}

vec3 optical_glass(vec2 p, float aa, vec3 view) {
	vec2 iris = p + 0.053 * view.xy;
	float radius = length(iris);
	float angle = atan(iris.y, iris.x + 0.00001);
	float blades = angle / TAU * 8.0 + 0.32;
	float k = (fract(blades + 0.5) - 0.5) * TAU / 8.0;
	float octagon = radius * cos(k);
	float line = fract(blades + radius * 3.8);
	vec3 c = vec3(0.008, 0.013, 0.024) + vec3(0.017, 0.029, 0.035) * line;
	c *= 1.0 - pk_ink(octagon - 0.148, aa) * 0.925;
	c += vec3(0.035, 0.096, 0.104) * pk_ink(abs(radius - 0.338) - 0.008, aa);
	c += vec3(0.038, 0.022, 0.084) * exp(-abs(length(p) - 0.39) * 22.0);
	vec2 h = p - vec2(-0.163, -0.142) + view.xy * 0.12;
	float reflection = pk_rect(h, vec2(0.079, 0.098), 0.026);
	float frame = 1.0 - pk_ink(min(abs(h.x), abs(h.y + 0.024)) - 0.006, aa + 0.002);
	c += vec3(0.140, 0.26, 0.29) * pk_ink(reflection, aa + 0.012) * (0.32 + 0.68 * frame);
	c += vec3(0.26, 0.096, 0.055) * pk_ink(length(p + 0.13 * view.xy - vec2(0.21, 0.16)) - 0.043, aa + 0.014);
	return c * (1.0 - smoothstep(0.39, 0.50, length(p)) * 0.84);
}

vec3 inscription(vec2 p, float aa) {
	float a = atan(p.x + 0.000001, -p.y);
	float r = length(p);
	vec2 t = vec2(a * 0.443, 0.443 - r);
	vec2 b = vec2(atan(p.x + 0.000001, p.y) * 0.443, r - 0.443);
	float legend = pk_type(t, 0.009, aa, 12, // LARK OPTICAL
			ivec4(12, 1, 18, 11), ivec4(0, 15, 16, 20), ivec4(9, 3, 1, 12));
	float focal = pk_type(b, 0.009, aa, 10, // 2.8  45 MM
			ivec4(29, 37, 35, 0), ivec4(0, 31, 32, 0), ivec4(13, 13, 0, 0));
	float bead = pk_ink(length(vec2(abs(p.x) - 0.446, p.y)) - 0.017, aa);
	vec3 black = vec3(0.015, 0.016, 0.019);
	vec3 plate = mix(black, vec3(0.81, 0.705, 0.508), max(legend, focal));
	return mix(plate, vec3(0.78, 0.073, 0.027), bead);
}

void fragment() {
	vec3 flat_n = NORMAL;
	vec2 p = UV - 0.5;
	float aa = max(0.00022, 0.49 * length(fwidth(p)));
	vec3 c;
	if (product == 0) c = enamel(p, aa);
	else if (product == 1) c = metronome(p * vec2(41.0, 134.0), 0.48 * length(fwidth(p) * vec2(41.0, 134.0)));
	else if (product == 2) c = optical_glass(p, aa, VIEW);
	else c = inscription(p, aa);
	ALBEDO = c;
	ROUGHNESS = product == 2 ? 0.18 : (product == 3 ? 0.44 : 0.66);
	METALLIC = product == 3 ? 0.33 : 0.0;
	SPECULAR = product == 2 ? 0.48 : (product == 0 ? 0.135 : 0.26);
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
