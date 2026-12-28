shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

#include "res://shaders/depot/steel_light.gdshaderinc"
uniform sampler2D wear_map : filter_linear_mipmap_anisotropic, repeat_enable;

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 p = wp - HALL_MID;
	vec3 ray = normalize(mat3(INV_VIEW_MATRIX) * VERTEX);
	vec3 r = vec3(ray.xy, -ray.z);
	float grazing = pow(max(0.0, 1.0 - abs(ray.z)), 4.0);
	vec4 wear = texture(wear_map, UV / 1.1);
	float frame = min(0.95 - abs(p.y - 5.95), abs(mod(p.x, 1.58) - 0.79));
	float dust = (1.0 - smoothstep(0.03, 0.105, frame)) * wear.g;
	float haze = 0.28 * wear.b + 0.12 * dust + 0.02 * wear.g;
	vec3 tint = vec3(0.042, 0.066, 0.078) * (0.26 + 0.74 * depot_light.x);
	if (ray.z > 0.0) {
		// From the desk the reflected ray stays in the booth. Only the
		// two 1.2 m ceiling fittings can appear in this side of the pane.
		vec2 hit = p.xz + r.xz * (7.275 - p.y) / max(r.y, 0.001);
		vec2 edge = abs(vec2(abs(hit.x) - 2.0, hit.y + 18.6)) - vec2(0.6, 0.15);
		float strip = 1.0 - smoothstep(-0.035, 0.035, max(edge.x, edge.y));
		tint += vec3(0.42, 0.61, 0.65) * strip * depot_light.x;
	} else {
		tint += hall_mirror(wp, r, 0.14) * (0.32 + 0.55 * grazing);
	}
	ALBEDO = tint + vec3(0.075, 0.07, 0.059) * (dust + wear.b);
	ALPHA = clamp(0.055 + grazing * 0.64 + haze, 0.0, 0.86);
}
