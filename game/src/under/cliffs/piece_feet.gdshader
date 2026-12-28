shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;

// One shared plane per foot. Clip the plane itself at the edge of its
// shelf or book, keeping the radial falloff centred on the moving pot.
varying vec2 foot;
varying float weight;

void vertex() {
	weight = COLOR.a;
	vec2 axis = COLOR.rg * 2.0 - 1.0;
	vec2 q = clamp(VERTEX.xz, INSTANCE_CUSTOM.xy, INSTANCE_CUSTOM.zw);
	foot = vec2(dot(q, axis), dot(q, vec2(-axis.y, axis.x)) / max(COLOR.b, 0.01));
	VERTEX.xz = weight > 0.0 ? q : vec2(0.0);
}

void fragment() {
	float d = length(foot);
	float contact = 0.42 * (1.0 - smoothstep(0.46, 0.62, d));
	float soft = 0.25 * (1.0 - smoothstep(0.35, 1.0, d));
	ALBEDO = vec3(0.012, 0.006, 0.003);
	ALPHA = (contact + soft) * weight;
}
