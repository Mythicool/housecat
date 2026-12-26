shader_type spatial;
render_mode blend_mix, depth_draw_always, specular_schlick_ggx;
// A drop of water as big as a bucket: what lies behind it stands on its head in it, and the bright cracks hang in it as small windows.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D screen_map : hint_screen_texture, filter_linear_mipmap, repeat_disable;

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL), look = normalize(wp - CAMERA_POSITION_WORLD);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 behind = textureLod(screen_map, clamp(SCREEN_UV - NORMAL.xy * vec2(0.09, -0.09), 0.0, 1.0), 1.5).rgb;
	ALBEDO = vec3(0.0);
	EMISSION = behind * vec3(0.90, 0.96, 0.97) * (1.0 - edge * 0.7);
	ROUGHNESS = 0.03;
	SPECULAR = 0.5;
	IRRADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	RADIANCE = vec4(cave_mirror(wp, reflect(look, wn), 0.03), 1.0);
}
