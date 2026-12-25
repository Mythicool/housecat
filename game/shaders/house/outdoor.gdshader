shader_type spatial;
// Everything in the garden: light from the sky, snow on all upper sides, haze with distance. Cheap, because it is only seen through glass.
render_mode unshaded;
#include "res://shaders/house/gi.gdshaderinc"
global uniform float night;
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D tex_col : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D tex_relief : filter_linear_mipmap, repeat_enable;
uniform vec2 tile = vec2(1.0);
uniform float gain = 0.0;
uniform float snow = 1.0;           // how much snow lies on it
uniform float boards = 0.0;         // height of the wall boards in metres, 0 = none
uniform float ground = 0.0;         // 1: this is the snow cover itself, with footprints of wind and glitter
varying vec3 wp;
varying vec3 wn;

float hash(vec2 p) { uvec2 q = uvec2(ivec2(p) + 65536); uint n = q.x * 1597334677u ^ q.y * 3812015801u; n = n * 1664525u + 1013904223u; n ^= n >> 16u; n *= 1664525u; return float(n ^ (n >> 15u)) / 4294967295.0; }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

void fragment() {
	vec3 a = web_lin4(tint).rgb * COLOR.rgb;
	float rough = 0.9;
	if (gain > 0.0) {
		a *= web_lin4(texture(tex_col, UV / tile)).rgb;
		vec4 r = texture(tex_relief, UV / tile);
		vec2 s = (r.xy * 2.0 - 1.0) / gain * (1.0 - 0.7 * ground);
		NORMAL = normalize(NORMAL + TANGENT * s.x + BINORMAL * s.y);
		rough = r.z;
	}
	if (boards > 0.0) {
		float b = fract(wp.y / boards), w = fwidth(wp.y) / boards;
		a *= mix(1.0, 0.62 + 0.38 * smoothstep(0.0, 0.10 + w, b) - 0.06 * b, clamp(0.35 / max(w, 1e-4) - 0.4, 0.0, 1.0));
	}
	float n = noise(wp.xz * 9.0 + wp.y * 3.0) * 0.6 + noise(wp.xz * 31.0 + wp.y * 11.0) * 0.4;
	float cover = max(smoothstep(0.42, 0.62, wn.y + (n - 0.5) * 0.5) * snow, ground);
	a = mix(a, vec3(0.80, 0.84, 0.90), cover);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = a;
	ROUGHNESS = mix(rough, 0.75, cover);
	SPECULAR = 0.25;
	vec3 w = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 l = mix(sky_side, w.y > 0.0 ? sky_up * 1.15 : sky_down * 0.8, abs(w.y));
	IRRADIANCE = vec4(l * 0.75 + sky_side * 0.15 + gi_lamp_out(wp, w), 1.0);
	RADIANCE = vec4(l * 0.5, 1.0);
	float d = length(VERTEX);
	WEB_LIGHT
	ALBEDO = mix(web_srgb(sky_side * (0.72 - 0.30 * night)), ALBEDO, exp(-max(d - 12.0, 0.0) * 0.0045));         // haze
}
