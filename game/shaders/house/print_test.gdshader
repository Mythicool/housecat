shader_type spatial;
// A half-ejected alignment sheet. Local millimetres keep the print
// registered on the top side when the paper tumbles or slides away.
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"

varying vec2 mm;
varying flat float front;

void vertex() {
	mm = VERTEX.xz * 1000.0 + vec2(105.0, 70.0);
	front = step(0.5, NORMAL.y);
}

float ink(float d, float aa) {
	return 1.0 - smoothstep(-aa, aa, d);
}

float block(vec2 q, vec2 radius, float aa) {
	vec2 d = abs(q) - radius;
	return ink(max(d.x, d.y), aa);
}

// Each hex digit is one row of four dots in the printer's own type.
float letter(int bits, vec2 q, float aa) {
	ivec2 cell = ivec2(floor(q));
	if (cell.x < 0 || cell.x > 3 || cell.y < 0 || cell.y > 5) return 0.0;
	int dot_index = 23 - cell.y * 4 - cell.x;
	float tone = float((bits >> dot_index) & 1);
	return tone * block(fract(q) - 0.5, vec2(0.49), aa);
}

vec3 chart(vec2 p, float aa) {
	vec3 paper = vec3(0.935, 0.918, 0.856);
	vec3 k = vec3(0.028, 0.036, 0.046);
	vec3 c = vec3(0.023, 0.496, 0.748);
	vec3 m = vec3(0.786, 0.032, 0.153);
	vec3 y = vec3(0.98, 0.668, 0.016);
	vec2 corner = abs(p - vec2(105.0, 70.0)) - vec2(95.0, 59.0);
	float mark = ink(abs(length(corner) - 2.25) - 0.21, aa);
	mark = max(mark, block(corner, vec2(3.45, 0.2), aa));
	mark = max(mark, block(corner, vec2(0.2, 3.45), aa));
	vec3 col = mix(paper, k, mark);
	float strength = 1.0 - smoothstep(0.42, 1.42, aa);
	// INK TEST / 04
	const int title[13] = {0xF6666F, 0x9DDBB9, 0x9ACCA9, 0, 0xF66666, 0xF8E88F, 0x78861E, 0xF66666, 0, 0x112488, 0, 0x699996, 0x999F11};
	vec2 q = (p - vec2(20.0, 13.0)) / 1.44;
	int i = int(floor(q.x / 5.0));
	if (i >= 0 && i < 13) {
		q.x -= 5.0 * float(i);
		col = mix(col, k, letter(title[i], q, aa / 1.44) * strength);
	}
	float border = block(p - vec2(105.0, 28.0), vec2(85.0, 0.56), aa);
	col = mix(col, k, border);
	float ramp = clamp(floor((p.x - 122.0) / 8.5) * 0.134, 0.0, 1.0);
	col = mix(col, mix(paper, k, ramp), block(p - vec2(156.0, 17.0), vec2(34.0, 4.2), aa));

	// A three-ink registration picture. The overlapping circles mix ink
	// subtractively. Unprinted paper shows through the cat's eyes.
	q = p - vec2(51.0, 67.0);
	col *= mix(vec3(1.0), c, ink(length(q - vec2(-10.5, -5.0)) - 20.0, aa));
	col *= mix(vec3(1.0), m, ink(length(q - vec2(10.5, -5.0)) - 20.0, aa));
	col *= mix(vec3(1.0), y, ink(length(q - vec2(0.0, 11.0)) - 20.0, aa));
	q.y -= 2.0;
	float head = ink(length(q * vec2(0.82, 1.0)) - 10.4, aa);
	vec2 ear = vec2(abs(q.x), q.y);
	// A single tapered ear meets each cheek inside its outline.
	float wedge = abs(ear.x - 7.5 + 0.225 * q.y) - 0.345 * (q.y + 14.0);
	head = max(head, ink(max(wedge, q.y + 3.0), aa));
	float eye = ink(length((ear - vec2(5.3, -1.0)) * vec2(0.74, 1.0)) - 1.5, aa);
	eye *= 1.0 - ink(abs(ear.x - 5.3) - 0.36, aa);
	float nose = ink(max(abs(q.y - 2.0) - 0.73, ear.x - 1.1 + 0.74 * (q.y - 2.0)), aa);
	col = mix(col, k, head);
	col = mix(col, paper, max(eye, nose));
	float whisker = min(abs(q.y - 3.0 + 0.16 * (ear.x - 9.0)), abs(q.y - 4.7 - 0.08 * (ear.x - 9.0)));
	col = mix(col, k, ink(whisker - 0.31, aa) * block(ear - vec2(14.0, 3.6), vec2(5.0, 4.0), aa));

	// Four solid and stepped bands with their nozzle checks below.
	float row = floor((p.y - 35.0) / 17.0);
	if (row >= 0.0 && row < 4.0) {
		vec3 dye = row < 1.0 ? c : (row < 2.0 ? m : (row < 3.0 ? y : k));
		vec2 chip = vec2(p.x - 103.0, p.y - 42.0 - 17.0 * row);
		int bits = row < 1.0 ? 0x788887 : (row < 2.0 ? 0x9FFB99 : (row < 3.0 ? 0x999666 : 0x9ACCA9));
		col = mix(col, k, letter(bits, (chip + vec2(12.0, 3.0)), aa) * strength);
		float mask = block(chip - vec2(43.5, 0.0), vec2(43.5, 6.2), aa);
		float tint = 1.0 - clamp(floor(chip.x / 11.0) * 0.112, 0.0, 0.94);
		float gap = smoothstep(0.3 - aa, 0.77 + aa, abs(mod(chip.x + 5.5, 11.0) - 5.5));
		col = mix(col, dye, tint * mask * gap);
	}
	float strip = block(p - vec2(105.0, 114.0), vec2(85.0, 6.0), aa);
	float lane = floor((p.x - 20.0) / 42.5);
	vec3 test = lane < 1.0 ? c : (lane < 2.0 ? m : (lane < 3.0 ? y : k));
	float bars = sin(4.9 * p.y + 1.6 * floor(p.x / 6.07));
	float pitch = mix(0.5, smoothstep(-0.45, 0.45, bars), 1.0 - smoothstep(0.12, 0.42, aa));
	return mix(col, test, strip * pitch);
}

void fragment() {
	float aa = max(0.06, 0.55 * max(fwidth(mm.x), fwidth(mm.y)));
	vec3 paper = vec3(0.935, 0.918, 0.856);
	if (front > 0.5) paper = chart(mm, aa);
	ALBEDO = paper;
	ROUGHNESS = 0.84;
	SPECULAR = 0.17;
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
