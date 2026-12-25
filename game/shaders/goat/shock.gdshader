shader_type spatial;
// A ring of pressed air: it only bends the picture behind it, with a thin bright and dark edge like hot air. age 0 .. 1, power: how strong.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/house/web_color.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
instance uniform float age : instance_index(0) = 0.0;
instance uniform float power : instance_index(1) = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float wave = 0.0;
	float slope = 0.0;
	for (int i = 0; i < 3; i++) {
		float at = 0.90 - float(i) * 0.19;
		float wide = 0.075 - 0.012 * float(i);
		float d = (r - at) / wide;
		float g = exp(-d * d) * (1.0 - 0.3 * float(i));
		wave += g;
		slope += -2.0 * d * g;
	}
	float fade = (1.0 - age) * (1.0 - age) * smoothstep(1.0, 0.94, r) * smoothstep(0.12, 0.42, r) * power;
	vec2 out_way = r > 0.001 ? p / r : vec2(0.0);
	vec3 n = normalize(vec3(out_way * slope * 0.5, 1.0));
	vec2 bend = vec2(out_way.x, -out_way.y) * slope * 0.052 * fade;
	bend.x *= VIEWPORT_SIZE.y / VIEWPORT_SIZE.x;
	vec3 c = web_lin3(textureLod(screen, clamp(SCREEN_UV + bend, vec2(0.002), vec2(0.998)), 0.0).rgb);
	ALBEDO = c * (1.0 + slope * 0.30 * fade) + vec3(0.10, 0.105, 0.11) * max(wave, 0.0) * fade * n.z;
	ALPHA = clamp((wave + abs(slope)) * fade * 4.0, 0.0, 1.0);
	WEB_OUT
}
