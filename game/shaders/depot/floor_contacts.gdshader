shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;

varying vec2 dist;
varying flat vec4 footprint;

void vertex() {
	footprint = INSTANCE_CUSTOM;
	dist = (UV - 0.5) * 2.0 * (footprint.xy + footprint.z);
}

// Tight occlusion at the seal, softer loss of skylight under the upright.
void fragment() {
	float gap = footprint.w > 0.5 ? length(dist) - footprint.x : length(max(abs(dist) - footprint.xy, vec2(0.0)));
	float seal = 1.0 - smoothstep(0.0, 0.035, gap);
	float shade = 1.0 - smoothstep(0.0, footprint.z, gap);
	ALBEDO = vec3(0.001, 0.001, 0.0015);
	ALPHA = 0.48 * seal + 0.36 * shade * shade;
}
