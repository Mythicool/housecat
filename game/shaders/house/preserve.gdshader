shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

uniform int product = 0;

// A screen-printed pantry label. UV spans the arc of the jar in millimetres.
float nameplate(vec2 p, float aa) {
	if (product == 0) return pk_type(p, 2.150, aa, 5, // FLOUR
			ivec4(6, 12, 15, 21), ivec4(18, 0, 0, 0), ivec4(0));
	if (product == 1) return pk_type(p, 2.150, aa, 5, // SUGAR
			ivec4(19, 21, 7, 1), ivec4(18, 0, 0, 0), ivec4(0));
	if (product == 2) return pk_type(p, 2.150, aa, 4, // RICE
			ivec4(18, 9, 3, 5), ivec4(0), ivec4(0));
	if (product == 3) return pk_type(p, 2.150, aa, 4, // OATS
			ivec4(15, 1, 20, 19), ivec4(0), ivec4(0));
	if (product == 4) return pk_type(p, 2.150, aa, 5, // PASTA
			ivec4(16, 1, 19, 20), ivec4(1, 0, 0, 0), ivec4(0));
	if (product == 5) return pk_type(p, 1.850, aa, 6, // COFFEE
			ivec4(3, 15, 6, 6), ivec4(5, 5, 0, 0), ivec4(0));
	if (product == 6) return pk_type(p, 2.150, aa, 3, // TEA
			ivec4(20, 5, 1, 0), ivec4(0), ivec4(0));
	if (product == 7) return pk_type(p, 2.150, aa, 4, // SALT
			ivec4(19, 1, 12, 20), ivec4(0), ivec4(0));
	if (product == 8) return pk_type(p, 2.150, aa, 5, // BEANS
			ivec4(2, 5, 1, 14), ivec4(19, 0, 0, 0), ivec4(0));
	if (product == 9) return pk_type(p, 1.586, aa, 7, // LENTILS
			ivec4(12, 5, 14, 20), ivec4(9, 12, 19, 0), ivec4(0));
	if (product == 10) return pk_type(p, 2.150, aa, 4, // NUTS
			ivec4(14, 21, 20, 19), ivec4(0), ivec4(0));
	if (product == 11) return pk_type(p, 2.150, aa, 4, // CORN
			ivec4(3, 15, 18, 14), ivec4(0), ivec4(0));
	return pk_type(p, 2.150, aa, 4, // SODA
			ivec4(19, 15, 4, 1), ivec4(0), ivec4(0));
}

void fragment() {
	vec3 flat_n = NORMAL;
	vec2 p = (UV - 0.5) * vec2(75.8, 40.0);
	float aa = max(0.030, 0.47 * length(fwidth(p)));
	vec3 cream = vec3(0.935, 0.845, 0.653);
	vec3 ink = vec3(0.013, 0.034, 0.082);
	vec3 dye = product == 12 ? vec3(0.02, 0.30, 0.35) :
			(product % 3 == 0 ? vec3(0.57, 0.138, 0.059) :
			(product % 3 == 1 ? vec3(0.71, 0.355, 0.066) : vec3(0.034, 0.236, 0.145)));
	float border = pk_rect(p, vec2(35.6, 17.69), 4.65);
	vec3 c = mix(cream, ink, pk_ink(abs(border) - 0.51, aa));
	c = mix(c, dye, pk_ink(abs(border + 1.52) - 0.19, aa));
	// A three-leaf stamp sits between the two rules.
	vec2 q = vec2(abs(p.x), p.y + 10.3);
	float edge = pk_rect(q - vec2(18.1, 0.4), vec2(10.3, 0.35), 0.32);
	vec2 sprout = q - vec2(2.96, 0.75);
	sprout = mat2(vec2(0.84, 0.54), vec2(-0.54, 0.84)) * sprout;
	float stamp = min(length(sprout * vec2(0.50, 1.13)) - 1.42, length((q + vec2(0.0, 1.55)) * vec2(1.0, 0.53)) - 1.35);
	c = mix(c, dye, pk_ink(min(edge, stamp), aa));
	float title = nameplate(p, aa);
	c = mix(c, ink, title);
	if (product == 12) {
		c = mix(c, dye, pk_type(p - vec2(0.0, 11.5), 0.885, aa, 8, // CRYSTALS
			ivec4(3, 18, 25, 19), ivec4(20, 1, 12, 19), ivec4(0)));
	} else {
		vec2 bot = vec2(abs(p.x), p.y - 11.44);
		float rule = pk_rect(bot - vec2(18.15, 0.0), vec2(10.35, 0.31), 0.31);
		float petal = dot(abs(bot * vec2(0.6, 1.0)), vec2(1.0)) - 2.05;
		c = mix(c, dye, pk_ink(min(rule, petal), aa));
	}
	vec2 grid = floor(p * vec2(4.7, 7.4));
	float fleck = fract(52.982 * fract(dot(grid, vec2(0.067, 0.00584)))) - 0.5;
	ALBEDO = c * (1.0 + 0.090 * fleck * (1.0 - smoothstep(0.07, 0.4, aa)));
	ROUGHNESS = 0.68 - 0.20 * title;
	SPECULAR = 0.27;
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
