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
// a..z . , - ? ! ' ; ] =   six rows of five dots, the first dot is the highest of 30 bits
const uint GLYPH[36] = uint[36](0u, 0x74A4Du, 0x210F463Eu, 0x7420Eu, 0x217C62Fu, 0xE8FE0Eu, 0xC8F2108u, 0xF8BC2Eu, 0x210F4631u, 0x806108Eu, 0x4030A4Cu, 0x212A6292u, 0x1842108Eu, 0xD56B5u, 0xF4631u, 0x7462Eu, 0x1E8FA10u, 0xF8BC21u, 0xB6210u, 0xF8383Eu, 0x108F2106u, 0x8C62Fu, 0x8C544u, 0x8D6AAu, 0x8A951u, 0x118BC2Eu, 0xF891Fu, 0x4u, 0x88u, 0x3800u, 0x1D111004u, 0x8421004u, 0x8400000u, 0x400088u, 0xC210846u, 0xF83E0u);

float dots(int g, vec2 q) {          // q: 0..1 in the cell
	vec2 d = q * vec2(6.0, 9.0) - vec2(0.0, 1.0);
	if (d.x < 0.0 || d.x >= 5.0 || d.y < 0.0 || d.y >= 6.0 || g <= 0) return 0.0;
	int bit = 29 - (int(d.y) * 5 + int(d.x));
	return float((GLYPH[min(g, 35)] >> uint(bit)) & 1u);
}

void fragment() {
	vec2 uv = UV;
	vec3 c = vec3(0.93, 0.94, 0.92);
	if (uv.x < 0.20) {                   // the list of other letters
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
