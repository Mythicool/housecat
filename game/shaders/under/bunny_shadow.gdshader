shader_type spatial;
render_mode unshaded;
// The plain ball that throws the shadow of a dust bunny. It gets the same numbers as the fluff (bunny.gdshader), so nothing is worked out twice. What is only dust throws none.
void vertex() {
	VERTEX = VERTEX * 0.98 * clamp(INSTANCE_CUSTOM.w * 2.0 - 1.0, 0.0, 1.0) + vec3(0.0, 0.80, 0.0);
}
