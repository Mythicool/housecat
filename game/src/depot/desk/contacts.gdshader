shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;

// UV is in metres relative to the item. The desk light has no shadow
// map, so catch the small gap under each base without another lamp.
void fragment() {
	vec2 q = abs(UV) - 0.5 * (COLOR.rg - COLOR.bb);
	float d = min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - 0.5 * COLOR.b;
	float shade = 0.46 * (1.0 - smoothstep(-0.003, 0.012, d));
	shade += 0.28 * (1.0 - smoothstep(-0.009, 0.058, d));
	ALBEDO = vec3(0.001, 0.002, 0.003);
	if (COLOR.a > 0.9) {
		// A second, slightly broken ring where the last cup stood.
		vec2 mark = UV - vec2(0.066, -0.073);
		float arc = sin(436.0 * mark.x) * sin(275.0 * mark.y);
		float ring = abs(length(mark) - 0.041 + 0.0007 * arc);
		float w = fwidth(ring) + 0.0005;
		float stain = (1.0 - smoothstep(0.0005, 0.002 + w, ring)) * min(1.0, 0.002 / w);
		stain *= smoothstep(-0.015, 0.026, mark.x - 0.68 * mark.y + 0.008 * arc);
		ALBEDO += vec3(0.019, 0.005, 0.001) * stain;
		shade += 0.57 * stain;
	}
	ALPHA = min(0.8, shade);
}
