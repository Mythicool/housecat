shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

// A square face on each side of the cushion. On the reverse the U tile
// starts at 2 so that the seam, lining and zip can have their own finish.
uniform int cover = 0;

void vertex() {
	COLOR.rgb = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
}

const vec3 FLAX = vec3(0.886, 0.752, 0.536);
const vec3 RUSSET = vec3(0.443, 0.065, 0.026);
const vec3 GOLD = vec3(0.791, 0.387, 0.072);
const vec3 PINE = vec3(0.021, 0.098, 0.083);
const vec3 INK = vec3(0.038, 0.021, 0.019);

float lint(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1361, 0.1073, 0.1263));
	q += dot(q, q.yxz + 31.78);
	return fract((q.x + q.y) * q.z) - 0.5;
}

// Piecewise distance to a filled leaf, from root a to point b.
float petal(vec2 p, vec2 a, vec2 b, float width) {
	vec2 span = b - a;
	vec2 v = p - a;
	float t = clamp(dot(v, span) / dot(span, span), 0.0, 1.0);
	return length(v - t * span) - width * (4.0 * t * (1.0 - t));
}

float oval(vec2 p, vec2 size, float angle) {
	vec2 t = vec2(cos(angle), sin(angle));
	vec2 q = vec2(dot(t, p), dot(vec2(-t.y, t.x), p));
	return (length(q / size) - 1.0) * min(size.x, size.y);
}

float star(vec2 p) {
	vec2 q = abs(p);
	q = vec2(max(q.x, q.y), min(q.x, q.y));
	float ray = abs(q.y - min(0.0, q.x - 7.0)) + 0.30 * q.x - 4.9;
	return min(max(q.x - 15.0, ray), abs(q.x - q.y) + 0.51 * q.x - 5.8);
}

vec3 tartan(vec3 yarn, vec2 p, float aa) {
	vec2 q = abs(mod(p + 42.0, 84.0) - 42.0);
	vec2 stripe = vec2(pk_ink(q.x - 10.8, aa), pk_ink(q.y - 10.8, aa));
	yarn = mix(yarn, PINE, (stripe.x + stripe.y) * 0.356);
	yarn = mix(yarn, PINE, pk_ink(min(abs(q.x - 14.8), abs(q.y - 14.8)) - 1.23, aa) * 0.67);
	yarn = mix(yarn, RUSSET, pk_ink(min(abs(q.x - 36.0), abs(q.y - 36.0)) - 2.56, aa) * 0.81);
	return mix(yarn, GOLD, pk_ink(min(q.x, q.y) - 0.78, aa) * 0.89);
}

vec3 alpine(vec3 yarn, vec2 p, float aa) {
	// Repeated eight-pointed knitted stars and little stepped diamonds.
	vec2 q = abs(mod(p + 54.0, 108.0) - 54.0);
	vec2 v = vec2(max(q.x, q.y), min(q.x, q.y));
	float axis = abs(v.x - 26.0) * 0.62 + v.y - 9.3;
	float diagonal = max(abs(v.x - 20.0), abs(v.y - 20.0)) - 8.1;
	float hub = dot(q, vec2(1.0)) - 8.5;
	float motif = min(hub, min(axis, diagonal));
	yarn = mix(yarn, RUSSET, pk_ink(motif, aa));
	float diamond = abs((54.0 - v.x) + v.y - 7.5) - 1.96;
	yarn = mix(yarn, PINE, pk_ink(diamond, aa) * 0.82);
	float dot_mark = dot(54.0 - q, vec2(1.0)) - 6.0;
	return mix(yarn, GOLD, pk_ink(min(hub + 5.0, dot_mark), aa));
}

