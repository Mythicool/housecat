shader_type spatial;
// The orange dome of a warning lamp. While it turns, the bright spot runs round inside it.
#include "res://shaders/depot/steel_light.gdshaderinc"
uniform vec4 tint : source_color = vec4(1.0, 0.55, 0.05, 1.0);
uniform float power = 0.0;
uniform float turned = 0.0;

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	float at = max(dot(wn.xz, vec2(-sin(turned), -cos(turned))), 0.0);
	ALBEDO = tint.rgb * 0.35;
	ROUGHNESS = 0.18;
	EMISSION = tint.rgb * power * (0.8 + 9.0 * pow(at, 6.0));
	IRRADIANCE = vec4(hall_light(wp, wn), 1.0);
	RADIANCE = vec4(hall_mirror(wp, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn), 0.18), 1.0);
}
