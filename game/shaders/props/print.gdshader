shader_type spatial;
// Paw prints: one pad and four toes on a small sheet. INSTANCE_CUSTOM: colour, and the game_time when it was made (w). COLOR.a: how wet the paw was.
render_mode unshaded, blend_mix, depth_draw_never;
#include "res://shaders/house/gi.gdshaderinc"
global uniform float game_time;
uniform float life = 75.0;
varying vec4 tone;
varying float wet;

void vertex() {
	tone = INSTANCE_CUSTOM;
	wet = COLOR.a * (1.0 - smoothstep(life * 0.5, life, game_time - tone.w));
}

float dot_at(vec2 p, vec2 at, vec2 r) { return 1.0 - smoothstep(0.72, 1.0, length((p - at) / r)); }

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = dot_at(p, vec2(0.0, 0.34), vec2(0.42, 0.36));
	a = max(a, dot_at(p, vec2(-0.56, -0.04), vec2(0.19, 0.25)));
	a = max(a, dot_at(p, vec2(0.56, -0.04), vec2(0.19, 0.25)));
	a = max(a, dot_at(p, vec2(-0.22, -0.46), vec2(0.19, 0.26)));
	a = max(a, dot_at(p, vec2(0.22, -0.46), vec2(0.19, 0.26)));
	ALBEDO = tone.rgb;
	ALPHA = a * wet;
	ROUGHNESS = 0.18;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, n) * gi_shade(wp, n), 1.0);
		RADIANCE = vec4(gi_mirror(wp, reflect(normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), n), ROUGHNESS), 1.0);
	}
	WEB_LIGHT
}
