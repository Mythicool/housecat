shader_type spatial;
// Breath on a cold pane: tiny drops, densest in the middle. much: 0 dry .. 1 fresh. It dries from the rim.
render_mode blend_mix, depth_draw_never, cull_disabled;
#include "res://shaders/house/gi.gdshaderinc"
uniform float much = 0.0;
uniform float seed = 0.0;

float grain(vec2 p) { return fract(sin(dot(floor(p), vec2(12.99, 78.23)) + seed) * 43758.5); }

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y *= p.y > 0.0 ? 0.82 : 1.0;
	float edge = 0.12 * sin(atan(p.y, p.x) * 3.0 + seed) + 0.06 * sin(atan(p.y, p.x) * 7.0 - seed * 2.0);
	float r = length(p) * (1.18 + edge);
	float a = smoothstep(1.0, 0.25, r + (1.0 - much) * 0.75);
	float drops = 0.82 + 0.18 * grain(UV * 190.0);
	ALBEDO = vec3(0.80, 0.84, 0.88);
	ALPHA = clamp(a * drops * 0.40 * smoothstep(0.0, 0.25, much), 0.0, 0.8);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, n) * gi_shade(wp, n), 1.0);
	}
}
