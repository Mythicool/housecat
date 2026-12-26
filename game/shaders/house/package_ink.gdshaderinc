// Local millimetres shared by the cartons and bath / pantry labels.
// Half a pixel of bleed softens the printed edges at grazing angles.
float pk_ink(float d, float aa) {
	return 1.0 - smoothstep(-aa, aa, d);
}

float pk_rect(vec2 p, vec2 half_size, float radius) {
	vec2 d = abs(p) - half_size + radius;
	return length(max(d, vec2(0.0))) + min(0.0, max(d.x, d.y)) - radius;
}

float pk_line(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	return length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0));
}

// Small rounded capitals for the labels. Each byte holds a half-unit
// (x,y) pair. Bit 7 lifts the pen, 7f ends the path. Three points per
// integer keep the data within 24 bits. Letters A–Z are 1–26, then 0–9.
const ivec4 pk_paths[37] = {
	ivec4(0x0a2040, 0x6a9656, 0x7f7f7f, 0x7f7f7f), // A
	ivec4(0x0a0040, 0x616445, 0x05c566, 0x694a0a), // B
	ivec4(0x615020, 0x01092a, 0x5a697f, 0x7f7f7f), // C
	ivec4(0x0a0030, 0x516268, 0x593a0a, 0x7f7f7f), // D
	ivec4(0x60000a, 0x6a8555, 0x7f7f7f, 0x7f7f7f), // E
	ivec4(0x60000a, 0x85557f, 0x7f7f7f, 0x7f7f7f), // F
	ivec4(0x615020, 0x01092a, 0x5a6966, 0x367f7f), // G
	ivec4(0x000a85, 0x65e06a, 0x7f7f7f, 0x7f7f7f), // H
	ivec4(0x1050b0, 0x3a9a5a, 0x7f7f7f, 0x7f7f7f), // I
	ivec4(0x206068, 0x594a2a, 0x09087f, 0x7f7f7f), // J
	ivec4(0x000ae0, 0x06a46a, 0x7f7f7f, 0x7f7f7f), // K
	ivec4(0x000a6a, 0x7f7f7f, 0x7f7f7f, 0x7f7f7f), // L
	ivec4(0x0a0036, 0x606a7f, 0x7f7f7f, 0x7f7f7f), // M
	ivec4(0x0a006a, 0x607f7f, 0x7f7f7f, 0x7f7f7f), // N
	ivec4(0x204061, 0x694a2a, 0x090120, 0x7f7f7f), // O
	ivec4(0x0a0040, 0x616445, 0x057f7f, 0x7f7f7f), // P
	ivec4(0x204061, 0x694a2a, 0x090120, 0xc76a7f), // Q
	ivec4(0x0a0040, 0x616445, 0x05b56a, 0x7f7f7f), // R
	ivec4(0x614020, 0x010314, 0x566769, 0x4a2a09), // S
	ivec4(0x0060b0, 0x3a7f7f, 0x7f7f7f, 0x7f7f7f), // T
	ivec4(0x000819, 0x2a4a59, 0x68607f, 0x7f7f7f), // U
	ivec4(0x003a60, 0x7f7f7f, 0x7f7f7f, 0x7f7f7f), // V
	ivec4(0x001a35, 0x5a607f, 0x7f7f7f, 0x7f7f7f), // W
	ivec4(0x006ae0, 0x0a7f7f, 0x7f7f7f, 0x7f7f7f), // X
	ivec4(0x003560, 0xb53a7f, 0x7f7f7f, 0x7f7f7f), // Y
	ivec4(0x00600a, 0x6a7f7f, 0x7f7f7f, 0x7f7f7f), // Z
	ivec4(0x204061, 0x694a2a, 0x090120, 0x97537f), // 0
	ivec4(0x02303a, 0x8a6a7f, 0x7f7f7f, 0x7f7f7f), // 1
	ivec4(0x021120, 0x405162, 0x640a6a, 0x7f7f7f), // 2
	ivec4(0x012050, 0x616435, 0x66695a, 0x2a097f), // 3
	ivec4(0x4a4007, 0x677f7f, 0x7f7f7f, 0x7f7f7f), // 4
	ivec4(0x600005, 0x345465, 0x694a2a, 0x097f7f), // 5
	ivec4(0x603011, 0x03092a, 0x4a6966, 0x551506), // 6
	ivec4(0x00602a, 0x7f7f7f, 0x7f7f7f, 0x7f7f7f), // 7
	ivec4(0x140120, 0x406154, 0x06093a, 0x696614), // 8
	ivec4(0x0a4a69, 0x614020, 0x010415, 0x45647f), // 9
	ivec4(0x393a7f, 0x7f7f7f, 0x7f7f7f, 0x7f7f7f) // .
};

float pk_type(vec2 p, float size, float aa, int count, ivec4 first, ivec4 next, ivec4 last) {
	vec2 q = p / size + vec2(2.5 * float(count), 3.0);
	int i = int(floor(q.x / 5.0));
	if (i < 0 || i >= count || q.y < -0.45 || q.y >= 6.45) return 0.0;
	ivec4 group_type = i < 4 ? first : (i < 8 ? next : last);
	int glyph = group_type[i % 4];
	if (glyph == 0) return 0.0;
	ivec4 path = pk_paths[glyph - 1];
	q -= vec2(5.0 * float(i) + 1.0, 0.50);
	float d = 10.0;
	vec2 prev = vec2(0.0);
	for (int j = 0; j < 12; j++) {
		int code = (path[j / 3] >> (16 - (j % 3) * 8)) & 255;
		if (code == 127) break;
		vec2 v = vec2(float((code >> 4) & 7), float(code & 15)) * 0.5;
		if (j > 0 && code < 128) d = min(d, pk_line(q, prev, v));
		prev = v;
	}
	float opacity = 1.0 - smoothstep(0.57, 1.58, aa / size);
	return pk_ink(d - 0.434, aa / size) * opacity;
}

float pk_barcode(vec2 p, vec2 half_size, float aa) {
	float band = floor(p.x * 2.6);
	float ink = step(0.52, fract(band * 0.331 + floor(band / 3.0) * 0.72));
	return pk_ink(pk_rect(p, half_size, 0.0), aa) * mix(ink, 0.44, smoothstep(0.10, 0.47, aa));
}

// Botanical mark in two shades of ink, shared by the oil and toiletries.
vec3 pk_sprig(vec3 paper, vec2 p, vec3 dark, vec3 light, float aa) {
	p.x += 0.022 * p.y * p.y - 1.5;
	float stem = pk_line(p, vec2(0.0, 13.0), vec2(0.0, -10.0));
	vec3 col = mix(paper, dark, pk_ink(stem - 0.49, aa));
	float row = clamp(floor((p.y + 9.0) / 6.0), 0.0, 2.0);
	vec2 q = vec2(abs(p.x), p.y + 6.0 - row * 6.0);
	float span = 9.5 - abs(row - 1.0);
	float shape = sin(clamp(q.x / span, 0.0, 1.0) * PI);
	float blade = abs(q.y + (q.x / span - 0.5) * 5.6) - 2.14 * shape;
	blade = max(blade, max(-q.x, q.x - span));
	vec3 tone = p.x > 0.0 ? dark : light;
	col = mix(col, tone, pk_ink(blade, aa));
	col = mix(col, dark, pk_ink(length(vec2(p.x * 1.92, p.y + 10.0)) - 3.45, aa));
	return col;
}
