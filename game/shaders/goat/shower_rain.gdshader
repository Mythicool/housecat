shader_type spatial;
// Water out of the shower, as thin lines that fall, and the steam round it. UV.x round, UV.y down. UV2.x: 0 lines, 1 steam.
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled, unshaded;
#include "res://shaders/house/gi.gdshaderinc"
global uniform float game_time;
uniform float on = 0.0;
uniform float cold = 0.0;        // no steam then
varying vec3 wpos;
varying float steam;
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rnd(i), rnd(i + vec2(1.0, 0.0)), f.x), mix(rnd(i + vec2(0.0, 1.0)), rnd(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	steam = UV2.x;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 light = gi_on > 0.5 ? gi_light(wpos, vec3(0.0, 1.0, 0.0)) : vec3(0.6);
	if (steam > 0.5) {
		float s = noise(vec2(UV.x * 7.0, UV.y * 3.0 + game_time * 0.35)) * noise(vec2(UV.x * 15.0 + 3.0, UV.y * 6.0 + game_time * 0.55));
		ALBEDO = light;
		ALPHA = smoothstep(0.12, 0.7, s) * 0.45 * on * (1.0 - cold) * sin(3.14159 * UV.y) * smoothstep(0.0, 0.25, abs(dot(normalize(NORMAL), VIEW)));
	} else {
		float line = floor(UV.x * 44.0);
		float x = abs(fract(UV.x * 44.0) - 0.5);
		float drop = fract(UV.y * (2.0 + rnd(vec2(line, 3.0))) - game_time * (2.3 + rnd(vec2(line, 1.0))) + rnd(vec2(line, 2.0)));
		ALBEDO = light * 1.25;
		ALPHA = on * smoothstep(0.16, 0.05, x) * smoothstep(0.0, 0.15, drop) * smoothstep(1.0, 0.55, drop) * 0.55;
	}
	WEB_OUT
}
