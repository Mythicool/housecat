shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform bool laser = false;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	if (laser) {
		float r = dot(p, p);
		float spot = 1.0 - smoothstep(0.007, 0.033, r);
		ALBEDO = vec3(0.8 + 9.0 * spot, 0.036 * spot, 0.008 * spot);
		ALPHA = max(spot, 0.72 * exp(-5.5 * r));
	} else {
		vec2 gap = max(abs(p) - vec2(0.27, 0.32), vec2(0.0));
		float shade = 0.75 * exp(-11.0 * dot(gap, gap));
		vec2 lamp = vec2(abs(p.x) - 0.295, p.y + 0.51);
		float beam = exp(-dot(lamp * vec2(64.0, 34.0), lamp));
		ALBEDO = vec3(0.50, 0.17, 0.024) * beam;
		ALPHA = max(shade, 0.9 * beam);
	}
}
