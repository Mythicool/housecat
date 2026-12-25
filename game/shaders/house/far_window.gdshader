shader_type spatial;
// Windows of the neighbours. Some are lit in the evening. lights: share of the windows with light, set by the garden every hour.
render_mode unshaded;
#include "res://shaders/house/web_color.gdshaderinc"
uniform float lights = 0.0;
global uniform vec3 sky_side;
varying flat float id;
void vertex() { vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; id = fract(sin(dot(vec3(COLOR.r * 91.0, COLOR.g * 47.0, COLOR.b * 13.0), vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void fragment() {
	vec2 g = abs(fract(UV * vec2(2.0, 2.0)) - 0.5) * 2.0;
	float bar = step(0.90, max(g.x, g.y));
	float on = step(id, lights);
	vec3 warm = mix(vec3(1.0, 0.62, 0.28), vec3(1.0, 0.78, 0.50), id) * (0.55 + 0.45 * UV.y) * 1.1;
	ALBEDO = mix(mix(sky_side * 0.28, warm, on), vec3(0.10), bar * 0.8);
	WEB_OUT
}
