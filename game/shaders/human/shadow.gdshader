shader_type spatial;
render_mode unshaded, cull_back;
#include "res://shaders/house/web_color.gdshaderinc"
// The body as one plain mesh a little inside the visible one. It is never seen, it only throws the shadow (see HumanMake.shadow).
void fragment() { ALBEDO = vec3(0.0); WEB_OUT }
