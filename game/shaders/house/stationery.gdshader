shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

void vertex() {
	COLOR.rgb = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
}

// All the legends ride on the key tops. Four columns read from the LCD
// towards the user. The two remaining tiles hold the display and memo.
const int legends[20] = {
	3, 0, 0, 0,
	34, 35, 36, 0,
	31, 32, 33, 0,
	28, 29, 30, 0,
	27, 0, 0, 0
};

float legend(vec2 p, int tile, float aa) {
	if (legends[tile] > 0) {
		return pk_type(p, 1.04, aa, 1, ivec4(legends[tile], 0, 0, 0), ivec4(0), ivec4(0));
	}
	if (tile == 17) return pk_type(p, 0.869, aa, 2, // 00
			ivec4(27, 27, 0, 0), ivec4(0), ivec4(0));
	if (tile == 18) return pk_ink(length(p - vec2(0, 1.98)) - 0.765, aa);
	vec2 q = abs(p);
	float dash = pk_line(q, vec2(0.0), vec2(2.5, 0.0));
	float d = dash;
	if (tile == 1) {
		q.y = abs(p.y + 1.05);
		d = min(pk_line(q, vec2(0.0), vec2(2.25, 0.0)), pk_line(q, vec2(0.0), vec2(0.0, 1.84)));
		d = min(d, pk_line(vec2(q.x, p.y), vec2(0.0, 2.4), vec2(2.25, 2.4)));
	}
	if (tile == 2) {
		d = pk_line(p, vec2(-2.18, 2.18), vec2(2.18, -2.18));
		d = min(d, abs(min(length(p - 1.71), length(p + 1.71)) - 0.76) + 0.13);
	}
	if (tile == 3) d = min(d, length(vec2(q.x, q.y - 1.91)) - 0.185);
	if (tile == 7) d = pk_line(q, vec2(0.0), vec2(1.94));
	if (tile == 15) d = min(dash, pk_line(q, vec2(0.0), vec2(0.0, 2.5)));
	if (tile == 19) d = pk_line(q, vec2(0.0, 1.06), vec2(2.4, 1.06));
	return pk_ink(d - 0.435, aa);
}

vec3 lcd(vec2 p, float aa) {
	vec3 glass = mix(vec3(0.217, 0.29, 0.217), vec3(0.375, 0.474, 0.359), smoothstep(-8.0, 6.0, p.y));
	glass *= 0.77 + 0.23 * smoothstep(0.0, 2.0, min(31.0 - abs(p.x), p.y + 8.0));
	p.x += p.y * 0.081;
	// Seven tapered bars per digit, with a slight trace of the inactive segments.
	int i = int(clamp(floor((p.x + 29.75) / 8.5), 0.0, 6.0));
	vec2 q = p - vec2(8.5 * (float(i) - 3.0), 0.0);
	int bits = i == 3 || i == 6 ? 91 : (i == 4 ? 109 : (i == 5 ? 6 : 0));
	int h = abs(q.y) < 2.7 ? 64 : (q.y < 0.0 ? 1 : 8);
	int v = q.x < 0.0 ? (q.y < 0.0 ? 32 : 16) : (q.y < 0.0 ? 2 : 4);
	vec2 r = abs(q);
	float dy = min(abs(r.y - 5.4), r.y);
	float dx = abs(r.x - 2.72);
	float horizontal = pk_ink(max(dy - 0.493, dy + r.x - 2.51), aa);
	float vertical = pk_ink(max(dx - 0.493, dx + abs(r.y - 2.7) - 2.51), aa);
	float digit = max(horizontal * ((h & bits) > 0 ? 0.985 : 0.069),
			vertical * ((v & bits) > 0 ? 0.985 : 0.069));
	float point = pk_ink(length(p - vec2(12.75, 5.34)) - 0.68, aa);
	return mix(glass, vec3(0.009, 0.019, 0.011), max(digit, point));
}

// A shopping list and a whiskered sketch. Round-ended pen strokes and
// slight changes of baseline keep the writing distinct from the key moulds.
vec3 memo(vec2 p, vec3 paper, float aa) {
	vec3 pen = vec3(0.007, 0.015, 0.057);
	p.x += 0.143 * p.y;
	p.y += 0.071 * p.x + 0.35 * sin(p.x * 0.49);
	float letters = pk_type(p - vec2(-1.0, -21.0), 1.176, aa, 4, // MILK
			ivec4(13, 9, 12, 11), ivec4(0), ivec4(0));
	letters += pk_type(p - vec2(-4.0, -8.5), 1.160, aa, 3, // TEA
			ivec4(20, 5, 1, 0), ivec4(0), ivec4(0));
	vec2 check = vec2(p.x + 22.0, abs(p.y + 14.75) - 6.25);
	float outline = abs(pk_rect(check, vec2(3.12), 0.47)) - 0.401;
	float tick = min(pk_line(p, vec2(-24.0, -21.0), vec2(-21.0, -18.0)),
			pk_line(p, vec2(-21.0, -18.0), vec2(-16.0, -26.0)));
	vec3 color = mix(paper * vec3(0.96, 0.93, 0.85), pen, max(letters, pk_ink(outline, aa)));
	color = mix(color, vec3(0.34, 0.013, 0.01), pk_ink(tick - 0.80, aa));
	vec2 q = p - vec2(5.0, 14.0);
	q.y -= 0.044 * q.x;
	q.x = abs(q.x);
	float head = abs(length(q * vec2(0.77, 1.0)) - 10.72);
	head = max(head, min(q.x - 5.81, -q.y - 4.46));
	head = min(head, pk_line(q, vec2(5.81, -9.72), vec2(12.8, -14.06)));
	head = min(head, pk_line(q, vec2(12.8, -14.06), vec2(12.66, -4.47)));
	float whiskers = min(pk_line(q, vec2(9.0, 1.0), vec2(21.0, -0.58)),
			pk_line(q, vec2(9.5, 3.45), vec2(19.46, 6.9)));
	float eyes = length(q - vec2(5.57, -1.12)) - 0.56;
	float nose = pk_line(q, vec2(0.0, 2.42), vec2(1.46, 1.12));
	float smile = max(abs(length(q - vec2(2.14, 2.33)) - 2.14), 2.61 - q.y);
	float drawing = min(min(head, whiskers), min(eyes, min(nose, smile)));
	return mix(color, pen, pk_ink(drawing - 0.503, aa));
}

void fragment() {
	vec3 flat_n = NORMAL;
	int tile = int(floor(UV.x));
	vec2 scale = tile == 21 ? vec2(76.0) : (tile == 20 ? vec2(62.5, 16.9) : vec2(9.84, 9.62));
	scale.x /= 0.98;
	vec2 p = (vec2(fract(UV.x), UV.y) - 0.5) * scale;
	float aa = max(0.022, 0.45 * length(fwidth(UV) * scale));
	SPECULAR = 0.5;
	if (tile == 21) {
		ALBEDO = memo(p, COLOR.rgb, aa);
		ROUGHNESS = 0.94;
		SPECULAR = 0.21;
	} else if (tile == 20) {
		ALBEDO = lcd(p, aa);
		ROUGHNESS = 0.31;
	} else {
		ALBEDO = mix(COLOR.rgb, vec3(0.94, 0.87, 0.68), legend(p, tile, aa));
		ROUGHNESS = 0.52;
	}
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
