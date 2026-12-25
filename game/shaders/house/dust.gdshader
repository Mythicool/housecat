shader_type spatial;
// Dust in the air. Every mote is a small square that looks at the eye. It hangs in the room and drifts, the shader does all of it. Only the light that really falls on a mote
// makes it visible, so dust floats in the sunbeams and nowhere else, and it is much brighter when one looks towards the sun.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
#include "res://shaders/house/gi.gdshaderinc"
global uniform float game_time;
global uniform vec4 cat_pos;
uniform float amount = 1.0;
varying float thin;
varying float glint;

void vertex() {
	// COLOR: three random numbers of the mote and its size, VERTEX: where it lives, UV: corner of the square
	vec3 r = COLOR.rgb * 6.2831853;
	float t = game_time;
	vec3 p = VERTEX;
	p += 0.20 * vec3(sin(t * 0.13 + r.x) + 0.45 * sin(t * 0.37 + r.y), 0.7 * sin(t * 0.11 + r.z) + 0.35 * sin(t * 0.29 + r.x * 2.0), sin(t * 0.12 + r.y) + 0.45 * sin(t * 0.33 + r.z));
	vec3 away = p - cat_pos.xyz - vec3(0.0, 0.12, 0.0);
	p += normalize(away + 1e-4) * 0.16 * exp(-dot(away, away) * 9.0) * cat_pos.w;
	vec4 v = VIEW_MATRIX * vec4(p, 1.0);
	float size = mix(0.0009, 0.0026, COLOR.a * COLOR.a);
	float px = -v.z * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float want = max(size, px * 1.5);
	thin = pow(size / want, 2.0) * smoothstep(0.05, 0.30, -v.z);
	glint = 0.35 + 1.3 * pow(0.5 + 0.5 * sin(t * (0.6 + 1.7 * COLOR.r) + r.y * 3.0), 3.0);
	v.xy += (UV - 0.5) * want * 2.0;
	VERTEX = (inverse(MODELVIEW_MATRIX) * v).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	if (fract(COLOR.b * 7.0) > amount) thin = 0.0;
}

void sun_on(vec3 L_, vec3 C_, vec3 N_, vec3 V_, vec3 A_, float R_, inout vec3 D_, inout vec3 S_) {
	float c = dot(-V_, L_);
	float g = 0.72;
	float phase = 0.10 + 0.55 * (1.0 - g * g) / pow(1.0 + g * g - 2.0 * g * c, 1.5);
	D_ += C_ / PI * 1.0 * phase * (true ? 0.55 : 0.12);
}

void fragment() {
	ALBEDO = vec3(1.0);
	ALPHA = smoothstep(1.0, 0.1, length(UV - 0.5) * 2.0) * thin * glint;
	WEB_LIGHT_OWN
}