// A hare in the snow, worked in profile from broad wool shapes. The
// foreground sprigs frame the animal without crossing its face.
vec3 hare(vec3 fabric, vec2 p, float aa) {
	vec2 q = vec2(abs(p.x), p.y);
	float moon = length(p - vec2(76.0, -89.0));
	fabric = mix(fabric, GOLD, pk_ink(moon - 34.0, aa));
	float body = oval(p - vec2(19.0, 45.0), vec2(78, 62), -0.05);
	float chest = oval(p - vec2(-26.0, 35.0), vec2(39.0, 63.0), 0.07);
	float head = oval(p - vec2(-48.0, -21.0), vec2(43.0, 36.0), -0.34);
	float muzzle = oval(p - vec2(-79.0, -6.0), vec2(22.0, 16.0), -0.22);
	float foot = oval(p - vec2(-31.0, 100.0), vec2(52.0, 11.0), 0.0);
	float tail = length(p - vec2(97.0, 45.0)) - 21.0;
	float ear = min(oval(p - vec2(-41.0, -79.0), vec2(15.0, 60.0), 0.06),
			oval(p - vec2(-8.0, -79.0), vec2(17.0, 57.0), 0.36));
	float rabbit = min(min(min(muzzle, head), min(tail, ear)), min(foot, min(chest, body)));
	fabric = mix(fabric, FLAX, pk_ink(rabbit, aa));
	float inner = min(oval(p - vec2(-41.0, -89.0), vec2(6.2, 36.0), 0.06),
			oval(p - vec2(-5.0, -88.0), vec2(7.0, 34.0), 0.36));
	float haunch = oval(p - vec2(34.0, 55.0), vec2(43.0, 44.0), 0.29);
	float fur = max(abs(haunch) - 1.76, max(7.0 - p.y, p.x - 29.0));
	fabric = mix(fabric, vec3(0.56, 0.313, 0.187), pk_ink(min(inner, fur), aa));
	float eye = length(p - vec2(-60.0, -25.0)) - 5.5;
	float nose = length(p - vec2(-98.0, -7.0)) - 4.2;
	fabric = mix(fabric, INK, pk_ink(min(eye, nose), aa));
	fabric = mix(fabric, FLAX, pk_ink(length(p - vec2(-61.0, -26.0)) - 1.69, aa));
	float stem = abs(length((q - vec2(0.0, 12.0)) * vec2(1.0, 1.15)) - 145.0) - 1.78;
	fabric = mix(fabric, PINE, pk_ink(max(stem, -35.0 - p.y), aa));
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.194 - 0.18;
		vec2 v = vec2(cos(a), sin(a));
		vec2 dir = vec2(v.y, -v.x);
		vec2 b = v * vec2(145.0, 126.0) + vec2(0.0, 12.0);
		float leaf = petal(q, b, b + 29.0 * dir + 22.0 * v, 6.4);
		float bud = length(q - b - 12.0 * dir + 6.0 * v);
		fabric = mix(fabric, PINE, pk_ink(leaf, aa));
		fabric = mix(fabric, i % 2 == 0 ? GOLD : RUSSET, pk_ink(bud - 4.5, aa));
	}
	return fabric;
}

vec3 redwing(vec3 fabric, vec2 p, float aa) {
	// A branch pinned across the corner and a robin in three colours.
	float branch = pk_line(p, vec2(-154.0, 95.0), vec2(141.0, 64.0));
	fabric = mix(fabric, INK, pk_ink(branch - 3.6, aa));
	vec2 q = vec2(abs(p.x), p.y + p.x * 0.105);
	for (int j = 0; j < 3; j++) {
		vec2 b = vec2(76.0 + 28.0 * float(j), 79.0);
		float d = petal(q, b, b + vec2(16, -34), 8.1);
		d = min(d, petal(q, b, b + vec2(-14, 29), 6.6));
		fabric = mix(fabric, PINE, pk_ink(d, aa));
		fabric = mix(fabric, RUSSET, pk_ink(length(q - b - vec2(19, 14)) - 6.0, aa));
	}
	float feet = min(pk_line(p, vec2(19, 39), vec2(24, 77)), pk_line(p, vec2(-8, 42), vec2(-18, 80)));
	fabric = mix(fabric, INK, pk_ink(feet - 2.0, aa));
	float tail = pk_line(p, vec2(-43, -10), vec2(-116, -45)) - 11.6;
	float body = oval(p - vec2(-4.0, -5.0), vec2(67.0, 60.0), -0.17);
	float head = length(p - vec2(37, -54)) - 41.0;
	float beak = max(abs(p.y + 51.0) - 8.0 + (p.x - 74.0) * 0.30, 65.0 - p.x);
	fabric = mix(fabric, INK, pk_ink(beak, aa));
	fabric = mix(fabric, PINE, pk_ink(min(min(head, body), tail), aa));
	float breast = max(oval(p - vec2(37.0, -13.0), vec2(57, 62), 0.0), min(head, body));
	fabric = mix(fabric, RUSSET, pk_ink(breast, aa));
	fabric = mix(fabric, GOLD, pk_ink(petal(p, vec2(-81, -23), vec2(6, -2), 25.0), aa));
	float wing = petal(p, vec2(-87, -21), vec2(-6, -4), 21.0);
	fabric = mix(fabric, PINE, pk_ink(wing, aa));
	float eye = length(p - vec2(50.0, -59.0));
	fabric = mix(fabric, FLAX, pk_ink(eye - 6.99, aa));
	fabric = mix(fabric, INK, pk_ink(eye - 5.38, aa));
	return mix(fabric, GOLD, pk_ink(length(p - vec2(48, -61)) - 1.45, aa));
}

