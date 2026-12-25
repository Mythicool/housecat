shader_type spatial;
// Milk glass: shows what is behind it as a soft blur.
render_mode unshaded, cull_disabled;
#include "res://shaders/house/gi.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(0.93, 0.97, 0.96, 1.0);
uniform vec2 tile = vec2(0.5);
uniform float gain = 12.0;
uniform float blur = 5.0;

void fragment() {
	vec4 r = texture(tex_relief, UV / tile);
	vec3 s = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		float a = float(i) * 1.0472 + 0.5;
		s += textureLod(screen, SCREEN_UV + vec2(cos(a), sin(a)) * 0.022 * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0), blur).rgb;
	}
	ALBEDO = web_lin4(tint).rgb * 0.18;
	EMISSION = web_lin3(s / 6.0) * web_lin4(tint).rgb * 0.82;
	ROUGHNESS = 0.35 + 0.2 * r.z;
	SPECULAR = 0.5;
	WEB_LIGHT
}
