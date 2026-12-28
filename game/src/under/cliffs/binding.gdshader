shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://shaders/house/package_ink.gdshaderinc"

// One surface for the entire library. Alpha carries a title and a volume
// number on the curved spine, a board size on a cover, or 255 on cut paper.
varying flat int stamp;
varying float face;

void vertex() {
	stamp = int(round(COLOR.a * 255.0));
	face = abs(NORMAL.y);
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

// ATLAS, BIRDS, MICE, WINTER, FISH, GARDENS, ORBITS, FABLES.
const ivec4 names[8] = {
	ivec4(1,20,12,1), ivec4(2,9,18,4), ivec4(13,9,3,5), ivec4(23,9,14,20),
	ivec4(6,9,19,8), ivec4(7,1,18,4), ivec4(15,18,2,9), ivec4(6,1,2,12)
};
const ivec4 ends[8] = {
	ivec4(19,0,0,5), ivec4(19,0,0,5), ivec4(0,0,0,4), ivec4(5,18,0,6),
	ivec4(0,0,0,4), ivec4(5,14,19,7), ivec4(20,19,0,6), ivec4(5,19,0,6)
};

float title(vec2 p, int id, float size, float aa) {
	return pk_type(p, size, aa, ends[id].w, names[id], ends[id], ivec4(0));
}

// A small compass rose, with a second set of points struck at 45 degrees.
float rose(vec2 p, float aa) {
	vec2 q = abs(p);
	float major = max(q.x, q.y) + 3.6 * min(q.x, q.y) - 0.82;
	float minor = (q.x + q.y + 4.2 * abs(q.x - q.y)) * 0.7071 - 0.62;
	return pk_ink(min(abs(length(q) - 0.95) - 0.044, min(major, minor)), aa);
}

// The bindery kept a separate little die for each natural history set.
// A mark on the spine and its larger impression on the board match.
float book_die(vec2 p, int id, float aa) {
	if (max(abs(p.x), abs(p.y)) > 1.0 + aa) return 0.0;
	float ring = abs(length(p) - 0.95) - 0.043;
	float motif;
	if (id == 4) {
		vec2 q = p - vec2(0.12, 0.0);
		float body = length(q * vec2(0.50, 1.0)) - 0.295;
		float tail = max(abs(p.y) + 0.76 * (p.x + 0.34), -0.69 - p.x);
		float eye = length(p - vec2(0.45, 0.07)) - 0.069;
		float gill = abs(length(p - vec2(0.61, 0.0)) - 0.392) - 0.035;
		motif = min(tail, max(body, -min(eye, gill)));
	} else if (id == 5) {
		vec2 q = vec2(p.x + p.y, p.y - p.x) * 0.7071;
		float leaf = length(vec2(q.x - 0.09, abs(q.y) + 0.49)) - 0.83;
		float stem = pk_line(q, vec2(-0.76, 0.0), vec2(0.55, 0.0)) - 0.043;
		float vein = pk_line(vec2(q.x, abs(q.y)), vec2(-0.19, 0.0), vec2(0.05, 0.31)) - 0.034;
		motif = min(abs(leaf) - 0.053, min(stem, vein));
	} else if (id == 1) {
		vec2 q = vec2(abs(p.x), p.y);
		motif = max(length(q - vec2(0.46, -0.31)) - 0.54, 0.52 - length(q - vec2(0.58, -0.45)));
		motif = max(motif, length(p) - 0.78);
	} else {
		return rose(p, aa);
	}
	return pk_ink(min(ring, motif), aa);
}

float spine(inout vec3 base, vec2 uv, int id, int volume) {
	// A linear measure across the centre of the rounded spine.
	vec2 p = vec2(uv.x - 0.5, -cos(PI * uv.y) * 0.109);
	float aa = max(0.0001, 0.43 * length(fwidth(p)));
	int style = id % 4;
	float band = abs(p.x);
	float rule = abs(band - 0.424) - 0.004;
	if (style != 1) rule = min(rule, abs(band - 0.399) - 0.002);
	float shift = style == 1 ? 0.109 : (style == 2 ? 0.078 : 0.031);
	vec2 label = p + vec2(shift, 0.0);
	float key = pk_rect(label, vec2(style == 2 ? 0.16 : 0.238, 0.064), 0.013);
	float leather = pk_ink(key - 0.012, aa);
	float pale = smoothstep(0.075, 0.18, base.g);
	if (id == 5) base = mix(base, vec3(0.012, 0.046, 0.030), 0.88 * leather);
	else if (style == 1) leather *= 0.50 + 0.50 * pale;
	base *= 1.0 - 0.55 * pale * leather;
	base *= (1.0 - 0.53 * leather) * (1.0 - 0.32 * smoothstep(0.072, 0.11, abs(p.y)));
	base *= 1.0 + 0.21 * pk_ink(abs(band - 0.412) - 0.013, aa);
	if (style != 3) rule = min(rule, abs(key) - 0.0021);
	if (style == 3) rule = min(rule, abs(abs(label.x) - 0.246) - 0.003);
	float marks = pk_ink(rule, aa);
	marks = max(marks, title(label, id, style == 3 ? 0.012 : 0.01, aa));
	if (style == 0) marks = max(marks, book_die((p + vec2(0.349, 0.0)) / 0.035, id, aa / 0.035));
	if (style == 1 || style == 2) {
		vec2 die = (p - vec2(style == 1 ? 0.203 : 0.165, 0.0)) / 0.048;
		if (id == 5) base = mix(base, vec3(0.014, 0.041, 0.030), pk_ink(length(die) - 1.09, aa / 0.048));
		marks = max(marks, book_die(die, id, aa / 0.048));
	}
	vec2 foot = p - vec2(0.317, 0.0);
	if (volume > 0) {
		// The hand-pasted tabs are slightly askew, numbers and all.
		float skew = fract(0.618 * float(volume) + 0.21 * float(id)) - 0.5;
		foot += vec2(skew * 0.012, 0.0) + vec2(-foot.y, foot.x) * (skew * 0.113);
		float tab = pk_ink(pk_rect(foot, vec2(0.049, 0.062), 0.006), aa);
		float digits = pk_type(vec2(-foot.y, foot.x), 0.011, aa, 2, ivec4(27 + volume / 10, 27 + volume % 10, 0, 0), ivec4(0), ivec4(0));
		vec3 paper = vec3(0.51, 0.36, 0.19) * (1.0 + 0.15 * skew);
		base = mix(base, mix(paper, vec3(0.035, 0.018, 0.011), digits), tab);
	} else if (style == 0 || style == 3) {
		marks = max(marks, book_die(foot / 0.052, id, aa / 0.052));
	}
	return marks;
}

float cover(inout vec3 base, vec2 p, int id, int form) {
	vec2 half_size = form == 3 ? vec2(1.8, 0.36) : vec2(0.875, 0.975) - vec2(0.06, 0.08) * float(form);
	float aa = max(0.0001, 0.43 * length(fwidth(p)));
	float joint = abs(p.x + half_size.x - 0.065);
	base *= 1.0 - 0.38 * pk_ink(joint - 0.012, aa + 0.01);
	vec2 q = p - vec2(0.036, 0.0);
	vec2 bounds = half_size - vec2(0.11, 0.074);
	float frame = pk_rect(q, bounds, 0.018);
	float line = min(abs(frame) - 0.006, abs(frame + 0.024) - 0.003);
	vec2 corner = abs(q) - bounds + 0.068;
	float marks = pk_ink(min(line, dot(abs(corner), vec2(1.0)) - 0.027), aa);
	if (form == 3) {
		marks = max(marks, title(q, id, 0.044, aa));
		marks = max(marks, book_die(vec2(abs(q.x) - 1.09, q.y) / 0.146, id, aa / 0.146));
	} else {
		marks = max(marks, title(q + vec2(0.0, 0.37), id, 0.03, aa));
		marks = max(marks, book_die((q - vec2(0.0, 0.124)) / 0.227, id, aa / 0.227));
	}
	return marks;
}

void fragment() {
	vec3 base = COLOR.rgb;
	float foil = 0.0;
	if (stamp == 255) {
		// Folded sections and single leaves disappear at different distances.
		float v = UV.y + 0.00068 * sin(11.0 * UV.x + 160.0 * UV.y);
		float aa = max(0.00001, 0.49 * fwidth(v));
		float page = fract(sin(floor(v * 360.0) * 17.7) * 735.4);
		float seam = abs(mod(v, 0.023) - 0.0115);
		base *= 0.94 + (page - 0.5) * 0.39 * (1.0 - smoothstep(0.0005, 0.002, aa));
		base *= 1.0 - 0.34 * pk_ink(seam - 0.0012, aa) * (1.0 - smoothstep(0.002, 0.009, aa));
	} else {
		int id = stamp % 8;
		if (stamp < 128) foil = spine(base, UV, id, stamp / 8);
		else foil = cover(base, UV, id, (stamp - 128) / 8) * smoothstep(0.82, 0.98, face);
		vec3 metal = id % 3 == 2 ? vec3(0.57, 0.408, 0.258) : vec3(0.64, 0.36, 0.105);
		base = mix(base, metal, foil);
	}
	ALBEDO = base;
	ROUGHNESS = mix(0.82, 0.36, foil);
	METALLIC = 0.52 * foil;
	SPECULAR = 0.35;
}
