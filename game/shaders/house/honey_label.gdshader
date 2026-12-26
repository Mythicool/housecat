shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"

// A small cream paper band printed in dark green and two warm inks.
// Measured along the jar in mm, including the curved edges of the label.
float mark(float d, float aa) {
	return 1.0 - smoothstep(-aa, aa, d);
}

float stroke(vec2 p, vec2 a, vec2 b, float width) {
	vec2 ab = b - a;
	vec2 q = p - a;
	return length(q - ab * clamp(dot(q, ab) / dot(ab, ab), 0.0, 1.0)) - width;
}

float oval(vec2 p, vec2 r) {
	return (length(p / r) - 1.0) * min(r.x, r.y);
}

float nameplate(vec2 p) {
	int id = int(clamp(floor(p.x / 9.6 + 2.5), 0.0, 4.0));
	p.x -= 9.6 * (float(id) - 2.0);
	vec2 q = abs(p);
	float upright = max(abs(q.x - 2.84) - 0.86, q.y - 5.05);
	if (id == 0) return min(upright, max(q.x - 2.9, q.y - 0.68));
	if (id == 1) return abs(oval(p, vec2(3.39, 4.53))) - 0.82;
	if (id == 2) return min(upright, stroke(p, vec2(-2.81, -4.36), vec2(2.81, 4.36), 0.7));
	if (id == 3) {
		float back = max(abs(p.x + 2.65) - 0.85, q.y - 5.05);
		float bars = max(q.x - 3.5, abs(q.y - 4.34) - 0.71);
		return min(back, min(bars, max(q.x - 2.62, q.y - 0.65)));
	}
	float arms = stroke(vec2(q.x, p.y), vec2(3.19, -4.59), vec2(0.0, 0.38), 0.85);
	return min(arms, max(q.x - 0.86, abs(p.y - 2.53) - 2.52));
}

vec3 badge(vec2 p, float aa) {
	vec3 cream = vec3(0.96, 0.816, 0.52);
	vec3 green = vec3(0.016, 0.069, 0.058);
	vec3 gold = vec3(0.92, 0.409, 0.021);
	vec3 umber = vec3(0.17, 0.062, 0.011);
	vec2 q = abs(p);
	vec2 rim = q - vec2(32.0, 15.4);
	float edge = length(max(rim, vec2(0.0))) + min(max(rim.x, rim.y), 0.0);
	vec3 c = mix(cream, green, mark(3.98 - edge, aa));
	c = mix(c, umber, mark(abs(edge - 2.17) - 0.20, aa));
	c = mix(c, gold, mark(abs(edge - 1.23) - 0.28, aa));

	// Paired leaf sprigs on either side of a little striped bee.
	vec2 b = vec2(q.x, p.y + 9.3);
	vec2 wing = b - vec2(4.06, -0.45);
	wing = mat2(vec2(0.84, 0.54), vec2(-0.54, 0.84)) * wing;
	float wing_d = oval(wing, vec2(3.24, 1.73));
	c = mix(c, vec3(1.0, 0.97, 0.81), mark(wing_d, aa));
	c = mix(c, green, mark(abs(wing_d) - 0.25, aa));
	float abdomen = oval(b - vec2(0.0, 1.19), vec2(2.27, 3.43));
	c = mix(c, green, mark(abdomen - 0.22, aa));
	float bands = min(abs(b.y - 0.25), abs(b.y - 2.44)) - 0.58;
	c = mix(c, gold, mark(max(abdomen + 0.22, bands), aa));
	float head = length(b - vec2(0.0, -2.72)) - 1.69;
	float antenna = stroke(b, vec2(0.6, -3.7), vec2(1.97, -5.39), 0.22);
	c = mix(c, green, mark(min(head, antenna), aa));
	vec2 sprig = vec2(q.x, p.y);
	float stem = stroke(sprig, vec2(11.2, -8.5), vec2(24.7, -10.1), 0.22);
	vec2 leaf = sprig - vec2(14.8 + 4.06 * clamp(round((q.x - 14.8) / 4.06), 0.0, 2.0), -8.9 - (q.x - 14.8) * 0.115);
	leaf.y = abs(leaf.y) - 1.53;
	float leaves = oval(vec2(leaf.x, leaf.y - leaf.x * 0.61), vec2(1.77, 0.96));
	c = mix(c, green, mark(min(leaves, stem), aa));
	float blossom = length(vec2(q.x - 26.7, p.y + 10.47)) - 1.71;
	c = mix(c, gold, mark(blossom, aa));
	c = mix(c, umber, mark(blossom + 1.13, aa));

	c = mix(c, green, mark(nameplate(p - vec2(0.0, 4.2)), aa));
	float line = stroke(vec2(q.x, p.y), vec2(4.1, 13.3), vec2(22.4, 13.3), 0.26);
	c = mix(c, umber, mark(line, aa));
	float drop = length(vec2(p.x, p.y - 13.67)) - 1.51;
	c = mix(c, gold, mark(min(drop, max(1.8 * q.x - p.y + 10.6, p.y - 13.9)), aa));
	return c;
}

void fragment() {
	vec2 paper = (UV - 0.5) * vec2(75.4, 42.0);
	float aa = max(0.05, 0.53 * max(fwidth(paper.x), fwidth(paper.y)));
	ALBEDO = badge(paper, aa);
	ROUGHNESS = 0.80;
	SPECULAR = 0.16;
	vec3 flat_n = NORMAL;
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
