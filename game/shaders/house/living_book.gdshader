shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Spines and covers of books. UV: whole part of x = number of the book, rest = place across the back (0..1), y = place along it in units of its width.
// COLOR: cloth, its alpha: height over width / 64, plus 0.5 for a cloth binding.
// Every number gives another design: bands, a title in made-up letters that run along the back, the name of the author, a sign of the publisher.
#include "res://shaders/house/gi.gdshaderinc"
uniform sampler2D tex_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;      // linen
uniform sampler2D tex_relief : filter_linear_mipmap_anisotropic, repeat_enable;
varying flat float id;
varying float tall;
varying float hard;                    // 1 cloth binding, 0 paperback

void vertex() {
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
	id = floor(UV.x + 0.001);
	hard = step(0.5, COLOR.a);
	tall = (COLOR.a - 0.5 * hard) * 64.0;
}

float rnd(float a, float b) { return fract(sin(a * 91.7 + b * 47.3) * 43758.5453); }

// one line of made-up letters: strokes in cells. p: x along the line in letters, y 0..1 over the height
float words(vec2 p, float seed, float count) {
	if (p.x < 0.0 || p.x > count || p.y < 0.0 || p.y > 1.0) return 0.0;
	float n = floor(p.x);
	if (rnd(n, seed) < 0.16 && n > 1.0) return 0.0;             // gap between two words
	vec2 f = vec2(fract(p.x) * 1.28, p.y);
	if (f.x > 1.0) return 0.0;
	float k = floor(rnd(n, seed + 3.0) * 8.0);
	vec2 a = abs(f - 0.5);
	float w = 0.105;
	float left = step(f.x, w * 1.4), right = step(1.0 - w * 1.4, f.x), low = step(f.y, w), high = step(1.0 - w, f.y), mid = step(a.y, w * 0.5), post = step(a.x, w * 0.7);
	float ring = step(0.5 - w * 1.4, length(a * vec2(1.0, 0.98))) * step(length(a * vec2(1.0, 0.98)), 0.51);
	float slant = step(abs(f.x - f.y), w), back = step(abs(f.x - 1.0 + f.y), w);
	if (k < 1.0) return max(left, max(low, max(high * step(f.x, 0.9), mid * step(f.x, 0.7))));
	if (k < 2.0) return ring;
	if (k < 3.0) return max(left, max(right, mid));
	if (k < 4.0) return max(high, post);
	if (k < 5.0) return max(slant, max(left, right));
	if (k < 6.0) return max(max(left, high), max(mid, right * step(0.5, f.y)));
	if (k < 7.0) return max(ring * step(f.x, 0.8), 0.0);
	return max(left, low);
}

void fragment() {
	vec2 p = vec2(fract(UV.x), UV.y);
	float a = rnd(id, 1.0), b = rnd(id, 2.0), c = rnd(id, 3.0), d = rnd(id, 4.0);
	vec3 base = COLOR.rgb;
	vec4 cloth = texture(tex_col, vec2(p.x, p.y) * 0.18);
	vec2 weave = (texture(tex_relief, vec2(p.x, p.y) * 0.18).xy * 2.0 - 1.0);
	base *= mix(1.0, cloth.g * 1.25, 0.65 * hard);
	// ink: gold or cream on dark books, dark on pale ones
	float light = dot(base, vec3(0.3, 0.6, 0.1));
	vec3 ink = light > 0.20 ? mix(vec3(0.03, 0.03, 0.04), vec3(0.25, 0.03, 0.02), step(0.7, c)) : mix(vec3(0.62, 0.42, 0.15), vec3(0.72, 0.68, 0.58), step(0.45, c));
	float gold = light > 0.20 ? 0.0 : (1.0 - step(0.45, c)) * hard;
	float mark = 0.0, field = 0.0;
	float y = p.y / tall;                                            // 0 top .. 1 bottom
	float px = max(fwidth(p.y), 0.0001);
	// bands across the back
	if (a < 0.62) {
		float at = 0.07 + 0.05 * b;
		mark = max(mark, step(abs(p.y - at * tall), 0.045) + step(abs(p.y - (at + 0.022) * tall), 0.018));
		mark = max(mark, step(abs(p.y - (1.0 - at) * tall), 0.045));
	}
	if (a > 0.45 && a < 0.75) field = step(0.15, y) * step(y, 0.15 + 0.20 + 0.25 * b);      // a coloured field behind the title
	// title: runs down along the back on narrow books, stands across on thick ones
	float size = 0.26 + 0.20 * d;                                    // height of the letters over the width of the back
	float room = tall * 0.56;
	float letters = floor(room / (size * 0.72));
	float t = 0.0;
	if (tall > 3.4) {
		t = words(vec2((p.y - tall * 0.17) / (size * 0.72), 1.0 - (0.5 + (0.5 - p.x) / size)), id, min(letters, 9.0 + floor(14.0 * b)));
		t = max(t, words(vec2((p.y - tall * 0.78) / (0.20 * 0.72), 1.0 - (0.5 + (0.5 - p.x) / 0.20)), id + 50.0, min(floor(tall * 0.13 / (0.20 * 0.72)), 9.0)));
	} else {
		for (int i = 0; i < 3; i++) t = max(t, words(vec2((p.x - 0.14) / 0.135, 1.0 - (p.y - tall * 0.20 - float(i) * 0.24) / 0.17), id + float(i) * 7.0, 5.0 - float(i)));
		t = max(t, words(vec2((p.x - 0.22) / 0.10, 1.0 - (p.y - tall * 0.72) / 0.11), id + 40.0, 5.0));
	}
	t *= 1.0 - smoothstep(0.10, 0.45, px);                          // too far away to read: only a gray tone is left
	float gray = smoothstep(0.10, 0.45, px) * 0.32 * step(0.2, p.x) * step(p.x, 0.8) * step(0.17, y) * step(y, 0.62);
	mark = max(mark, max(t, gray));
	mark = max(mark, step(length((p - vec2(0.5, tall * 0.945)) * vec2(1.0, 1.0)), 0.13) * step(0.4, d));
	vec3 other = mix(base * 0.35, vec3(0.75, 0.70, 0.58), step(0.5, d)) ;
	base = mix(base, other, field * 0.85);
	if (field > 0.5) ink = mix(ink, d < 0.5 ? vec3(0.70, 0.62, 0.45) : vec3(0.05), 1.0);
	// rubbed edges and faded ends
	float rub = smoothstep(0.86, 1.0, abs(p.x - 0.5) * 2.0) + smoothstep(0.035, 0.0, y) + smoothstep(0.97, 1.0, y);
	base = mix(base, mix(base, vec3(0.55, 0.50, 0.42), 0.45), clamp(rub, 0.0, 1.0) * (0.4 + 0.6 * b));
	ALBEDO = mix(base, ink, clamp(mark, 0.0, 1.0));
	METALLIC = gold * clamp(mark, 0.0, 1.0) * 0.6;
	ROUGHNESS = mix(mix(0.42, 0.85, hard), 0.38, gold * clamp(mark, 0.0, 1.0));
	SPECULAR = 0.4;
	NORMAL = normalize(NORMAL + (TANGENT * weave.x + BINORMAL * weave.y) * 0.25 * hard);
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec4 irr, rad;
		gi_all(wp, wn, wn, normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), ROUGHNESS, irr, rad);
		IRRADIANCE = irr;
		RADIANCE = rad;
	}
}