// Corduroy has a quiet embroidered border on the large cushion and a
// miniature line of snowy trees on the brick-coloured one.
vec3 cord_trim(vec3 fabric, vec2 p, float aa, bool forest) {
	vec2 q = abs(p);
	float band = min(abs(q.x - 156.0) - 1.9, abs(q.x - 163.0) - 0.94);
	float outline = abs(max(q.x, q.y) - 172.0) - 0.84;
	fabric = mix(fabric, GOLD, pk_ink(max(band, q.y - 172.0), aa) * 0.70);
	fabric = mix(fabric, FLAX, pk_ink(outline, aa) * 0.73);
	if (forest) {
		float cell = clamp(round(p.x / 82.0), -1.0, 1.0);
		float x = abs(p.x - cell * 82.0);
		float y = p.y + 62.0 - 23.0 * abs(cell);
		float d = max(abs(y - 63.0) - 68.0, x - 2.6);
		for (int j = 0; j < 5; j++) {
			float width = 18.0 + 6.55 * float(j) - 6.0 * abs(cell);
			vec2 v = vec2(x, y - 21.0 * float(j));
			d = min(d, pk_line(v, vec2(0, 0), vec2(width, width * 0.61)) - 2.64);
		}
		fabric = mix(fabric, FLAX, pk_ink(d, aa));
		fabric = mix(fabric, GOLD, pk_ink(star(vec2(x, y + 20.0)), aa));
	} else {
		vec2 diamond = vec2(q.x - 140.0, mod(p.y + 14.0, 28.0) - 14.0);
		float border = abs(dot(abs(diamond), vec2(1.14, 0.80)) - 6.5) - 1.5;
		fabric = mix(fabric, FLAX, 0.87 * pk_ink(max(border, q.y - 153.0), aa));
	}
	return fabric;
}

