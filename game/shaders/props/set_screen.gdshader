shader_type spatial;
// The desk screen: a letter that Robin is writing. The words are drawn by code: every letter is a pattern of 5 by 6 dots in GLYPH. `page` holds one letter number for every place (0 = empty).
render_mode specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
global uniform float game_time;
uniform sampler2D page : filter_nearest;
uniform vec2 cells = vec2(44.0, 15.0);
uniform vec2 cursor = vec2(0.0);
uniform float sent = 0.0;           // 1: the paper plane, the letter is gone
uniform float on = 1.0;
// the shop that a cat finds (src/goat/secrets/shop.gd): three cards with a picture each, two lines of words, one big button
uniform float shop = 0.0;
uniform vec3 goods = vec3(0.0);     // what the cards show: 0 sold out, 1 duck 2 balls 3 confetti 4 cucumber 5 chips 6 balloons 7 trampoline
uniform float pick = -1.0;          // the card under the paw, -1 none
uniform float fill = 0.0;           // how far the button is pressed
uniform float thanks = 0.0;         // 1: bought
uniform sampler2D words : filter_nearest;     // WIDE x 2 letters
const vec2 WIDE = vec2(26.0, 2.0);
// a..z . , - ? ! ' ; ] =   six rows of five dots, the first dot is the highest of 30 bits
const uint GLYPH[49] = uint[49](0u, 0x74A4Du, 0x210F463Eu, 0x7420Eu, 0x217C62Fu, 0xE8FE0Eu, 0xC8F2108u, 0xF8BC2Eu, 0x210F4631u, 0x806108Eu, 0x4030A4Cu, 0x212A6292u, 0x1842108Eu, 0xD56B5u, 0xF4631u, 0x7462Eu, 0x1E8FA10u, 0xF8BC21u, 0xB6210u, 0xF8383Eu, 0x108F2106u, 0x8C62Fu, 0x8C544u, 0x8D6AAu, 0x8A951u, 0x118BC2Eu, 0xF891Fu, 0x4u, 0x88u, 0x3800u, 0x1D111004u, 0x8421004u, 0x8400000u, 0x400088u, 0xC210846u, 0xF83E0u,
	0x1D3AE62Eu, 0x8C2108Eu, 0x1D11111Fu, 0x3C13062Eu, 0x4657C42u, 0x3F0F062Eu, 0x1D0F462Eu, 0x3E111108u, 0x1D17462Eu, 0x1D18BC2Eu, 0x1C84210Eu, 0x400080u, 0x1577DD5u);        // 0..9 [ : *

float dots(int g, vec2 q) {          // q: 0..1 in the cell
	vec2 d = q * vec2(6.0, 9.0) - vec2(0.0, 1.0);
	if (d.x < 0.0 || d.x >= 5.0 || d.y < 0.0 || d.y >= 6.0 || g <= 0) return 0.0;
	int bit = 29 - (int(d.y) * 5 + int(d.x));
	return float((GLYPH[min(g, 48)] >> uint(bit)) & 1u);
}

float disc(vec2 p, vec2 at, vec2 r) { return smoothstep(0.06, -0.06, length((p - at) / r) - 1.0); }

float bar(vec2 p, vec2 a, vec2 b, float r) {
	vec2 d = b - a;
	return smoothstep(0.012, -0.012, length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)) - r);
}

