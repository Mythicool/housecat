shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Browser: empties a part of a picture before things are added to it.
void fragment() { COLOR = vec4(0.0); }