vec3 panel(vec3 ground, vec2 p, vec2 width, bool cord, bool reverse, out vec2 bump) {
	float aa = max(0.11, 0.54 * length(width));
	vec3 dye = ground;
	// Change the thread colour only at a yarn crossing when near the cloth.
	vec2 grid = p / 1.16;
	float near_weave = 1.0 - smoothstep(0.35, 1.12, max(width.x, width.y));
	vec2 sample_at = mix(p, (floor(grid) + 0.5) * 1.16, near_weave * 0.61);
	if (!reverse) {
		if (cover == 0) dye = hare(ground, sample_at, aa);
		if (cover == 1) dye = tartan(ground, sample_at, aa);
		if (cord) dye = cord_trim(ground, sample_at, aa, cover == 4);
		if (cover == 3) dye = alpine(ground, sample_at, aa);
		if (cover == 5) dye = redwing(ground, sample_at, aa);
	} else {
		// Simple ticking on the backs keeps the concealed opening legible.
		float tick = abs(mod(p.x + 11.5, 23.0) - 11.5);
		float line = min(abs(tick - 3.8) - 0.53, tick - 1.04);
		dye = mix(ground, cover == 3 ? RUSSET : PINE, pk_ink(line, aa) * (cord ? 0.16 : 0.36));
	}
	// A single cotton thread follows the hem with a darker needle hole
	// at the end of each stitch. The cord itself is a separate mesh.
	vec2 q = abs(p);
	float hem = 193.3 - max(q.x, q.y);
	float along = q.x > q.y ? p.y : p.x;
	float dash = mod(along + 2.4, 4.8) - 2.4;
	float stitch = pk_rect(vec2(dash, hem), vec2(1.62, 0.46), 0.36);
	float hole = length(vec2(abs(dash) - 1.63, hem));
	float turn = 1.0 - smoothstep(0.4, 1.52, abs(hem));
	dye *= 1.0 - 0.26 * turn - 0.11 * pk_ink(hem, aa);
	dye = mix(dye, mix(FLAX, ground, 0.42), pk_ink(stitch, aa));
	dye *= 1.0 - 0.47 * pk_ink(hole - 0.46, aa);
	bump = vec2(0.0);
	float coarse = 1.0 - smoothstep(0.48, 2.35, aa);
	if (cord) {
		float wale = p.x / (cover == 2 ? 3.96 : 3.09);
		float phase = wale * TAU + 0.091 * sin(p.y * 0.46);
		float rib = 1.0 - smoothstep(0.22, 0.62, width.x / (cover == 2 ? 3.96 : 3.09));
		float groove = pow(0.5 + 0.5 * cos(phase), 4.0);
		dye *= 1.0 + rib * (0.106 - 0.395 * groove - 0.10 * cos(phase));
		bump.x += 0.32 * sin(phase) * rib;
	}
	vec2 cell = floor(grid);
	float over = mod(cell.x + cell.y, 2.0);
	vec2 r = (fract(grid) - 0.5) * TAU;
	float thread = mix(cos(r.x), cos(r.y), over);
	float fluff = lint(floor(p * 3.97)) * (1.0 - smoothstep(0.13, 0.38, aa));
	float slub = lint(floor(p * vec2(0.36, 0.066))) + lint(floor(p * vec2(0.084, 0.42)));
	float wool = near_weave * (cord ? 0.47 : 1.0);
	dye *= 1.0 + 0.135 * slub * coarse + 0.18 * fluff + (0.112 * thread + 0.124 * lint(cell)) * wool;
	bump += wool * sin(r) * mix(vec2(0.184, 0.063), vec2(0.063, 0.184), over);
	bump += vec2(fluff, -fluff) * 0.24 + vec2(slub, slub * 0.54) * 0.054 * coarse;
	return dye;
}

void fragment() {
	vec3 flat_n = NORMAL;
	bool reverse = UV.x > 1.5;
	vec2 uv = UV - vec2(reverse ? 2.0 : 0.0, 0.0);
	vec2 p = (uv - 0.5) * 400.0;
	vec2 width = fwidth(p);
	vec2 bump = vec2(0.0);
	vec3 dye = COLOR.rgb;
	bool cord = cover == 2 || cover == 4;
	bool hardware = COLOR.a < 0.375;
	if (COLOR.a > 0.75) {
		dye = panel(dye, p, width, cord, reverse, bump);
	} else if (!hardware) {
		// Trim UVs are in metres. Fade individual fibres below one pixel.
		float fine = 1.0 - smoothstep(0.08, 0.32, max(width.x, width.y));
		vec2 yarn = UV * 1550.0;
		dye *= 1.0 + 0.128 * lint(floor(yarn)) * fine;
		bump = sin(yarn * TAU) * 0.13 * fine;
	}
	NORMAL = normalize(flat_n + TANGENT * bump.x + BINORMAL * bump.y);
	ALBEDO = dye;
	METALLIC = hardware ? 0.78 : 0.0;
	ROUGHNESS = hardware ? 0.32 : (cord ? 0.812 : 0.926);
	SPECULAR = hardware ? 0.48 : 0.245;
	RIM = hardware ? 0.0 : (cord ? 0.16 : 0.075);
	RIM_TINT = 0.82;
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
