// Printed words out of strokes, on a plate, on a screen or straight on a wall. UV 0..1 over the whole plate, size in metres. See Steel.words.
#include "res://shaders/depot/steel_light.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"
uniform sampler2D wear_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec4 letters[24];           // one letter each: 1..26, 27..36 the digits, 37 dot, 38 dash, 39 colon, 40 slash, 41 arrow up
uniform ivec4 rows = ivec4(1, 0, 0, 0);          // number of rows, letters of the longest row
uniform vec2 size = vec2(0.4, 0.1);
uniform vec4 ink : source_color = vec4(0.05, 0.05, 0.05, 1.0);
uniform vec4 back : source_color = vec4(0.8, 0.8, 0.78, 1.0);
uniform float glow = 0.0;            // above 0: a screen, the letters are light
uniform float worn = 0.3;
uniform float space = 0.10;          // free rim, as a share of the smaller side

float sign_of(vec2 q, int glyph) {
	if (glyph == 38) return pk_line(q, vec2(0.4, 2.5), vec2(2.6, 2.5));
	if (glyph == 39) return min(length(q - vec2(1.5, 1.3)), length(q - vec2(1.5, 3.7)));
	if (glyph == 40) return pk_line(q, vec2(0.3, 5.0), vec2(2.7, 0.0));
	if (glyph == 41) return min(pk_line(q, vec2(1.5, 0.2), vec2(1.5, 5.0)), min(pk_line(q, vec2(1.5, 0.2), vec2(0.2, 1.8)), pk_line(q, vec2(1.5, 0.2), vec2(2.8, 1.8))));
	float d = 10.0;
	vec2 prev = vec2(0.0);
	for (int j = 0; j < 12; j++) {
		int code = (pk_paths[glyph - 1][j / 3] >> (16 - (j % 3) * 8)) & 255;
		if (code == 127) break;
		vec2 v = vec2(float((code >> 4) & 7), float(code & 15)) * 0.5;
		if (j > 0 && code < 128) d = min(d, pk_line(q, prev, v));
		prev = v;
	}
	return d;
}

void fragment() {
	vec2 p = (UV - 0.5) * size, room = size - 2.0 * space * min(size.x, size.y);
	float unit = min(room.x / (4.6 * float(rows.y) - 1.6), room.y / (7.6 * float(rows.x) - 2.6));
	float aa = max(length(fwidth(p)) * 0.6 / unit, 0.02), on = 0.0;
	float line = p.y / unit + (7.6 * float(rows.x) - 2.6) * 0.5;
	int row = int(floor((line + 1.3) / 7.6));
	if (row >= 0 && row < rows.x) {
		int first = 0, count = 0;
		// each row stands in the middle: a row ends with 63
		for (int i = 0, r = 0; i < 96; i++) {
			int g = letters[i / 4][i % 4];
			if (g == 63) { r++; if (r > row) break; first = i + 1; count = 0; }
			else if (r == row) count++;
		}
		float x = p.x / unit + (4.6 * float(count) - 1.6) * 0.5 + 0.8;
		int i = int(floor(x / 4.6));
		if (i >= 0 && i < count) {
			int g = letters[(first + i) / 4][(first + i) % 4];
			if (g > 0) on = pk_ink(sign_of(vec2(x - 4.6 * float(i) - 0.8, line - 7.6 * float(row)), g) - 0.46, aa);
		}
	}
	vec4 m = texture(wear_map, UV * size / 0.9 + size.x * 3.1);
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL), look = normalize(mat3(INV_VIEW_MATRIX) * VERTEX);
	on *= 1.0 - worn * smoothstep(0.55, 0.80, m.r) * (1.0 - step(0.001, glow));
	float ro = glow > 0.0 ? 0.12 : 0.46 + 0.2 * m.g;
#ifdef BARE
	if (on < 0.02) discard;
	ALPHA = on * 0.94;
	ALBEDO = ink.rgb * mix(0.85, 1.1, m.a);
#else
	vec3 a = mix(back.rgb * mix(0.86, 1.04, m.g), ink.rgb, on);
	a *= 1.0 - 0.35 * worn * smoothstep(0.55, 0.95, m.g);
	ALBEDO = glow > 0.0 ? vec3(0.004) : a;
	if (glow > 0.0) {
		float raster = 0.86 + 0.14 * cos(UV.y * size.y * 2513.0) * smoothstep(0.6, 0.2, fwidth(UV.y * size.y * 400.0));
		vec2 rim = min(UV, 1.0 - UV) * size;
		float in_ = smoothstep(0.0, 0.02, min(rim.x, rim.y));
		EMISSION = (ink.rgb * on + back.rgb * 0.05 + ink.rgb * 0.018) * glow * raster * in_;
	}
#endif
	ROUGHNESS = ro;
	SPECULAR = 0.5;
	IRRADIANCE = vec4(hall_light(wp, wn), 1.0);
	RADIANCE = vec4(hall_mirror(wp, reflect(look, wn), ro), 1.0);
}
