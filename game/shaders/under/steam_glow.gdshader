shader_type spatial;
render_mode unshaded, shadows_disabled;
// The glow in the mouths of the pipes and below the nozzles. COLOR.r: number / 16.
uniform float glow[11];

void fragment() {
	float g = glow[int(COLOR.r * 16.0 + 0.5)];
	ALBEDO = vec3(0.015, 0.008, 0.004) + vec3(1.0, 0.26, 0.045) * g * 0.95 * (0.35 + 0.9 * exp(-8.0 * dot(UV - 0.5, UV - 0.5)));
}
