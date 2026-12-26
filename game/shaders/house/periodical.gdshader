shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

uniform int product = 0;

// Print in millimetres. The same plate fits the lower shelf and the coffee
// table. A narrow, unprinted strip at the spine catches the binding crease.
const vec3 cream = vec3(0.98, 0.862, 0.628);
const vec3 midnight = vec3(0.013, 0.044, 0.082);
const vec3 persimmon = vec3(0.86, 0.166, 0.074);
const vec3 pine = vec3(0.013, 0.086, 0.066);

float pulp(vec2 uv) {
	vec3 p = fract(uv.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

// A little valley in three inks, also used for the cut in the local paper.
vec3 valley(vec2 p, bool winter, float aa) {
	vec3 horizon = winter ? vec3(0.294, 0.57, 0.64) : vec3(1.0, 0.62, 0.22);
	vec3 color = mix(winter ? midnight : persimmon, horizon, smoothstep(-75.0, 5.0, p.y));
	vec2 moon = p - vec2(54.0, -34.0);
	float disk = length(moon) - 18.0;
	if (winter) disk = max(disk, 16.9 - length(moon - vec2(8.0, -6.0)));
	color = mix(color, cream, pk_ink(disk, aa));
	float ridge = max(26.0 - abs(p.x - 61.0) * 0.81, 11.0 - abs(p.x + 84.0) * 0.52);
	float slope = abs(p.x + 25.0) * 0.93;
	ridge = max(ridge, 43.0 - slope);
	float ledge = p.y + ridge - 9.0;
	color = mix(color, winter ? vec3(0.105, 0.25, 0.366) : vec3(0.57, 0.152, 0.056), pk_ink(-ledge, aa));
	float cap = min(ledge, -p.y - 12.0 + 4.5 * sin(p.x * 0.38) + 1.8 * sin(p.x * 0.91));
	color = mix(color, winter ? cream : vec3(0.921, 0.409, 0.124), pk_ink(-cap, aa));
	float hill = 19.0 + 12.0 * sin(p.x * 0.032) - 0.04 * p.x;
	color = mix(color, winter ? vec3(0.47, 0.664, 0.693) : pine, pk_ink(hill - p.y, aa));
	// Offset the silhouettes to keep the tree line irregular.
	float cell = floor((p.x + 6.0) / 12.0);
	float height = 16.0 + 17.0 * pulp(vec2(cell, 1.0));
	float x = abs(p.x - cell * 12.0);
	float y = (p.y - hill - 8.0) / height + 1.0;
	float tier = floor(clamp(y * 3.0, 0.0, 2.0));
	float tree = max(x - 9.01 * y + 1.72 * tier, (y - 1.0) * height);
	color = mix(color, winter ? midnight : vec3(0.008, 0.041, 0.052), pk_ink(tree, aa));
	float ground = 27.0 + 6.0 * cos(p.x * 0.046 + 0.44);
	color = mix(color, winter ? vec3(0.795, 0.876, 0.84) : vec3(0.329, 0.457, 0.146), pk_ink(ground - p.y, aa));
	float path = abs(p.x + 33.0 * sin(0.052 * (p.y - 7.0))) - max(1.0, (p.y - 24.0) * 0.31);
	color = mix(color, winter ? vec3(0.47, 0.666, 0.742) : cream, pk_ink(max(path, 36.0 - p.y), aa));
	if (winter) {
		vec2 b = p - vec2(-31.0, 25.0);
		float wall = max(abs(b.x) - 22.0, max(abs(b.y) - 14.0, abs(b.x) * 0.75 - b.y - 16.5));
		color = mix(color, persimmon, pk_ink(wall, aa));
		float roof = max(abs(b.x) - 26.0, abs(b.y - abs(b.x) * 0.76 + 17.0) - 3.0);
		float stack = pk_rect(b - vec2(13.0, -13.0), vec2(3.2, 7.0), 0.0);
		float door = pk_rect(b - vec2(0.0, 7.0), vec2(3.6, 7.0), 1.3);
		color = mix(color, midnight, pk_ink(min(min(roof, stack), door), aa));
		vec2 w = abs(vec2(abs(b.x) - 12.5, b.y - 6.0));
		float lit = max(max(w.x - 3.8, w.y - 4.5), 0.49 - min(w.x, w.y));
		color = mix(color, vec3(1.0, 0.732, 0.17), pk_ink(lit, aa));
		vec2 tile = floor(p / 14.0);
		vec2 st = (fract(p / 14.0) - 0.25) * 14.0;
		st -= 7.0 * vec2(pulp(tile), pulp(tile + 12.1));
		color = mix(color, cream, pk_ink(length(st) - 0.49 - 0.8 * pulp(-tile), aa));
	}
	return color;
}

// Two different cuts for the gardener's annual and spring seed catalogue.
vec3 flower(vec3 paper, vec2 p, float size, bool spring, float aa) {
	float r = length(p);
	if (r > size + 2.0 * aa) return paper;
	float angle = atan(p.y, p.x + 0.0001) + size;
	float petals = cos(angle * (spring ? 5.0 : 13.0));
	float edge = r - size * (0.80 + 0.19 * petals);
	vec3 ink = spring ? vec3(1.0, 0.553, 0.473) : vec3(1.0, 0.578, 0.069);
	vec3 color = mix(paper, mix(persimmon, ink, smoothstep(0.0, size, r)), pk_ink(edge, aa));
	float vein = max((0.966 - petals) * r, r - size * 0.68);
	color = mix(color, cream, 0.72 * pk_ink(vein, aa));
	color = mix(color, spring ? persimmon : midnight, pk_ink(r - size * 0.27, aa));
	float seeds = max(abs(r - size * 0.18) - 1.19, (0.35 - cos(angle * 9.0)) * 2.0);
	return mix(color, cream, pk_ink(seeds, aa));
}

vec3 garden(vec2 p, bool spring, float aa) {
	vec3 paper = spring ? vec3(0.914, 0.361, 0.241) : pine;
	vec3 green = spring ? pine : vec3(0.345, 0.526, 0.131);
	vec3 leaf = spring ? vec3(0.042, 0.22, 0.166) : vec3(0.14, 0.33, 0.157);
	vec3 color = mix(paper, cream, pk_ink(length(p) - (spring ? 65.0 : 89.0), aa));
	color = pk_sprig(color, (p - vec2(-21.0, 12.0)) * 0.149, green, leaf, aa * 0.149);
	color = pk_sprig(color, vec2(-p.x + 45.0, p.y - 19.0) * 0.202, leaf, green, aa * 0.202);
	color = flower(color, p - vec2(47.0, -26.0), 35.0, spring, aa);
	color = flower(color, p - vec2(18.0, 27.0), 26.0, spring, aa);
	color = flower(color, p - vec2(-42.0, -11.0), 45.0, spring, aa);
	return color;
}

vec3 gazette(vec2 p, float aa) {
	vec3 stock = vec3(0.838, 0.769, 0.621);
	vec3 ink = vec3(0.039, 0.035, 0.031);
	float rule = min(abs(p.y + 126.0), min(abs(p.y + 91.0), abs(p.y + 79.0)));
	rule = min(rule, min(abs(p.y - 59.0), abs(p.y - 128.0)));
	float mark = pk_ink(max(rule - 0.64, abs(p.x) - 94.0), aa);
	mark += pk_type(p + vec2(0.0, 108.0), 3.940, aa, 10, // THE VALLEY
			ivec4(20, 8, 5, 0), ivec4(22, 1, 12, 12), ivec4(5, 25, 0, 0));
	mark += pk_type(p + vec2(65.0, 85.0), 0.975, aa, 11, // DECEMBER 24
			ivec4(4, 5, 3, 5), ivec4(13, 2, 5, 18), ivec4(0, 29, 31, 0));
	mark += pk_type(p - vec2(75.0, -85.0), 0.975, aa, 7, // NO. 124
			ivec4(14, 15, 37, 0), ivec4(28, 29, 31, 0), ivec4(0));
	mark += pk_type(p + vec2(0.0, 63.0), 2.910, aa, 12, // SNOW AT DAWN
			ivec4(19, 14, 15, 23), ivec4(0, 1, 20, 0), ivec4(4, 1, 23, 14));
	mark += pk_type(p - vec2(-58.0, 70.0), 1.540, aa, 10, // LOCAL NEWS
			ivec4(12, 15, 3, 1), ivec4(12, 0, 14, 5), ivec4(23, 19, 0, 0));
	mark += pk_type(p - vec2(59.0, 70.0), 1.540, aa, 7, // WEATHER
			ivec4(23, 5, 1, 20), ivec4(8, 5, 18, 0), ivec4(0));
	// Broken lines of lead type. Fade the individual letters before the
	// lines, then the lines before the column gutters.
	vec2 q = p.y > 59.0 ? vec2(p.x + 94.0, p.y - 79.0) : vec2(p.x - 33.0, p.y + 49.0);
	float w = p.y > 59.0 ? 47.0 : 31.5;
	float row = floor(q.y / 3.7);
	float col = floor(q.x / w);
	vec2 t = vec2(mod(q.x, w), mod(q.y, 3.7));
	float end = mod(row, 6.0) < 1.0 ? w * (0.49 + 0.39 * pulp(vec2(row, col))) : w - 2.0;
	float letter = mix(0.27 + 0.73 * pulp(floor(q * vec2(1.5, 1.0))), 0.68, smoothstep(0.1, 0.54, aa));
	float line = mix(pk_ink(abs(t.y - 1.85) - 0.92, aa), 0.5, smoothstep(0.65, 1.95, aa));
	float box = max(max(1.0 - t.x, t.x - end), max(-q.x, -q.y));
	box = max(box, p.y > 59.0 ? max(p.y - 124.0, p.x - 94.0) : max(p.y - 55.0, p.x - 94.0));
	mark += letter * line * pk_ink(box, aa);
	if (abs(p.x + 32.0) < 63.0 && abs(p.y - 2.0) < 52.0) {
		vec3 view = valley((p - vec2(-32.0, 1.0)) * 1.3, true, aa * 1.3);
		float dark = 1.0 - dot(view, vec3(0.25, 0.65, 0.10));
		vec2 dot_grid = fract(vec2(p.x + p.y, p.x - p.y) * 0.77) - 0.5;
		float dots = pk_ink(length(dot_grid) - 0.59 * sqrt(dark), aa);
		mark = mix(dots, dark, smoothstep(0.048, 0.42, aa));
	}
	return mix(stock, ink, clamp(mark, 0.0, 1.0));
}

void fragment() {
	vec3 flat_n = NORMAL;
	bool wide = product >= 3;
	vec2 p = (UV - 0.5) * (wide ? vec2(230.0, 200.0) : vec2(210.0, 280.0));
	float aa = max(0.033, 0.49 * length(fwidth(p)));
	vec3 color;
	if (product == 2) {
		color = gazette(p, aa);
		color *= 1.0 - 0.132 * exp(-abs(p.y - 5.6) * 0.81);
	} else {
		float header = 0.0;
		float subtitle = 0.0;
		vec3 ink = cream;
		vec2 q = p - vec2(0.0, wide ? 13.0 : 23.0);
		if (product == 0) {
			color = valley(q, true, aa);
			header = pk_type(p + vec2(0.0, 103.0), 7.040, aa, 5, // NORTH
			ivec4(14, 15, 18, 20), ivec4(8, 0, 0, 0), ivec4(0));
			subtitle = pk_type(p + vec2(0.0, 71.0), 1.430, aa, 10, // WINTER  25
			ivec4(23, 9, 14, 20), ivec4(5, 18, 0, 0), ivec4(29, 32, 0, 0));
		} else if (product == 4) {
			color = valley(q, false, aa);
			header = pk_type(p + vec2(0.0, 71.0), 4.950, aa, 8, // FOOTPATH
			ivec4(6, 15, 15, 20), ivec4(16, 1, 20, 8), ivec4(0));
		} else if (product == 1) {
			color = garden(q, false, aa);
			header = pk_type(p + vec2(0.0, 106.0), 7.910, aa, 4, // GROW
			ivec4(7, 18, 15, 23), ivec4(0), ivec4(0));
			subtitle = pk_type(p + vec2(0.0, 74.0), 1.370, aa, 12, // SEED TO STEM
			ivec4(19, 5, 5, 4), ivec4(0, 20, 15, 0), ivec4(19, 20, 5, 13));
		} else {
			color = garden(q - vec2(0.0, 5.0), true, aa);
			ink = pine;
			header = pk_type(p + vec2(0.0, 75.0), 5.990, aa, 5, // PETAL
			ivec4(16, 5, 20, 1), ivec4(12, 0, 0, 0), ivec4(0));
		}
		color = mix(color, ink, clamp(header + subtitle, 0.0, 1.0));
		vec2 foot = p - vec2(0.0, wide ? 83.0 : 115.0);
		float band = pk_ink(-foot.y - 13.0, aa);
		color = mix(color, product == 3 ? persimmon : (product == 1 ? pine : midnight), band);
		vec2 caption = foot + vec2(22.0, 0.0);
		float title;
		if (product == 0) {
			title = pk_type(caption, 1.860, aa, 10, // CABIN LIFE
			ivec4(3, 1, 2, 9), ivec4(14, 0, 12, 9), ivec4(6, 5, 0, 0));
		} else if (product == 1) {
			title = pk_type(caption, 1.860, aa, 10, // SUNFLOWERS
			ivec4(19, 21, 14, 6), ivec4(12, 15, 23, 5), ivec4(18, 19, 0, 0));
		} else if (product == 3) {
			title = pk_type(caption, 1.730, aa, 12, // SPRING BLOOM
			ivec4(19, 16, 18, 9), ivec4(14, 7, 0, 2), ivec4(12, 15, 15, 13));
		} else {
			title = pk_type(caption, 1.850, aa, 11, // FIELD NOTES
			ivec4(6, 9, 5, 12), ivec4(4, 0, 14, 15), ivec4(20, 5, 19, 0));
		}
		float rule = abs(foot.y + 9.6) - 0.41;
		color = mix(color, cream, max(title, pk_ink(max(rule, abs(caption.x) - 60.0), aa)));
		vec2 stamp = foot - vec2(71.0, 0.0);
		color = mix(color, cream, pk_ink(pk_rect(stamp, vec2(20.0, 9.0), 0.9), aa));
		color = mix(color, midnight, pk_barcode(stamp, vec2(17.0, 6.7), aa));
		color *= 1.0 - 0.22 * exp(-abs(p.x + (wide ? 109.0 : 99.0)) * 0.94);
	}
	float grain = pulp(floor(p * 3.64)) - 0.5;
	ALBEDO = color * (1.0 + 0.092 * grain * (1.0 - smoothstep(0.06, 0.34, aa)));
	ROUGHNESS = product == 2 ? 0.85 : 0.51;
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
