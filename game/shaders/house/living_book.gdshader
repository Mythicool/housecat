shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Spines and covers of books. UV: whole part of x = number of the book, rest = place across the back (0..1), y = place along it in units of its width.
// COLOR: cloth, its alpha: height over width / 64, plus 0.5 for a cloth binding.
// The titles and authors share a pen-drawn atlas with one row per line.
#include "res://shaders/house/gi.gdshaderinc"
uniform sampler2D tex_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;      // linen
uniform sampler2D tex_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D imprints : filter_linear_mipmap_anisotropic, repeat_disable;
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

// Sample neighbouring rows only in the margins. Fade away fine strokes
// before the lower mip levels can blend one book's title into the next.
float print_line(vec2 uv, float line) {
	vec2 pos = vec2(uv.x, (line + uv.y) / 128.0);
	float stroke = texture(imprints, pos).r;
	float edge = max(abs(uv.x - 0.5), abs(uv.y - 0.5));
	return stroke * (1.0 - smoothstep(0.42, 0.5, edge));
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
	if (a > 0.45 && a < 0.75) field = step(0.145, y) * step(y, 0.723);
	// At the shelf the top of the lettering points toward the right.
	// A shorter text block keeps the slim paperbacks in proportion.
	float height = clamp(tall * 0.073, 0.27, 0.67) * mix(0.77, 1.0, d);
	float span = min(tall * 0.573, 8.9);
	vec2 title = vec2(0.5 + (p.y - tall * 0.435) / span, 0.5 + (0.5 - p.x) / height);
	float t = print_line(title, mod(id * 37.0 + 7.0, 96.0));
	vec2 surname = vec2(0.5 + (p.x - 0.5) * 0.59, 0.5 + (p.y - tall * 0.820) / 0.213);
	t = max(t, print_line(surname, 96.0 + mod(id * 11.0 + floor(id / 32.0), 32.0)));
	t *= 1.0 - smoothstep(0.10, 0.45, px);                          // too far away to read: only a gray tone is left
	float gray = smoothstep(0.10, 0.45, px) * 0.32 * step(0.2, p.x) * step(p.x, 0.8) * step(0.17, y) * step(y, 0.62);
	mark = max(mark, max(t, gray));
	mark = max(mark, step(length((p - vec2(0.5, tall * 0.945)) * vec2(1.0, 1.0)), 0.13) * step(0.4, d));
	vec3 other = mix(base * 0.35, vec3(0.75, 0.70, 0.58), step(0.5, d)) ;
	base = mix(base, other, field * 0.85);
	if (field > 0.5) ink = mix(ink, d < 0.5 ? vec3(0.70, 0.62, 0.45) : vec3(0.05), 1.0);
	// rubbed edges and faded ends
	float rub = smoothstep(0.86, 1.0, abs(p.x - 0.5) * 2.0) + (1.0 - smoothstep(0.0, 0.035, y)) + smoothstep(0.97, 1.0, y);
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
