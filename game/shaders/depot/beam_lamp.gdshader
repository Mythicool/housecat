shader_type spatial;
// What shines by itself in the hall: the glass of a lamp, the skylight, a window far away, a paper star. COLOR = its colour, alpha 1 = goes dark with the lamps of the hall, 0 = stays.
render_mode unshaded, shadows_disabled;
#include "res://shaders/depot/steel_light.gdshaderinc"
uniform float power = 12.0;
uniform float spots = 0.0;           // snow that lies on the glass

void vertex() {
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

float grain(vec2 c) { return fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453); }
float cloud(vec2 p) {
	vec2 c = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(c), grain(c + vec2(1.0, 0.0)), f.x), mix(grain(c + vec2(0.0, 1.0)), grain(c + vec2(1.0)), f.x), f.y);
}

void fragment() {
	float snow = spots > 0.0 ? mix(1.0, 0.25 + 0.9 * smoothstep(0.35, 0.75, cloud(UV * 1.3) * 0.6 + cloud(UV * 4.1) * 0.4), spots) : 1.0;
	ALBEDO = COLOR.rgb * power * snow * mix(1.0, depot_light.x, COLOR.a);
}
