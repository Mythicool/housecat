shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// What lies below the uppermost coins: two layers of rims and edges in deep shade. It is only seen through gaps.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;

vec2 toss(vec2 c) { return fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.545); }

// x: 1 on a coin, y: near its rim, z: a number of its own
vec3 layer(vec2 p) {
	vec3 best = vec3(0.0);
	float top = -1.0;
	vec2 cell = floor(p);
	for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) {
		vec2 c = cell + vec2(float(i), float(j));
		vec2 t = toss(c);
		float r = length(p - c - t);
		if (r < 0.62 && t.x > top) { top = t.x; best = vec3(1.0, smoothstep(0.50, 0.60, r), t.y); }
	}
	return best;
}

void fragment() {
	vec3 a1 = layer(UV / 0.275), a2 = layer(UV / 0.275 + 7.3);
	vec3 c = a1.x > 0.5 ? a1 : a2;
	float deep = a1.x > 0.5 ? 0.30 : (a2.x > 0.5 ? 0.14 : 0.03);
	vec4 near = texture(close_map, UV / 0.3);
	vec3 a = mix(vec3(0.55, 0.37, 0.15), vec3(0.48, 0.25, 0.15), step(0.6, c.z)) * mix(0.6, 1.25, c.y) * mix(0.6, 1.2, near.r);
	ALBEDO = a * deep * 1.5;
	METALLIC = 0.6;
	ROUGHNESS = 0.6;
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	vec3 l = cave_light(w, wn) * deep * 1.8;
	IRRADIANCE = vec4(l, 1.0);
	RADIANCE = vec4(l, 1.0);
}
