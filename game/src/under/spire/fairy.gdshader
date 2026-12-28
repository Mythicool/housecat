shader_type spatial;
render_mode unshaded;

// Pressed opal glass. The lathe measures arc length from the sealed tip,
// with a 60 mm radius at the shoulder. Fade the ribs below a pixel.
void fragment() {
	float along = -UV.y;
	float phase = UV.x * (12.0 / 0.060);
	float rib = cos(phase) * (1.0 - smoothstep(0.75, 3.0, fwidth(phase)));
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float core = smoothstep(0.005, 0.112, along) * (1.0 - smoothstep(0.16, 0.253, along));
	vec3 glass = mix(vec3(0.16, 0.047, 0.008), vec3(0.75, 0.31, 0.055), facing);
	glass *= (0.83 + 0.35 * rib) * (0.45 + 0.55 * core);
	float glow = pow(facing, 4.0) * core;
	ALBEDO = glass + vec3(2.4, 1.44, 0.54) * glow + 0.085 * pow(1.0 - facing, 5.0);
}