// a plain picture of the thing, p: -0.5..0.5, y up
vec3 picture(int what, vec2 p, vec3 c) {
	if (what == 1) {
		vec3 y = vec3(0.98, 0.76, 0.12);
		c = mix(c, y, max(disc(p, vec2(-0.03, -0.12), vec2(0.27, 0.17)), max(disc(p, vec2(0.12, 0.13), vec2(0.145)), bar(p, vec2(-0.20, -0.08), vec2(-0.32, 0.04), 0.045))));
		c = mix(c, vec3(0.92, 0.40, 0.10), disc(p, vec2(0.28, 0.10), vec2(0.075, 0.035)));
		c = mix(c, vec3(0.86, 0.62, 0.06), disc(p, vec2(-0.07, -0.11), vec2(0.12, 0.06)));
		c = mix(c, vec3(0.05), disc(p, vec2(0.16, 0.17), vec2(0.022)));
	} else if (what == 2) {
		for (int i = 0; i < 7; i++) {
			float f = float(i);
			vec2 at = vec2(-0.33 + 0.11 * f, -0.26 + 0.42 * abs(sin(f * 1.35 + 0.4)));
			c = mix(c, 0.5 + 0.42 * cos(vec3(0.0, 2.1, 4.2) + f * 1.9), disc(p, at, vec2(0.07)));
			c = mix(c, vec3(1.0), 0.7 * disc(p, at + vec2(-0.02, 0.025), vec2(0.018)));
		}
	} else if (what == 3) {
		vec2 q = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80)) * (p - vec2(-0.16, -0.16));
		c = mix(c, vec3(0.80, 0.16, 0.18), step(abs(q.y), 0.055 + 0.20 * (q.x + 0.18)) * step(-0.18, q.x) * step(q.x, 0.18));
		c = mix(c, vec3(0.96, 0.80, 0.30), step(abs(q.y), 0.055 + 0.20 * (q.x + 0.18)) * step(0.02, q.x) * step(q.x, 0.08));
		for (int i = 0; i < 16; i++) {
			float f = float(i), a = 0.65 + 0.75 * sin(f * 12.9), r = 0.26 + 0.30 * fract(f * 0.618);
			c = mix(c, 0.5 + 0.45 * cos(vec3(0.0, 2.1, 4.2) + f * 2.4), disc(p, vec2(-0.08, -0.08) + r * vec2(cos(a), sin(a)), vec2(0.026, 0.016)));
		}
	} else if (what == 4) {
		c = mix(c, vec3(0.14, 0.36, 0.12), bar(p, vec2(-0.26, -0.12), vec2(0.26, 0.10), 0.095));
		c = mix(c, vec3(0.42, 0.62, 0.25), max(bar(p, vec2(-0.22, -0.08), vec2(0.22, 0.11), 0.010), bar(p, vec2(-0.22, -0.13), vec2(0.24, 0.07), 0.010)));
	} else if (what == 5) {
		for (int i = 0; i < 18; i++) {
			float f = float(i), h = floor(f / 6.0);
			vec2 at = vec2(-0.28 + 0.112 * mod(f, 6.0) + 0.05 * mod(h, 2.0), -0.22 + 0.13 * h);
			float a = f * 2.1;
			c = mix(c, vec3(0.55, 0.66, 0.60) + 0.10 * h, bar(p, at - 0.03 * vec2(cos(a), sin(a)), at + 0.03 * vec2(cos(a), sin(a)), 0.043));
			c = mix(c, vec3(0.97), bar(p, at - 0.03 * vec2(cos(a), sin(a)), at + 0.03 * vec2(cos(a), sin(a)), 0.033));
		}
	} else if (what == 6) {
		for (int i = 0; i < 5; i++) {
			float f = float(i);
			vec2 at = vec2(-0.22 + 0.11 * f, 0.10 + 0.14 * sin(f * 2.2 + 0.6));
			c = mix(c, vec3(0.35), bar(p, at, vec2(0.0, -0.40), 0.003));
			c = mix(c, 0.5 + 0.42 * cos(vec3(0.0, 2.1, 4.2) + f * 1.3), disc(p, at, vec2(0.095, 0.120)));
			c = mix(c, vec3(1.0), 0.6 * disc(p, at + vec2(-0.03, 0.05), vec2(0.018, 0.028)));
		}
	} else if (what == 7) {
		for (float x = -1.0; x < 1.5; x += 1.0) c = mix(c, vec3(0.45), bar(p, vec2(x * 0.24, -0.02), vec2(x * 0.27, -0.25), 0.014));
		c = mix(c, vec3(0.16, 0.36, 0.66), disc(p, vec2(0.0), vec2(0.36, 0.13)));
		c = mix(c, vec3(0.09, 0.10, 0.11), disc(p, vec2(0.0, 0.006), vec2(0.27, 0.090)));
	} else c = mix(c, vec3(0.70, 0.30, 0.26), max(bar(p, vec2(-0.14, -0.14), vec2(0.14, 0.14), 0.025), bar(p, vec2(-0.14, 0.14), vec2(0.14, -0.14), 0.025)));
	return c;
}

float letters(vec2 g, vec2 cells2) {        // four samples, so that small letters do not flicker
	if (g.x < 0.0 || g.y < 0.0 || g.x >= cells2.x || g.y >= cells2.y) return 0.0;
	int id = int(texture(words, (floor(g) + 0.5) / cells2).r * 255.0 + 0.5);
	vec2 e = fwidth(g) * 0.25;
	return 0.25 * (dots(id, fract(g) + vec2(e.x, e.y)) + dots(id, fract(g) + vec2(-e.x, e.y)) + dots(id, fract(g) + vec2(e.x, -e.y)) + dots(id, fract(g) + vec2(-e.x, -e.y)));
}

