shader_type spatial;
// The water in a basin: rings around the place where the stream falls in, and its way to the drain. UV: -1..1 over the surface.
render_mode blend_mix, depth_draw_never, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
global uniform float game_time;
uniform vec2 hit = vec2(0.0);       // metres from the middle
uniform vec2 size = vec2(0.3, 0.2); // half of the sheet, metres
uniform float corner = 0.05;
uniform float run = 1.0;            // the tap is open
uniform float deep = 0.0;           // 0: a thin film .. 1: a full basin
varying vec2 q;

float high(vec2 p) {
	float d = length(p - hit);
	float h = 0.0;
	h += sin(d * 260.0 - game_time * 34.0) * exp(-d * 16.0);
	h += 0.5 * sin(d * 150.0 - game_time * 21.0 + sin(atan(p.y - hit.y, p.x - hit.x) * 3.0 + game_time * 5.0)) * exp(-d * 9.0);
	h += 0.25 * sin(p.x * 70.0 + game_time * 9.0) * sin(p.y * 83.0 - game_time * 7.0);
	return h * run;
}

void vertex() { q = UV * size; }

void fragment() {
	vec2 a = abs(q) - size + corner;
	float edge = length(max(a, vec2(0.0))) + min(max(a.x, a.y), 0.0) - corner;
	if (edge > 0.0) discard;
	float d = length(q - hit);
	float film = smoothstep(0.075, 0.055, d + 0.006 * sin(atan(q.y - hit.y, q.x - hit.x) * 7.0 + game_time * 3.0));        // the round jump of the water around the stream
	float wet = mix(max(film * run, smoothstep(0.0, -0.02, edge) * 0.35 * smoothstep(0.17, 0.05, d) * run), 1.0, step(0.002, deep));
	if (wet < 0.02) discard;
	float e = 0.0012;
	float h = high(q);
	vec3 n = normalize(vec3(-(high(q + vec2(e, 0.0)) - h) * 0.0009 / e, 1.0, -(high(q + vec2(0.0, e)) - h) * 0.0009 / e));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float foam = smoothstep(0.022, 0.008, d) * run;
	ALBEDO = mix(vec3(0.30, 0.42, 0.42), vec3(0.9), foam);
	ALPHA = clamp((0.10 + 0.30 * deep + 0.5 * foam) * wet, 0.0, 0.9);
	ROUGHNESS = 0.03;
	SPECULAR = 0.55 * wet;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		IRRADIANCE = vec4(gi_light(wp, n), 1.0);
		RADIANCE = vec4(gi_mirror(wp, reflect(normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), n), 0.05), 1.0);
	}
}
