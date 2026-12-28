shader_type spatial;
#include "res://shaders/depot/steel_light.gdshaderinc"
global uniform vec4 cat_pos;
uniform bool floating = false;

void vertex() {
	if (floating) {
		vec3 centre = MODEL_MATRIX[3].xyz;
		float r = length(centre.xz - cat_pos.xz);
		float near_cat = (1.0 - smoothstep(0.08, 0.46, r)) * (1.0 - smoothstep(0.3, 0.68, abs(cat_pos.y - centre.y)));
		float hump = mix(0.14, -0.093, smoothstep(0.9, 1.1, cat_pos.y));
		VERTEX += transpose(mat3(MODEL_MATRIX)) * vec3(0.0, hump * near_cat, 0.0);
	}
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	ALBEDO = COLOR.rgb * (0.79 + wn.y * 0.16);
	ROUGHNESS = 0.84;
	BACKLIGHT = COLOR.rgb * 0.18;
	IRRADIANCE = vec4(hall_light(wp, wn), 1.0);
	RADIANCE = vec4(hall_mirror(wp, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn), 0.84), 1.0);
}
