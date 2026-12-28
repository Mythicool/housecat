shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;

// UV is the distance from the centre of the book in metres.
// A sharp contact by the cover rolls into a wider, faint penumbra.
void fragment() {
	vec2 q = abs(UV) - 2.0 * COLOR.rg;
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
	float shade = 0.38 * (1.0 - smoothstep(-0.026, 0.044, d));
	shade += 0.24 * (1.0 - smoothstep(-0.024, 0.18, d));
	ALBEDO = vec3(0.009, 0.004, 0.002);
	ALPHA = shade;
}
