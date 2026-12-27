shader_type spatial;
// Deep snow in the yard, with the ruts of the van and small glitter near the lamp. The same snow lies below the door that does not shut.
#include "res://shaders/depot/yard.gdshaderinc"
uniform sampler2D wear_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_relief : filter_linear_mipmap_anisotropic, repeat_enable;

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 m = texture(wear_map, wp.xz / 1.4), fine = texture(wear_map, wp.xz / 0.21), slow = texture(wear_map, wp.xz / 9.0);
	vec2 tilt = (texture(wear_relief, wp.xz / 2.1).xy * 2.0 - 1.0) * 0.35;
	float rut = max(1.0 - smoothstep(0.10, 0.17, abs(wp.x + 53.0 + 0.78 + 0.25 * sin(wp.z * 0.23))), 1.0 - smoothstep(0.10, 0.17, abs(wp.x + 53.0 - 0.78 + 0.25 * sin(wp.z * 0.23)))) * step(21.5, wp.z) * step(wp.y, -0.5);
	vec3 a = mix(vec3(0.78, 0.82, 0.88), vec3(0.36, 0.34, 0.33), rut * smoothstep(0.25, 0.6, m.g));
	vec3 n = normalize(NORMAL + TANGENT * tilt.x + BINORMAL * tilt.y), wn = normalize(mat3(INV_VIEW_MATRIX) * n);
	float glint = step(0.80, fine.r * fine.a + 0.25 * fract(sin(dot(floor(wp.xz * 700.0), vec2(12.99, 78.2)) + dot(VIEW, vec3(37.0, 19.0, 7.0))) * 437.5)) * smoothstep(3.0, 0.6, length(VERTEX));
	ALBEDO = a * mix(0.90, 1.04, slow.g);
	ROUGHNESS = mix(0.88, 0.25, glint);
	NORMAL = n;
	SPECULAR = 0.35;
	IRRADIANCE = vec4(yard_light(wp, wn) + (wp.z < 21.4 ? vec3(0.09, 0.10, 0.12) : vec3(0.0)), 1.0);
	RADIANCE = vec4(yard_light(wp, wn), 1.0);
	EMISSION = vec3(glint * 0.10);
}
