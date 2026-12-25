shader_type spatial;
// The light of a small red laser on a surface: a bright red spot whose edge glitters a little, and a soft red glow. It is not added to the picture, or it would be white on a white wall.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/house/web_color.gdshaderinc"
uniform float gain = 1.0;

float grain(vec2 p) { return fract(sin(dot(floor(p), vec2(12.99, 78.23))) * 43758.5); }

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float speck = 0.80 + 0.4 * grain(UV * 70.0 + floor(TIME * 14.0) * 3.0);
	float core = smoothstep(0.30, 0.22, r);
	float hot = smoothstep(0.11, 0.02, r);
	float glow = pow(max(1.0 - r, 0.0), 2.6);
	ALBEDO = mix(vec3(0.55, 0.0, 0.004) * speck, vec3(0.95, 0.03, 0.03), hot) * gain;          // brighter than this the picture makes it pink
	ALPHA = clamp(max(core, glow * 0.62), 0.0, 1.0);
	WEB_OUT
}
