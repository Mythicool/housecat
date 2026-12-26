shader_type spatial;
// The cut walls and liquid share one draw. Both receive room shadows
// so the dye cannot pick up light through the bedroom walls.
render_mode blend_premul_alpha, cull_disabled, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"

uniform sampler2D tex_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(0.86, 0.94, 0.91, 1.0);
uniform vec2 tile = vec2(0.5);
uniform float gain = 12.0;
uniform float body = 0.05;      // how much light one wall of the glass takes away
uniform float edge = 0.55;      // the same at the rim

void fragment() {
	vec4 r = texture(tex_relief, UV / tile);
	float e = pow(clamp(1.0 - abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);      // the clamp matters: rounding makes it -1e-7, pow() of that is no number, and the mirrors spread one such pixel over the room
	ALBEDO = tint.rgb * 0.018 * e;
	ROUGHNESS = 0.02 + 0.07 * r.z * r.z;
	SPECULAR = 0.36;
	METALLIC = 0.0;
	ALPHA = clamp(mix(body, edge, e), 0.0, 1.0);
	PREMUL_ALPHA_FACTOR = 1.0;
	// The perfume bottle shares one draw between the clear walls and
	// the dyed volume inside. Only its inner lathe carries this tag.
	if (abs(COLOR.a - 0.47) < 0.005) {
		vec3 dye = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
		ALPHA = mix(0.34, 0.56, e);
		ALBEDO = dye * ALPHA * (0.84 - 0.27 * e);
		SPECULAR = 0.095;
		ROUGHNESS = 0.12;
	}
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, n), 1.0);
		RADIANCE = vec4(gi_mirror(wp, reflect(normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), n), ROUGHNESS), 1.0);
	}
}
