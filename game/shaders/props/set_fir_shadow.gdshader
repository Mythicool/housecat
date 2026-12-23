shader_type spatial;
// Only the shadow of the needles: every twig is two small leaves.
render_mode world_vertex_coords, cull_disabled, unshaded;
#include "res://shaders/props/set_fir.gdshaderinc"

void vertex() {
	VERTEX = give_way(VERTEX);
}

void fragment() {
	ALBEDO = vec3(0.0);
}