vec3 shop_page(vec2 uv) {
	vec3 c = vec3(0.965, 0.955, 0.93);
	vec3 ink = vec3(0.13, 0.15, 0.17), red = vec3(0.86, 0.33, 0.16);
	vec2 a = vec2(1.8, 1.0);                                  // the page is this much wider than high
	if (uv.y < 0.11) {                                        // a head with a basket, and what lies in it
		c = red;
		vec2 p = (uv - vec2(0.945, 0.058)) * a;
		float b = max(step(abs(p.y - 0.008), 0.018) * step(abs(p.x), 0.036 - 0.4 * max(p.y, 0.0)), bar(p, vec2(-0.036, -0.010), vec2(-0.056, -0.026), 0.004));
		c = mix(c, vec3(1.0), b);
		c = mix(c, vec3(1.0), disc((uv - vec2(0.05, 0.055)) * a, vec2(0.0), vec2(0.026)) - disc((uv - vec2(0.053, 0.050)) * a, vec2(0.0), vec2(0.015)));
		c = mix(c, red * 1.25, step(0.10, uv.x) * step(uv.x, 0.86) * step(0.035, uv.y) * step(uv.y, 0.080));
	}
	for (int i = 0; i < 3; i++) {
		vec2 mid = vec2(0.19 + 0.31 * float(i), 0.375);
		vec2 q = (uv - mid) * a;
		bool mine = abs(pick - float(i)) < 0.5;
		float r = length(max(abs(q) - vec2(0.235, 0.205), 0.0));
		if (r < 0.020) c = mine ? vec3(1.0) : vec3(0.985, 0.98, 0.965);
		if (r < 0.028 && r >= 0.020 - (mine ? 0.006 : 0.0)) c = mine ? red : vec3(0.84, 0.82, 0.78);
		if (r < 0.014) c = picture(int(goods[i] + 0.5), vec2(q.x, -q.y) * (mine ? 1.95 : 2.2), c);
	}
	vec2 g = (uv - vec2(0.045, 0.655)) / vec2(0.91, 0.27) * WIDE;
	float t = letters(g, WIDE);
	c = mix(c, ink, t);
	vec2 b = (uv - vec2(0.5, 0.945)) * a;                    // the button
	float edge = length(max(abs(b) - vec2(0.76, 0.018), 0.0));
	if (edge < 0.016) {
		c = vec3(0.88, 0.86, 0.82);
		if (thanks > 0.5 || (b.x + 0.776) / 1.552 < fill) c = vec3(0.22, 0.60, 0.33);
	}
	if (thanks > 0.0) {
		vec2 k = (uv - vec2(0.5, 0.36)) * a;
		float s = 0.12 + 0.05 * thanks;
		c = mix(c, vec3(0.22, 0.60, 0.33), disc(k, vec2(0.0), vec2(s * 1.35)) * thanks);
		c = mix(c, vec3(1.0), max(bar(k, vec2(-0.09, 0.005), vec2(-0.025, 0.07), 0.018), bar(k, vec2(-0.025, 0.07), vec2(0.10, -0.07), 0.018)) * thanks);
	}
	return c;
}

#include "res://shaders/props/call_page.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec3 c = vec3(0.93, 0.94, 0.92);
	if (call > 0.5) c = call_page(uv, game_time);
	else if (shop > 0.5) c = shop_page(uv);
	else if (uv.x < 0.20) {              // the list of other letters
		c = vec3(0.16, 0.23, 0.26);
		float row = floor(uv.y * 9.0), f = fract(uv.y * 9.0);
		if (row > 0.0) c = mix(c, vec3(0.42, 0.52, 0.55), step(0.02, uv.x) * step(uv.x, 0.10 + 0.06 * fract(row * 0.37)) * step(0.30, f) * step(f, 0.42));
		if (row == 2.0) c += 0.05;
	} else {
		vec2 p = vec2((uv.x - 0.235) / 0.74, (uv.y - 0.13) / 0.82);
		if (uv.y < 0.085) c = vec3(0.80, 0.84, 0.83);
		c = mix(c, vec3(0.20, 0.48, 0.42), step(length(max(abs((uv - vec2(0.93, 0.043)) * vec2(1.8, 1.0)) - vec2(0.05, 0.012), 0.0)), 0.010));
		if (p.x >= 0.0 && p.x < 1.0 && p.y >= 0.0 && p.y < 1.0) {
			vec2 g = p * cells;
			int id = int(texture(page, (floor(g) + 0.5) / cells).r * 255.0 + 0.5);
			// four samples, so that small letters do not flicker
			float ink = 0.0;
			vec2 e = fwidth(g) * 0.25;
			ink += dots(id, fract(g) + vec2(e.x, e.y)) + dots(id, fract(g) + vec2(-e.x, e.y)) + dots(id, fract(g) + vec2(e.x, -e.y)) + dots(id, fract(g) + vec2(-e.x, -e.y));
			c = mix(c, vec3(0.10, 0.13, 0.15), ink * 0.25);
			vec2 k = g - cursor;
			if (k.x >= 0.0 && k.x < 0.18 && k.y >= 0.0 && k.y < 0.9 && fract(game_time * 1.1) < 0.55) c = vec3(0.05);
		}
		if (sent > 0.0) {                  // off it goes
			vec2 q = (uv - vec2(0.60, 0.50)) * vec2(1.8, 1.0);
			c = mix(c, vec3(0.97), 0.92 * sent);
			vec2 fly = q - vec2(0.9, -0.55) * (1.0 - sent) * 1.2;
			float a = max(max(-fly.x - 0.16, fly.y - fly.x * 0.42 - 0.02), -fly.y + fly.x * -0.10 - 0.055);
			c = mix(c, vec3(0.20, 0.48, 0.42), step(a, 0.0) * step(-0.16, fly.x) * step(fly.x, 0.17));
		}
	}
	if (ring > 0.01) c = ring_card(uv, c, game_time);
	ALBEDO = vec3(0.02);
	EMISSION = pow(c, vec3(2.2)) * 0.40 * on;
	ROUGHNESS = 0.35;
	SPECULAR = 0.3;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, wn), 1.0);
		RADIANCE = IRRADIANCE;
	}
}
