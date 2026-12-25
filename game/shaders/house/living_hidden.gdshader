shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://shaders/house/web_color.gdshaderinc"
// For a surface that nobody sees because another one always lies on top of it (the woven ground of the rug below its pile). Lighting it like the rest costs 1.5 ms when it fills the screen.
void fragment() {
	ALBEDO = vec3(0.0);                     // unlit: any other colour would shine in the dark
	ROUGHNESS = 1.0;
	WEB_OUT
}
