shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, cull_back, shadows_disabled;
// The fluff over all wool: single fibres that stand off the threads by a centimetre. The second pass of wool.gdshader, only near the eye.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;           // tex_close.gdshaderinc, red = hairs
uniform vec4 thump = vec4(0.0);
const float WIDE = 0.08;
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 far = place - thump.xyz;
	VERTEX.y -= thump.w * exp(-dot(far, far) * 3.2);
	float dist = distance(CAMERA_POSITION_WORLD, place);
	VERTEX += NORMAL * (dist < 5.0 ? 0.011 : -0.05);          // far away it hides below the wool
}

void fragment() {
	float a = texture(close_map, UV * WIDE / 0.30 + 0.37).r, b = texture(close_map, UV * WIDE / 0.17).r;
	float hair = max(smoothstep(0.60, 0.74, a), smoothstep(0.64, 0.78, b) * 0.8) * smoothstep(5.0, 2.5, -VERTEX.z);
	if (UV2.x > 6.5 || hair < 0.35) discard;
	vec3 wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	ALBEDO = COLOR.rgb * 0.95 + 0.05;
	ROUGHNESS = 1.0;
	BACKLIGHT = COLOR.rgb * 0.35;
	IRRADIANCE = vec4(cave_light(place, wn), 1.0);
}
