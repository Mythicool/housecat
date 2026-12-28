shader_type spatial;
// Dark phenolic cargo board. The film is polished through in two wheel tracks.
#include "res://shaders/depot/steel_light.gdshaderinc"
uniform sampler2D wear_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_relief : filter_linear_mipmap_anisotropic, repeat_enable;

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 q = wp.xz - HALL_MID.xz - vec2(-14.0, 23.0);
	vec4 dirt = texture(wear_map, q * 0.75);
	vec4 grain = texture(wear_map, q * vec2(4.6, 0.59));
	vec2 tilt = (texture(wear_relief, q * 1.2).xy - 0.5) * 0.18;
	// Fine diagonal press pattern in the film.
	vec2 weave = vec2(q.x + q.y, q.x - q.y) * 395.0;
	vec2 contrast = 1.0 - smoothstep(vec2(0.7), vec2(3.1), fwidth(weave));
	vec2 rib = sin(weave) * contrast;
	tilt += vec2(rib.x + rib.y, rib.x - rib.y) * 0.052;
	float track = 1.0 - smoothstep(0.021, 0.14, abs(abs(q.x) - 0.376 + 0.015 * q.y));
	float worn = smoothstep(0.43, 0.76, dirt.g * 0.26 + grain.a * 0.63 + track * 0.22 + grain.b * 0.16);
	vec3 board = mix(vec3(0.061, 0.049, 0.045), vec3(0.21, 0.151, 0.10), worn);
	board *= 0.57 + 0.61 * dirt.a + 0.33 * grain.g + 0.095 * rib.x * rib.y;
	board += vec3(0.15, 0.115, 0.075) * dirt.b;
	float edge = min(0.943 - abs(q.x), 1.59 - abs(q.y));
	board *= mix(0.19, 1.0, smoothstep(-0.04, 0.165, edge));
	board *= mix(0.42, 1.0, smoothstep(0.028, 0.061, abs(abs(q.x) - 0.643)));
	vec3 wn = mat3(INV_VIEW_MATRIX) * NORMAL;
	wn = normalize(wn + vec3(tilt.x, 0.0, tilt.y) * wn.y);
	NORMAL = mat3(VIEW_MATRIX) * wn;
	ALBEDO = board;
	ROUGHNESS = 0.70 + 0.14 * dirt.g - 0.23 * track * worn;
	IRRADIANCE = vec4(hall_light(wp, wn), 1.0);
	RADIANCE = vec4(hall_light(wp, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn)), 1.0);
}
