// Light goes a little way through skin, red the farthest: so the edge of every shadow is warm. The same as in shaders/human/skin.gdshader.
void light() {
	vec3 n = NORMAL, h = normalize(LIGHT + VIEW);
	float nl = dot(n, LIGHT);
	const vec3 wrap = vec3(0.24, 0.115, 0.080);
	vec3 d = clamp((vec3(nl) + wrap) / ((1.0 + wrap) * (1.0 + wrap)), 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * d / PI;
	float nh = clamp(dot(n, h), 0.0, 1.0), a = ROUGHNESS * ROUGHNESS, a2 = a * a, k = nh * nh * (a2 - 1.0) + 1.0;
	float f = 0.028 + 0.972 * pow(1.0 - clamp(dot(LIGHT, h), 0.0, 1.0), 5.0);
	float v = 0.25 / max(mix(clamp(nl, 0.0, 1.0), 1.0, a) * mix(clamp(dot(n, VIEW), 0.0, 1.0), 1.0, a), 0.05);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * SPECULAR_AMOUNT * min(a2 / (PI * k * k) * v * f, 8.0) * clamp(nl, 0.0, 1.0);
}
