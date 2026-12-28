shader_type spatial;
// Birch kick boards. UV follows the veneer on each cut panel. Cargo has
// rubbed through the varnish at the same height across the joins.
#include "res://shaders/depot/steel_light.gdshaderinc"
uniform sampler2D wear_map : filter_linear_mipmap_anisotropic, repeat_enable;

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 wear = texture(wear_map, UV / 1.35);
	// Each piece of veneer has its own knots. Bend the grain around their
	// cores and let the dark heart vary in size and depth from one to the next.
	vec2 p = UV * vec2(1.03, 3.42);
	vec4 seed = textureLod(wear_map, floor(p) * vec2(0.345, 0.622), 2.0);
	vec2 cell = fract(p) - 0.5 - clamp(seed.rg - 0.5, vec2(-0.25), vec2(0.25)) * vec2(0.94, 0.62);
	vec2 d = cell * vec2(1.39 + seed.a, 1.0) + (wear.rg - 0.5) * 0.024;
	float knot = dot(d, d);
	vec2 cut = vec2(UV.x, UV.y + (wear.g - 0.5) * 0.016 +
			cell.y * 0.17 * exp(-knot * 37.0) + 0.012 * sin(UV.x * 5.0 + UV.y * 17.0));
	vec4 grain = texture(wear_map, cut * vec2(0.43, 5.2));
	vec4 fibers = texture(wear_map, cut * vec2(0.65, 26.0));
	float growth = cut.y * 63.0 + grain.g * 0.35;
	float ring = (1.0 - smoothstep(0.08, 0.47, fwidth(growth))) *
			smoothstep(0.48, 1.0, cos(6.2832 * growth));
	float heart = exp(-knot * 246.0) * smoothstep(0.28, 0.68, seed.g);
	float figure = grain.g * 0.82 + fibers.r * 0.65 - ring * 0.16 - heart;
	vec3 wood = mix(vec3(0.23, 0.102, 0.043), vec3(0.66, 0.43, 0.218), clamp(figure, 0.0, 1.0));
	vec4 rub = texture(wear_map, vec2(UV.x * 0.63, wp.y * 9.0));
	float foot = 1.0 - smoothstep(0.052, 0.28, wp.y + (wear.g - 0.5) * 0.10);
	float scuff = 1.0 - smoothstep(0.009, 0.09, abs(wp.y - 0.18));
	float dirt = smoothstep(0.49, 0.81, rub.g);
	wood *= (1.0 - 0.43 * foot) * (1.0 - (0.23 + 0.46 * scuff) * dirt);
	float chip = min(1.0, wear.b * 0.70 + (scuff + 0.36) * rub.b + 0.23 * scuff * smoothstep(0.68, 0.83, rub.r));
	ALBEDO = mix(wood, vec3(0.72, 0.52, 0.30), chip) * COLOR.rgb;
	ROUGHNESS = clamp(0.61 + 0.16 * wear.g + chip * 0.15, 0.0, 1.0);
	SPECULAR = 0.32;
	NORMAL = normalize(NORMAL + BINORMAL * ((fibers.r - 0.5) * 0.115 - chip * 0.055));
	vec3 wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	vec3 indirect = hall_light(wp, wn);
	IRRADIANCE = vec4(indirect, 1.0);
	RADIANCE = vec4(indirect, 1.0);
}
