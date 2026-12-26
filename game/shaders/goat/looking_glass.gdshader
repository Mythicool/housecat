shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_never;
// What the second eye sees through the mirror of the bathroom (mirror_view.gd). The picture holds linear light, so the big picture treats it like everything else in the room.
// The second eye looks from behind, that turns left and right.
uniform sampler2D view : filter_linear, repeat_disable;
uniform float there = 0.0;

void fragment() {
	ALBEDO = texture(view, vec2(1.0 - UV.x, UV.y)).rgb * vec3(0.93, 0.95, 0.94);
	ALPHA = there;
}
