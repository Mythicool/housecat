shader_type spatial;
// An old bulb that still burns, after all this time.
render_mode unshaded;

void fragment() {
	ALBEDO = vec3(9.0, 5.6, 2.6) * mix(0.35, 1.0, pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 0.7));
}
