shader_type canvas_item;
// Between the game and a menu: the house gets soft and darker, like something you only see from the corner of your eye.
uniform sampler2D picture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float amount = 1.0;
uniform float side = 0.0;        // 1: only the left third is dark (title), 0: everything
void fragment() {
	vec2 s = SCREEN_PIXEL_SIZE * 3.0 * amount;
	float lod = 2.6 * amount * (1.0 - side);
	vec3 c = textureLod(picture, SCREEN_UV, lod).rgb * 0.36;
	c += (textureLod(picture, SCREEN_UV + s * vec2(1.7, 0.6), lod).rgb + textureLod(picture, SCREEN_UV + s * vec2(-1.7, -0.6), lod).rgb
		+ textureLod(picture, SCREEN_UV + s * vec2(-0.6, 1.7), lod).rgb + textureLod(picture, SCREEN_UV + s * vec2(0.6, -1.7), lod).rgb) * 0.16;
	if (side > 0.5) c = textureLod(picture, SCREEN_UV, 0.0).rgb;
	float dark = side > 0.5 ? 0.62 * smoothstep(0.52, 0.0, UV.x) : 0.50 + 0.18 * smoothstep(0.3, 0.8, length(UV - 0.5));
	COLOR = vec4(mix(c, vec3(0.035, 0.028, 0.03), dark * amount), 1.0);
}
