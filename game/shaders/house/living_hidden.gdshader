shader_type spatial;
render_mode unshaded, fog_disabled;
// For a surface that nobody sees because another one always lies on top of it (the woven ground of the rug below its pile). Lighting it like the rest costs 1.5 ms when it fills the screen.
void fragment() {
	ALBEDO = vec3(0.10, 0.085, 0.07);
	ROUGHNESS = 1.0;
}
