shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#define THIN
#include "res://shaders/house/surface.gdshaderinc"
