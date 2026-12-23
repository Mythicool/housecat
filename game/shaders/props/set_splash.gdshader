shader_type spatial;
// Drops that hop out of the place where a stream hits the basin, again and again.
render_mode specular_schlick_ggx, shadows_disabled;
#include "res://shaders/house/gi.gdshaderinc"
global uniform float game_time;
uniform float run = 1.0;
uniform float strong = 1.0;

float hash(float p) { return fract(sin(p * 127.1 + 1.3) * 43758.5453); }

void vertex() {
	float id = float(INSTANCE_ID);
	float life = 0.16 + 0.16 * hash(id);
	float beat = game_time / life + hash(id * 3.1);
	float t = fract(beat) * life;
	float k = id * 7.0 + floor(beat);
	float a = hash(k) * 6.2832;
	float out_ = (0.12 + 0.45 * hash(k + 0.3)) * strong;
	float up = (0.45 + 0.75 * hash(k + 0.7)) * strong;
	vec3 p = vec3(cos(a) * out_ * t, up * t - 4.9 * t * t, sin(a) * out_ * t);
	VERTEX = VERTEX * (0.5 + 0.8 * hash(k + 0.9)) * step(0.0, p.y) * step(0.5, run) + p;
}

void fragment() {
	ALBEDO = vec3(0.42, 0.47, 0.49);
	ROUGHNESS = 0.05;
	SPECULAR = 0.6;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, wn) * 0.6, 1.0);
		RADIANCE = vec4(gi_mirror(wp, reflect(normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), wn), 0.1), 1.0);
	}
}
