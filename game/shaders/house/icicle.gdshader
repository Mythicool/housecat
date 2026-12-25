shader_type spatial;
// Ice that hangs from a gutter, browser version: clear in the middle, bright at the edge, with the sky in it.
render_mode unshaded, blend_mix, depth_draw_opaque, cull_back;
#include "res://shaders/house/gi.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	n = normalize(n + vec3(0.0, 0.22 * sin(wp.y * 210.0 + wp.x * 40.0) + 0.12 * sin(wp.y * 530.0), 0.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	vec3 through = refract(normalize(wp - CAMERA_POSITION_WORLD), n, 0.76);
	vec3 sky = mix(sky_side, through.y > 0.0 ? sky_up : sky_down, abs(through.y));
	ALBEDO = vec3(0.10, 0.12, 0.13);
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	IRRADIANCE = vec4(sky_side * 0.6, 1.0);
	RADIANCE = vec4(mix(sky_side, sky_up, 0.4), 1.0);
	EMISSION = sky * mix(0.30, 0.62, edge) + gi_lamp_out(wp, vec3(0.0, 0.0, 1.0)) * 0.12;
	ALPHA = mix(0.42, 0.92, edge);
	WEB_LIGHT
}
