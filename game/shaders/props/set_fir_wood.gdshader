shader_type spatial;
// Trunk, branches and the cable of the lights. COLOR: the tone. UV in metres.
render_mode unshaded, world_vertex_coords;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/props/set_fir.gdshaderinc"
varying vec3 tone;
varying float inside;

void vertex() {
	VERTEX = give_way(VERTEX);
	inside = from_trunk(VERTEX);
	tone = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

void fragment() {
	float scales = 0.75 + 0.25 * sin(UV.y * 700.0 + 3.0 * sin(UV.x * 330.0)) * sin(UV.x * 260.0 + 2.0 * sin(UV.y * 90.0));
	ALBEDO = tone * scales;
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
	float shade = mix(0.6, 1.0, smoothstep(0.05, 0.45, inside));
	AO = shade;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, wn) * shade, 1.0);
		RADIANCE = IRRADIANCE;
	}
	WEB_LIGHT
}
