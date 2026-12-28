shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

// All of a book, including the page block, uses this one material.
// UV is in millimetres. The alpha channel identifies the bound parts.
uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave : filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec4 upper_line;
uniform ivec4 lower_line;
uniform int motif = 0;
uniform int volume = 0;
uniform vec3 extent = vec3(140.0, 24.0, 210.0);
varying flat int part;

void vertex() {
	part = int(round(COLOR.a * 10.0));
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

float type_line(vec2 p, float size, float aa, ivec4 line) {
	float left = 2.5 * float(line.w);
	int i = int(floor((p.x / size + left) / 5.0));
	if (i < 0 || i >= line.w || abs(p.y) > 3.6 * size) return 0.0;
	int glyph = (line[i / 5] >> ((i % 5) * 6)) & 63;
	p.x -= (5.0 * float(i) + 2.5 - left) * size;
	return pk_type(p, size, aa, 1, ivec4(glyph, 0, 0, 0), ivec4(0), ivec4(0));
}

float issue(vec2 p, float size, float aa) {
	return pk_type(p, size, aa, 2, ivec4(27 + volume / 10, 27 + volume % 10, 0, 0), ivec4(0), ivec4(0));
}

float keyline(vec2 p, vec2 size, float radius, float width, float aa) {
	return pk_ink(abs(pk_rect(p, size, radius)) - width, aa);
}

float binder_noise(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// A book laid flat reads left to right. The same line runs down an
// upright spine. Both words are cut from the same die as the cover.
vec4 spine_art(vec2 p, vec2 half_size, vec3 base, vec3 gold, float aa) {
	float dist = half_size.x - abs(p.x);
	float rule = min(abs(dist - 5.8) - 0.54, abs(dist - 8.0) - 0.24);
	float marks = pk_ink(rule, aa);
	float end = 0.70 * half_size.x;
	float room = end * 1.88;
	float count = float(upper_line.w + lower_line.w + (lower_line.w > 0 ? 1 : 0));
	float size = min(half_size.y * 0.185, room / (5.0 * count));
	float split = lower_line.w == 0 ? room : (float(upper_line.w - lower_line.w) * 2.5 * size);
	bool right = p.x > split;
	float shift = right ? float(upper_line.w + 1) : (lower_line.w == 0 ? 0.0 : -float(lower_line.w + 1));
	vec2 q = p - vec2(shift * 2.5 * size, 0.0);
	marks = max(marks, type_line(q, size, aa, right ? lower_line : upper_line));
	vec2 foot = vec2(p.x - 0.81 * half_size.x, p.y);
	float lozenge = abs(dot(abs(foot), vec2(0.78, 1.0)) - 2.22);
	if (volume > 0) {
		float tab = pk_ink(pk_rect(foot, vec2(8.5, half_size.y * 0.76), 1.28), aa);
		base = mix(base, vec3(0.81, 0.717, 0.52), tab);
		vec2 id = vec2(-foot.y, foot.x);
		base = mix(base, vec3(0.035, 0.048, 0.057), issue(id, 1.98, aa));
	} else {
		marks = max(marks, pk_ink(min(lozenge - 0.38, length(foot) - 0.73), aa));
	}
	vec2 head = vec2(p.x + 0.81 * half_size.x, p.y);
	head.x = abs(head.x);
	float fleuron = min(pk_line(head, vec2(0.0, -2.9), vec2(2.27, 0.0)), pk_line(head, vec2(0.0, 2.9), vec2(2.27, 0.0)));
	marks = max(marks, pk_ink(fleuron - 0.39, aa));
	base *= 1.0 - 0.19 * smoothstep(0.66, 1.0, abs(p.y) / half_size.y);
	return vec4(mix(base, gold, marks), marks);
}

// The small roundels are made with coloured blocks and a foil overprint.
// Coordinates are local to a 60 mm diameter stamp.
vec3 stamp(vec2 p, vec3 navy, vec3 warm, vec3 paper, float aa) {
	vec3 ink = navy;
	if (motif == 0) {
		// A robin on a bare twig. The red breast, wing and bill use separate inks.
		float branch = min(pk_line(p, vec2(-28.0, 21.0), vec2(30.0, 9.0)),
			pk_line(p, vec2(17.0, 11.9), vec2(26.0, 3.1)));
		branch = min(branch, pk_line(p, vec2(-4.0, 8.0), vec2(-3.0, 15.6)));
		branch = min(branch, pk_line(p, vec2(2.0, 8.0), vec2(4.0, 13.6)));
		ink = mix(paper, navy, pk_ink(branch - 0.79, aa));
		float beak = max(abs(p.y + 9.3) - 0.34 * (20.1 - p.x), 11.5 - p.x);
		float bird = min(length(p + vec2(0.9, 0.4)) - 11.9, length(p - vec2(6.11, -9.0)) - 8.17);
		float tail = pk_line(p, vec2(-21.0, 6.4), vec2(-8.0, 1.0)) - 2.14;
		ink = mix(ink, navy, pk_ink(min(beak, min(bird, tail)), aa));
		float breast = max(bird + 0.35, length(p - vec2(8.3, 1.3)) - 10.7);
		ink = mix(ink, vec3(0.75, 0.126, 0.046), pk_ink(breast, aa));
		vec2 wing = p + vec2(6.0, 1.4);
		wing.y += 0.34 * wing.x;
		ink = mix(ink, warm, pk_ink(length(wing * vec2(0.59, 1.0)) - 4.12, aa));
		float berries = min(length(p - vec2(25.1, 3.4)), length(p - vec2(19.2, 2.5)));
		ink = mix(ink, warm, pk_ink(berries - 2.3, aa));
		ink = mix(ink, paper, pk_ink(length(p - vec2(8.33, -10.5)) - 1.12, aa));
	} else if (motif == 2 || motif == 3) {
		// A pressed fern or an envelope with a seal.
		if (motif == 2) {
			ink = pk_sprig(navy, p * 0.71 + vec2(0.0, 0.35), paper, warm, aa * 0.71);
			vec2 side = vec2(abs(p.x) - 19.0, p.y);
			ink = mix(ink, warm, pk_ink(dot(abs(side), vec2(1.3, 0.69)) - 2.2, aa));
		} else {
			float letter = pk_rect(p, vec2(18.4, 12.6), 0.7);
			ink = mix(ink, paper, pk_ink(letter, aa));
			vec2 q = vec2(abs(p.x), p.y);
			float fold = min(pk_line(q, vec2(0.0, 2.9), vec2(18.3, -11.8)), pk_line(q, vec2(3.1, 0.7), vec2(18.2, 12.5)));
			ink = mix(ink, navy, pk_ink(fold - 0.74, aa));
			ink = mix(ink, vec3(0.63, 0.079, 0.025), pk_ink(length(p - vec2(0.0, 2.0)) - 3.62, aa));
		}
	} else if (motif == 5) {
		ink = mix(paper, warm, pk_ink(abs(length(p) - 18.8) - 0.82, aa));
		vec2 d = abs(p);
		float needle = max(d.x, d.y) + 3.1 * min(d.x, d.y) - 24.0;
		float star = dot(abs(vec2(d.x + d.y, d.y - d.x)), vec2(0.71, 2.13)) - 15.0;
		ink = mix(ink, warm, pk_ink(star, aa));
		ink = mix(ink, p.x * p.y < 0.0 ? navy : vec3(0.64, 0.103, 0.055), pk_ink(needle, aa));
		ink = mix(ink, paper, pk_ink(length(p) - 2.8, aa));
	} else if (motif >= 9) {
		// Two related coastal editions. A sloop in daylight and a
		// striped harbour light after dusk, cut from the same plates.
		vec3 sea = vec3(0.048, 0.238, 0.27);
		vec3 red = vec3(0.68, 0.087, 0.034);
		ink = motif == 9 ? vec3(0.29, 0.565, 0.594) : navy;
		ink = mix(ink, warm, pk_ink(length(p + vec2(13.0, 13.4)) - 5.05, aa));
		float wave = p.y + 0.88 * sin(p.x * 0.46);
		ink = mix(ink, sea, pk_ink(6.44 - wave, aa));
		float foam = max(abs(mod(wave, 5.48) - 2.74) - 0.54, 6.4 - wave);
		ink = mix(ink, paper, 0.66 * pk_ink(foam, aa));
		if (motif == 9) {
			float mast = pk_line(p, vec2(0.0, -19.5), vec2(0.0, 9.3));
			float sail = max(max(1.2 - p.x, p.x - 0.59 * (p.y + 18.8)), p.y - 5.45);
			float jib = max(max(p.x + 1.36, -p.x - 0.68 * (p.y + 12.9)), p.y - 5.45);
			ink = mix(ink, paper, pk_ink(sail, aa));
			ink = mix(ink, red, pk_ink(jib, aa));
			float hull = max(abs(p.x) + 0.93 * (p.y - 8.1) - 18.0, abs(p.y - 10.9) - 2.89);
			ink = mix(ink, navy, pk_ink(min(hull, mast - 0.57), aa));
		} else {
			vec2 q = p - vec2(6.5, 0.0);
			float beam = max(q.x, abs(q.y + 9.9) + q.x * 0.22 - 1.21);
			ink = mix(ink, warm, 0.68 * pk_ink(beam, aa));
			float tower = max(abs(q.x) - 4.6 - 0.122 * q.y, abs(q.y - 1.2) - 9.1);
			float roof = max(0.89 * abs(q.x) - q.y - 18.0, q.y + 13.0);
			ink = mix(ink, paper, pk_ink(tower, aa));
			ink = mix(ink, red, pk_ink(min(roof, max(tower, abs(q.y) - 2.73)), aa));
			ink = mix(ink, warm, pk_ink(pk_rect(q + vec2(0.0, 10.4), vec2(3.52, 1.96), 0.4), aa));
			float quay = max(5.0 - q.y - 0.24 * q.x, q.y - 14.0);
			ink = mix(ink, navy, pk_ink(quay, aa));
		}
	} else {
		// Ochre sky, two mountain plates, then snow with a foreground
		// silhouette. The same landscape goes behind the cottage.
		float sun = length(p - vec2(9.3, -12.0)) - 6.2;
		ink = mix(vec3(0.16, 0.32, 0.36), paper, pk_ink(sun, aa));
		float ridge = min(abs(p.x + 7.0) * 0.71 - 11.5, abs(p.x - 16.0) * 0.52 - 4.2) - p.y;
		ink = mix(ink, navy, pk_ink(ridge, aa));
		float snow = min(abs(p.x + 7.0) * 0.71 - 11.5 - p.y, 28.0);
		ink = mix(ink, paper, pk_ink(max(snow, p.y + 6.0 + 1.47 * sin(p.x * 0.62)), aa));
		float hill = 8.2 + 3.3 * sin(p.x * 0.091) - p.y;
		ink = mix(ink, motif == 1 ? paper : warm, pk_ink(hill, aa));
		vec2 local = vec2(abs(p.x) - 18.4, p.y + (p.x > 0.0 ? 1.4 : -2.5));
		float tree = max(abs(local.x) - 0.38 * (local.y + 7.8), local.y - 2.8);
		tree = min(tree, max(abs(local.x) - 0.42 * (local.y + 3.38), local.y - 7.0));
		tree = min(tree, max(abs(local.x) - 0.47 * (local.y + 0.12), local.y - 11.4));
		tree = min(tree, pk_rect(local - vec2(0.0, 12.1), vec2(0.96, 3.73), 0.16));
		ink = mix(ink, navy, pk_ink(tree, aa));
		if (motif == 6) {
			float track = abs(p.x - 4.12 * sin(p.y * 0.31)) - (p.y - 6.0) * 0.179;
			ink = mix(ink, paper, pk_ink(max(track, hill), aa));
		}
		if (motif == 4) {
			float roof = 0.82 * abs(p.x) - p.y - 9.0;
			float house = max(max(roof, abs(p.x) - 9.1), p.y - 11.5);
			ink = mix(ink, paper, pk_ink(house, aa));
			ink = mix(ink, vec3(0.62, 0.14, 0.05), pk_ink(max(abs(roof) - 1.23, abs(p.x) - 11.3), aa));
			float door = pk_rect(p - vec2(0.0, 7.26), vec2(2.15, 4.55), 0.1);
			ink = mix(ink, navy, pk_ink(door, aa));
			ink = mix(ink, warm, pk_ink(length(p + vec2(0.0, 1.39)) - 1.9, aa));
		}
	}
	return ink;
}

vec4 cover_art(vec2 p, vec2 half_size, vec3 base, vec3 gold, float aa) {
	const vec3 dark = vec3(0.022, 0.056, 0.066);
	const vec3 warm = vec3(0.78, 0.452, 0.145);
	const vec3 cream = vec3(0.89, 0.814, 0.577);
	float trim = abs(p.x + half_size.x - 7.1);
	base *= 1.0 - 0.36 * pk_ink(trim - 0.88, aa + 0.36);
	vec2 q = p - vec2(4.18, 0.0);
	vec2 bounds = half_size - vec2(11.2, 7.0);
	float rule = keyline(q, bounds, 0.64, 0.43, aa);
	rule = max(rule, keyline(q, bounds - 2.7, 1.05, 0.2, aa));
	vec2 corner = abs(q) - bounds + 4.6;
	rule = max(rule, pk_ink(abs(corner.x) + abs(corner.y) - 1.89, aa));
	if (part == 9) {
		float little = keyline(q, vec2(6.2, 9.5), 6.1, 0.55, aa);
		little = max(little, pk_ink(abs(q.x) * 1.52 + abs(q.y) - 4.51, aa));
		float press = max(little, rule * 0.44);
		return vec4(mix(base, gold, press), press);
	}
	float box_width = 2.0 * bounds.x - 13.0;
	float high = bounds.y * 2.0;
	float scale = min(box_width / 35.0, high / 49.0);
	float centre = -0.259 * high;
	if (motif == 7 || motif == 8) {
		// Work books get a paper label and a narrow library tab.
		vec2 label = vec2(bounds.x - 6.81, high * 0.173);
		vec2 inside = q - vec2(0.0, centre);
		base = mix(base, cream, pk_ink(pk_rect(inside, label, 1.45), aa));
		base = mix(base, dark, keyline(inside, label - 2.82, 0.55, 0.39, aa));
		box_width -= 16.0;
		scale *= 0.83;
		if (volume > 0) {
			float band = pk_ink(abs(q.y - high * 0.19) - high * 0.126, aa);
			base = mix(base, dark, band);
			base = mix(base, cream, issue(q - vec2(0.0, high * 0.19), high * 0.031, aa));
		} else {
			float lines = abs(mod(q.y, 10.0) - 5.0);
			lines = max(max(lines - 0.33, abs(q.y - high * 0.19) - 27.0), abs(q.x) - 0.32 * box_width);
			rule = max(rule, pk_ink(lines, aa));
		}
	} else {
		float radius = min(0.315 * box_width, 0.217 * high);
		vec2 disc = q - vec2(0.0, 0.162 * high);
		float edge = length(disc) - radius;
		if (edge < aa) {
			float zoom = 30.0 / radius;
			base = mix(base, stamp(disc * zoom, dark, warm, cream, aa * zoom), pk_ink(edge, aa));
		}
		rule = max(rule, pk_ink(abs(edge - 1.94) - 0.54, aa));
		// Little four-point printer's marks at the two ends of a rule.
		vec2 dot_pos = vec2(abs(q.x) - 0.18 * box_width, q.y - high * 0.433);
		float point = abs(dot_pos.x) + abs(dot_pos.y) - 1.94;
		rule = max(rule, pk_ink(min(point, max(dot_pos.x + 3.1, abs(dot_pos.y) - 0.29)), aa));
	}
	bool second = lower_line.w > 0 && q.y > centre;
	ivec4 text = second ? lower_line : upper_line;
	float step_y = lower_line.w == 0 ? 0.0 : (second ? 3.99 : -3.99) * scale;
	float size = min(scale, box_width / (5.0 * max(float(text.w), 1.0)));
	float letters = type_line(q - vec2(0.0, centre + step_y), size, aa, text);
	if (motif == 7 || motif == 8) base = mix(base, dark, letters);
	else rule = max(rule, letters);
	return vec4(mix(base, gold, rule), rule);
}

void fragment() {
	vec3 flat_n = NORMAL;
	vec3 col = COLOR.rgb;
	float metallic = 0.0;
	float roughness = 0.79;
	float aa = max(0.045, 0.425 * length(fwidth(UV)));
	if (part >= 8) {
		vec2 half_size = part == 8 ? extent.zy * 0.5 : extent.xz * 0.5;
		vec2 p = UV - half_size;
		vec2 tex = UV * 0.0046;
		float thread = texture(cloth, tex).g;
		vec2 relief = texture(weave, tex).xy * 2.0 - 1.0;
		float light = dot(col, vec3(0.29, 0.60, 0.11));
		bool pale = light > 0.208;
		vec3 gold = pale ? vec3(0.026, 0.054, 0.057) : (motif % 2 == 0 ? vec3(0.943, 0.664, 0.294) : vec3(0.93, 0.831, 0.641));
		float surface = 0.54 + 0.85 * thread;
		vec2 edge = half_size - abs(p);
		float rub = 1.0 - smoothstep(-0.4, 1.85 + 1.4 * relief.y, min(edge.x, edge.y));
		col = mix(col, vec3(0.55, 0.411, 0.248), 0.24 * rub);
		vec4 blocked;
		if (part == 8) blocked = spine_art(p, half_size, col, gold, aa);
		else blocked = cover_art(p, half_size, col, gold, aa);
		col = blocked.rgb * mix(surface, 0.985, blocked.a * 0.8);
		metallic = pale ? 0.0 : 0.29 * blocked.a;
		roughness = mix(0.76, 0.43, blocked.a);
		NORMAL = normalize(NORMAL + (TANGENT * relief.x + BINORMAL * relief.y) * (0.163 - blocked.a * 0.079));
	} else if (part == 6) {
		float v = UV.y + 0.042 * sin(UV.x * 0.094 + UV.y * 2.8);
		float deckle = binder_noise(vec2(floor(v * 3.2), 2.5));
		float grain = binder_noise(floor(UV * 4.0));
		float page = 1.0 - smoothstep(0.045, 0.235, aa);
		float batched = 1.0 - smoothstep(0.25, 1.24, aa);
		float seam = pk_ink(abs(mod(v + 0.32, 1.9) - 0.95) - 0.089, aa);
		float aged = smoothstep(0.256, 0.52, abs(v / max(1.0, extent.y - 4.26) - 0.5));
		col *= (0.9 - 0.165 * aged) * (1.0 + page * (0.26 * deckle + 0.16 * grain - 0.21) - batched * seam * 0.24);
		roughness = 0.86;
	} else if (part == 3) {
		float braid = pk_ink(abs(mod(UV.x + 0.16 * UV.y, 1.62) - 0.81) - 0.426, aa);
		col = mix(col, vec3(0.82, 0.609, 0.314), braid * 0.85);
	}
	ALBEDO = col;
	ROUGHNESS = roughness;
	METALLIC = metallic;
	SPECULAR = 0.38;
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
