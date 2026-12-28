shader_type spatial;
// Raised, alternating lozenges rolled into the steel. UV is in metres from the
// middle of the hinge. Keep the painted margins on the moving plate and lip.
#include "res://shaders/depot/steel_light.gdshaderinc"
uniform sampler2D wear_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_relief : filter_linear_mipmap_anisotropic, repeat_enable;

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 dirt = texture(wear_map, wp.xz * 0.63);
	vec4 scuff = texture(wear_map, wp.zx * vec2(1.1, 5.0));
	vec2 tilt = (texture(wear_relief, wp.xz * 1.8).xy - 0.5) * 0.14;
	// Fade the relief before it flickers at the far end of the hall.
	vec2 grid = UV / 0.041;
	float pixel = max(length(dFdx(grid)), length(dFdy(grid)));
	float detail = 1.0 - smoothstep(0.16, 0.90, pixel);
	float dir = mod(dot(floor(grid), vec2(1.0)), 2.0) * 2.0 - 1.0;
	mat2 axes = mat2(vec2(1.0, dir), vec2(-dir, 1.0)) * 0.707107;
	vec2 p = (fract(grid) - 0.5) * axes;
	vec2 radius = vec2(0.49, 0.106);
	float d = length(p / radius);
	float aa = 0.08 + 3.5 * pixel;
	float raised = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, d);
	tilt += axes * (p / radius * vec2(0.16, 0.62)) * (raised * detail);
	float ridge = mix(0.15, raised, detail);
	float shine = smoothstep(0.41, 0.54, dirt.a + 0.10 * scuff.r);
	float edge = abs(UV.x) - COLOR.r;
	float paint = smoothstep(-0.070, -0.067, edge) * (1.0 - smoothstep(-0.012, -0.010, edge));
	paint *= 1.0 - smoothstep(0.55, 0.68, dirt.r * 0.55 + scuff.r * 0.45 + ridge * 0.18);
	vec3 colour = mix(vec3(0.124, 0.136, 0.15), vec3(0.28, 0.305, 0.32), dirt.a);
	colour += vec3(0.18 + shine * 0.10) * ridge;
	colour = mix(colour, vec3(0.82, 0.43, 0.023), paint);
	float oxide = smoothstep(0.59, 0.78, dirt.r * 0.65 + scuff.g * 0.35 + 0.12 * smoothstep(-0.13, 0.0, edge));
	ALBEDO = mix(colour, vec3(0.16, 0.068, 0.029), oxide * 0.72) * (0.75 + scuff.a * 0.38 + scuff.b * 0.17);
	float ro = clamp(0.47 + dirt.g * 0.17 + 0.14 * oxide - ridge * 0.19, 0.3, 0.85);
	ROUGHNESS = ro;
	METALLIC = (0.52 + 0.26 * ridge) * (1.0 - max(oxide, paint));
	vec3 wn = normalize(vec3(tilt.x, 1.0, tilt.y));
	NORMAL = mat3(VIEW_MATRIX) * wn;
	IRRADIANCE = vec4(hall_light(wp, wn), 1.0);
	RADIANCE = vec4(hall_mirror(wp, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn), ro), 1.0);
}
