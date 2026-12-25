shader_type spatial;
// The water in the toilet. Still, or it turns round and round and goes down a hole in the middle, or it boils because something is stuck below. UV: 0..1 over the sheet.
render_mode blend_mix, depth_draw_never, specular_schlick_ggx, cull_disabled;
#include "res://shaders/house/gi.gdshaderinc"
global uniform float game_time;
uniform vec2 size = vec2(0.20, 0.26);   // metres
uniform float corner = 0.09;
uniform float spin = 0.0;               // 0 still .. 1 a whirl
uniform float turned = 0.0;             // radians that it has turned so far
uniform float boil = 0.0;               // 0 .. 1
varying vec2 q;

float high(vec2 p) {
	float d = length(p * vec2(1.0, 0.80));
	float a = atan(p.y, p.x);
	float arms = sin(a * 3.0 + turned * 3.0 - 9.0 * log(d * 40.0 + 0.35));
	float small = sin(a * 7.0 + turned * 7.0 - 14.0 * log(d * 40.0 + 0.35) + 1.7);
	float h = -0.060 * spin * exp(-d * d / 0.0016) - 0.016 * spin * exp(-d * d / 0.012);
	h += spin * (0.0034 * arms + 0.0014 * small) * smoothstep(0.006, 0.03, d);
	h += boil * 0.008 * (sin(p.x * 120.0 + game_time * 23.0) * sin(p.y * 97.0 - game_time * 31.0) + 0.6 * sin(d * 190.0 - game_time * 47.0));
	h += 0.0003 * sin(p.x * 60.0 + game_time * 1.3) * sin(p.y * 48.0 - game_time);
	return h;
}

void vertex() {
	q = (UV - 0.5) * size;
	VERTEX.y += high(q);
}

void fragment() {
	vec2 b = abs(q) - size * 0.5 + corner;
	if (length(max(b, vec2(0.0))) + min(max(b.x, b.y), 0.0) - corner > 0.0) discard;
	float e = 0.0012;
	float h = high(q);
	vec3 n = normalize(vec3(-(high(q + vec2(e, 0.0)) - h) / e, 1.0, -(high(q + vec2(0.0, e)) - h) / e));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float d = length(q * vec2(1.0, 0.80));
	float a = atan(q.y, q.x);
	float streak = smoothstep(0.45, 1.0, sin(a * 3.0 + turned * 3.0 - 9.0 * log(d * 40.0 + 0.35)) + 0.35 * sin(a * 11.0 + turned * 11.0 - 20.0 * log(d * 40.0 + 0.35)));
	float foam = spin * (streak * 0.55 * smoothstep(0.012, 0.035, d) + 0.5 * smoothstep(0.028, 0.012, d)) + boil * smoothstep(0.0025, 0.009, h) * 0.8;
	float hole = spin * smoothstep(0.016, 0.004, d);
	ALBEDO = mix(mix(vec3(0.27, 0.42, 0.42), vec3(0.88, 0.93, 0.94), clamp(foam, 0.0, 1.0)), vec3(0.03, 0.05, 0.05), hole);
	ALPHA = clamp(0.72 + 0.25 * foam + 0.2 * hole, 0.0, 0.97);
	ROUGHNESS = mix(0.04, 0.35, clamp(foam, 0.0, 1.0));
	SPECULAR = 0.5;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		IRRADIANCE = vec4(gi_light(wp, n), 1.0);
		RADIANCE = vec4(gi_mirror(wp, reflect(normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), n), 0.05), 1.0);
	}
}
