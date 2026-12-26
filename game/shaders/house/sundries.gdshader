shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

uniform int product = 0;

// The cartons have a 2:3 face. On the tins the artwork follows the
// curvature of the body, stopping short of the vertical joining seam.
vec3 powder(vec2 p, float aa) {
	vec3 pine = vec3(0.013, 0.086, 0.059);
	vec3 cream = vec3(0.975, 0.906, 0.734);
	vec3 orange = vec3(0.86, 0.255, 0.035);
	vec3 c = mix(orange, cream, pk_ink(pk_rect(p + vec2(0.0, 8.0), vec2(41.0, 55.0), 9.5), aa));
	float rail = abs(pk_rect(p + vec2(0.0, 8.0), vec2(38.0, 52.0), 7.0)) - 0.79;
	c = mix(c, pine, pk_ink(rail, aa));
	c = mix(c, pine, pk_type(p + vec2(0.0, 42.0), 3.140, aa, 4, // LOOM
			ivec4(12, 15, 15, 13), ivec4(0), ivec4(0)));
	vec2 q = p + vec2(0.0, 4.5);
	float r = length(q);
	c = mix(c, orange, pk_ink(r - 24.0, aa));
	c = mix(c, pine, pk_ink(abs(r - 24.0) - 0.95, aa));
	// Three rolling waves cross the sun, clipped to the roundel.
	float wave = q.y - sin(q.x * 0.212) * 2.3;
	c = mix(c, pine, pk_ink(max(r - 24.0, -wave), aa));
	float stripe = min(abs(wave - 4.1), abs(wave - 12.0)) - 1.32;
	c = mix(c, cream, pk_ink(max(r - 22.0, stripe), aa));
	vec2 star = q + vec2(2.0, 12.7);
	float shine = sqrt(abs(star.x)) + sqrt(abs(star.y));
	c = mix(c, cream, pk_ink(shine - 3.16, aa * 0.28));
	c = mix(c, pine, pk_type(p - vec2(0.0, 32.5), 1.195, aa, 11, // WASH POWDER
			ivec4(23, 1, 19, 8), ivec4(0, 16, 15, 23), ivec4(4, 5, 18, 0)));
	return mix(c, pine, pk_type(p - vec2(0.0, 58.5), 1.500, aa, 4, // 1 KG
			ivec4(28, 0, 11, 7), ivec4(0), ivec4(0)));
}

vec3 lamp_box(vec2 p, float aa) {
	vec3 midnight = vec3(0.012, 0.035, 0.092);
	vec3 gold = vec3(0.98, 0.55, 0.095);
	vec3 sheet = vec3(0.974, 0.883, 0.692);
	vec3 c = mix(midnight, gold, pk_ink(22.0 + 0.11 * p.x - p.y, aa));
	c = mix(c, sheet, pk_type(p + vec2(0.0, 59.0), 2.340, aa, 4, // GLOW
			ivec4(7, 12, 15, 23), ivec4(0), ivec4(0)));
	vec2 q = p + vec2(0.0, 21.5);
	float r = length(q);
	float a = atan(q.y, q.x + 0.0001) * 16.0 / TAU;
	float ray = max(abs(fract(a + 0.5) - 0.5) * 8.0 - 0.48, abs(r - 25.4) - 3.45);
	c = mix(c, gold, pk_ink(max(ray, q.y - 12.0), aa));
	float glass = min(r - 18.2, pk_rect(q - vec2(0.0, 14.0), vec2(9.6, 10.8), 3.9));
	c = mix(c, gold, pk_ink(glass, aa));
	vec2 f = vec2(abs(q.x), q.y);
	float filament = min(pk_line(f, vec2(3.1, 23.1), vec2(7.5, -1.1)), pk_line(f, vec2(7.5, -1.1), vec2(0.0, 4.36)));
	c = mix(c, midnight, pk_ink(filament - 0.99, aa));
	float thread = max(abs(q.x) - 8.6, abs(q.y - 31.0) - 5.8);
	float serration = abs(fract((q.y + q.x * 0.12) / 4.1 + 0.5) - 0.5) * 4.1;
	c = mix(c, sheet, pk_ink(max(thread, serration - 1.13), aa));
	c = mix(c, midnight, pk_type(p - vec2(0.0, 39.0), 2.140, aa, 4, // WARM
			ivec4(23, 1, 18, 13), ivec4(0), ivec4(0)));
	return mix(c, midnight, pk_type(p - vec2(0.0, 57.0), 1.380, aa, 6, // 2700 K
			ivec4(29, 34, 27, 27), ivec4(0, 11, 0, 0), ivec4(0)));
}

