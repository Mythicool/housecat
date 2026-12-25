shader_type spatial;
// One snow flake: a small soft disc that always looks at the eye. It is never smaller than a pixel, but then it gets thinner, so far snow does not flicker.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/house/web_color.gdshaderinc"
global uniform vec3 sky_side;
global uniform vec3 sky_up;
global uniform vec3 sun_color;
varying float thin;
void vertex() {
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec4 v = VIEW_MATRIX * vec4(c, 1.0);
	float px = -v.z * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float want = max(s * 0.022, px * 1.6) / 0.022;
	thin = clamp(pow(s / want, 2.0) * 1.0, 0.0, 1.0);
	v.xyz += vec3(VERTEX.xy * want, 0.0);
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = sky_side * 0.75 + sky_up * 0.35 + sun_color * 0.10;
	ALPHA = smoothstep(1.0, 0.25, d) * thin * 0.9;
	WEB_OUT
}
