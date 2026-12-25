shader_type spatial;
// The wet stripe behind the robot vacuum. UV.x: -1..1 across, UV.y: metres along. COLOR.a: how much is left on the wheels.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
#include "res://shaders/house/gi.gdshaderinc"
uniform vec3 liquid : source_color = vec3(0.5);
uniform float murk = 0.0;
uniform float left = 1.0;
varying float wet;

float hash(float p) { return fract(sin(p * 127.1) * 43758.5453); }
float line(float x) { float i = floor(x), f = fract(x); return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f)); }

void vertex() { wet = COLOR.a; }

void fragment() {
	float x = UV.x;
	float comb = 0.55 * line(x * 13.0 + 40.0 + 0.6 * sin(UV.y * 5.0)) + 0.45 * line(x * 37.0 + 90.0);       // the brush leaves stripes
	float wheels = smoothstep(0.05, 0.0, abs(abs(x) - 0.86) - 0.05);
	float body = smoothstep(1.0, 0.8, abs(x)) * smoothstep(0.62 - 0.55 * wet, 0.95 - 0.35 * wet, comb);
	float a = max(body, wheels * (0.5 + 0.5 * line(UV.y * 60.0))) * smoothstep(0.0, 0.25, wet) * left;
	if (a < 0.02) discard;
	ALBEDO = mix(vec3(0.02), web_lin3(liquid), murk);
	ALPHA = a * mix(0.30, 0.85, murk);
	ROUGHNESS = 0.12;
	SPECULAR = 0.5;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 up = vec3(0.0, 1.0, 0.0);
		IRRADIANCE = vec4(gi_light(wp, up) * gi_shade(wp, up), 1.0);
		RADIANCE = vec4(gi_mirror(wp, reflect(normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), up), 0.12), 1.0);
	}
	WEB_LIGHT
}
