shader_type spatial;
render_mode unshaded;
// The row of cold lamps at the edge of the nozzle.
uniform float bright = 0.0;

void fragment() {
	ALBEDO = mix(vec3(0.05), vec3(7.0, 8.4, 10.0), bright);
}
