shader_type spatial;
// The light of a small red laser on a surface: a white-hot middle, a red edge that glitters a little, and a soft glow.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

float grain(vec2 p) { return fract(sin(dot(floor(p), vec2(12.99, 78.23))) * 43758.5); }

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float speck = 0.75 + 0.5 * grain(UV * 90.0 + floor(TIME * 14.0) * 3.0);
	float core = smoothstep(0.115, 0.045, r);
	float edge = smoothstep(0.17, 0.09, r) * speck;
	float glow = pow(max(1.0 - r, 0.0), 3.0) * 0.16;
	ALBEDO = vec3(9.0, 3.2, 2.6) * core + vec3(7.0, 0.10, 0.06) * edge + vec3(2.2, 0.03, 0.02) * glow;
	ALPHA = clamp(core + edge + glow, 0.0, 1.0);
}