vec3 round_tin(vec2 p, float aa) {
	bool sewing = product == 3;
	vec3 lacquer = sewing ? vec3(0.014, 0.144, 0.163) : vec3(0.247, 0.026, 0.019);
	vec3 gilt = vec3(0.895, 0.497, 0.145);
	vec3 linen = vec3(0.992, 0.877, 0.62);
	float keyline = abs(pk_rect(p, vec2(44.0, 26.0), 5.0)) - 0.77;
	vec3 c = mix(lacquer, gilt, pk_ink(keyline, aa));
	if (sewing) {
		vec2 q = p + vec2(0.0, 9.4);
		float radius = length(q);
		c = mix(c, linen, pk_ink(radius - 11.0, aa));
		float holes = length(abs(q) - vec2(2.67)) - 1.56;
		c = mix(c, lacquer, pk_ink(min(abs(radius - 8.6) - 0.48, holes), aa));
		float stitch = max(abs(q.y - 1.82 * sin(q.x * 0.26)) - 0.86, abs(fract(q.x / 6.35) - 0.50) * 6.35 - 2.08);
		c = mix(c, gilt, pk_ink(max(max(stitch, 13.0 - abs(q.x)), abs(q.x) - 37.0), aa));
		return mix(c, linen, pk_type(p - vec2(0.0, 13.4), 1.880, aa, 6, // SEWING
			ivec4(19, 5, 23, 9), ivec4(14, 7, 0, 0), ivec4(0)));
	}
	vec2 q = p + vec2(0.0, 9.2);
	float arc = abs(length(q * vec2(0.86, 1.0)) - 11.25) - 0.72;
	float sun = length(q) - 7.3 + 2.07 * cos(5.0 * atan(q.x + 0.0001, q.y));
	float bar = pk_rect(vec2(abs(q.x) - 26.6, q.y), vec2(9.6, 0.7), 0.62);
	c = mix(c, gilt, pk_ink(min(bar, min(arc, sun)), aa));
	return mix(c, linen, pk_type(p - vec2(0.0, 13.4), 1.840, aa, 6, // POLISH
			ivec4(16, 15, 12, 9), ivec4(19, 8, 0, 0), ivec4(0)));
}

void fragment() {
	vec3 flat_n = NORMAL;
	vec2 p = (UV - 0.5) * vec2(100.0, product < 2 ? 150.0 : 62.0);
	float aa = max(0.035, 0.50 * length(fwidth(p)));
	vec3 c;
	if (product == 0) c = powder(p, aa);
	else if (product == 1) c = lamp_box(p, aa);
	else c = round_tin(p, aa);
	vec2 sheet = floor(p * vec2(6.44, 9.5));
	float fibre = fract(52.982 * fract(dot(sheet, vec2(0.067, 0.00584)))) - 0.5;
	ALBEDO = c * (1.0 + 0.087 * fibre * (1.0 - smoothstep(0.14, 0.4, aa)));
	ROUGHNESS = product < 2 ? 0.66 : 0.39;
	SPECULAR = product < 2 ? 0.28 : 0.43;
	METALLIC = product < 2 ? 0.0 : 0.23;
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
