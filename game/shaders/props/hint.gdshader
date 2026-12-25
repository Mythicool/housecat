shader_type spatial;
// A soft warm rim on the thing that the paw would touch. Drawn on top as material_overlay.
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled;
#include "res://shaders/house/web_color.gdshaderinc"
instance uniform float hint = 0.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = vec3(1.0, 0.80, 0.52) * (rim * 0.55 + 0.035) * hint;
	WEB_OUT
}
