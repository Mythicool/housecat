shader_type canvas_item;
// The house as a cat sees it: red is only a dull yellow, blue stays, dark corners are lighter, and what is not in the middle does not matter.
uniform sampler2D picture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float amount = 0.0;
void fragment() {
	float far = smoothstep(0.22, 0.75, length((UV - 0.5) * vec2(1.25, 1.0)));
	vec3 c = textureLod(picture, SCREEN_UV, 2.4 * far * amount).rgb;
	float yellow = dot(c.rg, vec2(0.42, 0.58));
	vec3 cat = vec3(yellow * 1.02, yellow, mix(yellow, c.b, 0.85));
	cat = mix(vec3(dot(cat, vec3(0.30, 0.56, 0.14))), cat, 0.72);
	cat = pow(cat, vec3(0.80)) * (1.0 - 0.55 * far);
	COLOR = vec4(mix(c, cat, amount), 1.0);
}
