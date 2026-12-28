shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;

instance uniform float edge = 0.09;
varying vec2 offset;

void vertex() {
	offset = VERTEX.xz;
}

void fragment() {
	float r = length(offset);
	float rim = 1.0 - smoothstep(0.036, 0.046, r);
	float soft = 1.0 - smoothstep(0.030, 0.073, r);
	ALBEDO = vec3(0.037, 0.012, 0.004);
	ALPHA = (rim * 0.37 + soft * 0.31) * smoothstep(0.002, 0.005, edge + offset.y);
}
