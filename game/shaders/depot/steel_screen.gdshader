shader_type spatial;
// A screen that is on but shows nothing yet: a soft even light behind dusty glass. UV in metres.
#include "res://shaders/depot/steel_light.gdshaderinc"
uniform sampler2D wear_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(0.25, 0.85, 1.0, 1.0);
uniform float power = 1.4;
global uniform float game_time;

void fragment() {
	vec4 m = texture(wear_map, UV / 0.8);
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	float raster = 0.9 + 0.1 * cos(UV.y * 2513.0) * smoothstep(0.6, 0.2, fwidth(UV.y * 400.0));
	ALBEDO = vec3(0.004);
	ROUGHNESS = 0.12 + 0.3 * m.g;
	EMISSION = tint.rgb * COLOR.rgb * power * raster * (0.94 + 0.06 * sin(game_time * 1.7 + UV.y * 9.0)) * mix(1.0, 0.8, m.b);
	IRRADIANCE = vec4(hall_light(wp, wn), 1.0);
	RADIANCE = vec4(hall_mirror(wp, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn), 0.12), 1.0);
}
