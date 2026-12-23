shader_type spatial;
// Water that runs from a tap. UV.y: 0 at the spout .. 1 at the bottom. A clear stream is seen by what it mirrors, by its bright edges and by the light in its waves.
render_mode blend_mix, cull_back, specular_schlick_ggx, depth_draw_never;
#include "res://shaders/house/gi.gdshaderinc"
global uniform float game_time;
uniform float open = 1.0;
uniform float long = 0.2;
uniform vec4 cut = vec4(0.0);       // y in the space of the stream below which it is broken (a head is in it), w: 1 = on

void vertex() {
	float v = UV.y;
	float y = v * long;
	float thin = mix(1.0, 0.70, sqrt(v)) * (0.35 + 0.65 * open);
	float w = 0.05 * sin(y * 210.0 - game_time * 47.0) + 0.10 * v * sin(y * 95.0 - game_time * 31.0 + UV.x * 6.28 * 2.0) + 0.10 * v * v * sin(y * 340.0 - game_time * 83.0);
	VERTEX.xz *= thin * (1.0 + w);
	VERTEX.x += 0.0012 * v * sin(game_time * 13.0 + y * 40.0);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float e = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	float y = UV.y * long;
	float glint = smoothstep(0.55, 1.0, sin(y * 170.0 - game_time * 43.0 + UV.x * 12.6) * sin(y * 61.0 - game_time * 29.0));
	ALBEDO = vec3(0.75, 0.80, 0.82);
	ALPHA = clamp(0.22 + 0.60 * pow(e, 1.5) + 0.40 * glint, 0.0, 0.95);
	ROUGHNESS = 0.04;
	SPECULAR = 0.55;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		vec3 look = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, wn), 1.0);
		RADIANCE = vec4(gi_mirror(wp, reflect(look, wn), 0.1) * 1.3, 1.0);
	}
}
