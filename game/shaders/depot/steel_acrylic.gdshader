shader_type spatial;
// Clear plastic, as of the tube under the roof: one sees its rims, its scratches and what it mirrors, and hardly the sheet itself.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/depot/steel_light.gdshaderinc"
uniform sampler2D wear_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(0.80, 0.90, 0.92, 1.0);
uniform float clear = 0.90;

void fragment() {
	vec4 m = texture(wear_map, UV / 1.1);
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL), wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * n);
	float side = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 4.0);
	float haze = m.b * 0.30 + smoothstep(0.5, 0.95, m.g) * 0.07;
	vec3 mirror = hall_mirror(wp, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn), 0.10);
	float share = 0.04 + 0.90 * side;
	ALBEDO = tint.rgb * 0.7;
	ROUGHNESS = 0.10 + 0.4 * m.b;
	SPECULAR = 0.5;
	NORMAL = n;
	EMISSION = mirror * share * 0.8;
	IRRADIANCE = vec4(hall_light(wp, wn), 1.0);
	RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	ALPHA = clamp(1.0 - clear + 0.62 * side + haze, 0.0, 0.92);
}
