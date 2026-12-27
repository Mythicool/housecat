shader_type spatial;
// The bright room above the boards, seen through a crack. It is only light: far too bright to see anything in it.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
global uniform vec4 under_cracks;
uniform int number = 0;

void fragment() {
	ALBEDO = vec3(26.0, 22.5, 17.5) * under_cracks[number];
}
