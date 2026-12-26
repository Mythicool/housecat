shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

// Project the label on each side of the oval moulding in bottle space.
uniform int blend_id = 0;
varying vec3 mm;

void vertex() {
	mm = VERTEX * 1000.0;
	COLOR.rgb = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
}

vec3 fern_print(vec2 p, bool front, float aa) {
	vec3 cream = vec3(0.95, 0.87, 0.70);
	vec3 ink = vec3(0.026, 0.078, 0.050);
	vec3 sprout = vec3(0.20, 0.34, 0.132);
	vec3 foil = vec3(0.82, 0.46, 0.15);
	if (blend_id == 1) {
		ink = vec3(0.122, 0.043, 0.023);
		sprout = vec3(0.60, 0.21, 0.056);
	} else if (blend_id == 2) {
		ink = vec3(0.040, 0.078, 0.122);
		sprout = vec3(0.084, 0.335, 0.362);
	}
	vec3 c = mix(cream, ink, pk_ink(28.0 - p.y, aa));
	float rule = abs(pk_rect(p, vec2(21.6, 45.3), 5.9)) - 0.33;
	c = mix(c, foil, pk_ink(rule, aa));
	float title = pk_type(p - vec2(0.00, -34.00), 1.560, aa, 4, // FERN
			ivec4(6, 5, 18, 14), ivec4(0), ivec4(0));
	c = mix(c, ink, title);
	if (front) {
		vec2 q = p - vec2(0.0, -9.0);
		c = mix(c, foil, pk_ink(abs(length(q) - 16.65) - 0.48, aa));
		c = mix(c, mix(cream, foil, 0.38), pk_ink(length(q) - 15.45, aa));
		c = pk_sprig(c, q, ink, sprout, aa);
		float product = 0.0;
		if (blend_id == 0) {
			product = pk_type(p - vec2(0.00, 18.00), 0.990, aa, 7, // SHAMPOO
			ivec4(19, 8, 1, 13), ivec4(16, 15, 15, 0), ivec4(0));
		} else if (blend_id == 1) {
			product = pk_type(p - vec2(0.00, 18.00), 0.715, aa, 11, // CONDITIONER
			ivec4(3, 15, 14, 4), ivec4(9, 20, 9, 15), ivec4(14, 5, 18, 0));
		} else {
			product = pk_type(p - vec2(0.00, 18.00), 0.847, aa, 9, // BODY WASH
			ivec4(2, 15, 4, 25), ivec4(0, 23, 1, 19), ivec4(8, 0, 0, 0));
		}
		c = mix(c, ink, product);
	} else {
		// Two paragraphs of fine print and a scan strip.
		float y = p.y + 22.0;
		float row = floor(y / 3.0);
		float lines = max(abs(mod(y, 3.0) - 1.5) - 0.43, abs(y - 18.0) - 17.0);
		lines = max(lines, abs(p.x) - 16.3 + (mod(row, 6.0) > 4.5 ? 6.0 : 0.0));
		c = mix(c, ink, 0.56 * pk_ink(lines, aa));
		c = mix(c, ink, pk_barcode(p - vec2(0.0, 20.0), vec2(13.5, 4.0), aa));
	}
	return mix(c, cream, pk_type(p - vec2(0.00, 36.00), 0.820, aa, 6, // 300 ML
			ivec4(30, 27, 27, 0), ivec4(13, 12, 0, 0), ivec4(0)));
}

void fragment() {
	vec3 flat_n = NORMAL;
	bool front = mm.z >= 0.0;
	vec2 p = vec2(front ? mm.x : -mm.x, 82.0 - mm.y);
	float aa = max(0.02, 0.56 * length(fwidth(p)));
	float label = pk_ink(pk_rect(p, vec2(23.5, 48.0), 7.25), aa);
	vec3 col = COLOR.rgb;
	if (label > 0.0) col = mix(col, fern_print(p, front, aa), label);
	ALBEDO = col;
	ROUGHNESS = mix(0.31, 0.57, label);
	SPECULAR = 0.38;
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
