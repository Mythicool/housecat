shader_type spatial;
// The curtain round the bath. It hangs on an oval rail and is one long strip: UV.x along the strip, UV.y down. shut: 0 gathered at the wall .. 1 all the way round.
render_mode unshaded, cull_disabled;
#include "res://shaders/house/gi.gdshaderinc"
global uniform float game_time;
uniform vec3 rail = vec3(0.65, 1.58, 0.27);     // width, length, radius of the corners
uniform float top = 1.945;
uniform float tall = 1.44;
uniform float shut = 0.0;
uniform float shake = 0.0;                      // somebody in there does not like it
uniform vec3 poke = vec3(0.0, 1.5, -0.42);      // metres that somebody leans out, below which height the cloth goes along, where
uniform vec3 tint : source_color = vec3(0.91, 0.86, 0.74);
varying vec3 wpos;
varying vec3 wn;

// a: metres along the rail, from the back corner of the wall side, past the head end, the room side and the foot end. xy place, zw outward
vec4 on_rail(float a) {
	float w = rail.x - 2.0 * rail.z, d = rail.y - 2.0 * rail.z, c = rail.z * 1.5707963;
	float hx = rail.x * 0.5, hz = rail.y * 0.5, r = rail.z;
	if (a < d) return vec4(-hx, d * 0.5 - a, -1.0, 0.0);                           // wall side, to -z
	a -= d;
	if (a < c) { float t = a / r; return vec4(-hx + r - r * cos(t), -hz + r - r * sin(t), -cos(t), -sin(t)); }
	a -= c;
	if (a < w) return vec4(-w * 0.5 + a, -hz, 0.0, -1.0);
	a -= w;
	if (a < c) { float t = a / r; return vec4(hx - r + r * sin(t), -hz + r - r * cos(t), sin(t), -cos(t)); }
	a -= c;
	if (a < d) return vec4(hx, -d * 0.5 + a, 1.0, 0.0);                            // room side, to +z
	a -= d;
	if (a < c) { float t = a / r; return vec4(hx - r + r * cos(t), hz - r + r * sin(t), cos(t), sin(t)); }
	a -= c;
	return vec4(w * 0.5 - a, hz, 0.0, 1.0);
}

vec3 cloth(vec2 u) {
	float a = 0.20 + u.x * mix(0.63, 3.75, shut);
	vec4 p = on_rail(a);
	float fold = sin(u.x * 6.2831853 * 26.0) * mix(0.023, 0.014, shut) * (0.55 + 0.45 * u.y);
	fold += u.y * 0.012 * sin(a * 7.0 + game_time * 0.9);
	fold += shake * 0.055 * u.y * sin(a * 9.0 - game_time * 31.0);
	float y = top - u.y * tall;
	float by = (p.y - poke.z) / 0.24;
	fold += poke.x * max(p.z, 0.0) * exp(-by * by) * smoothstep(poke.y + 0.03, poke.y - 0.05, y) * smoothstep(poke.y - 1.0, poke.y - 0.3, y);
	return vec3(p.x + p.z * fold, top - u.y * tall + 0.005 * sin(u.x * 90.0) * u.y, p.y + p.w * fold);
}

void vertex() {
	vec3 p = cloth(UV);
	vec3 s = cloth(UV + vec2(0.002, 0.0)) - p, t = cloth(UV + vec2(0.0, 0.01)) - p;
	VERTEX = p;
	NORMAL = normalize(cross(s, t) + vec3(1e-6));
	wpos = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 to_eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 n = normalize(dot(wn, to_eye) > 0.0 ? wn : -wn);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float hem = smoothstep(0.972, 0.975, UV.y) * 0.10 + smoothstep(0.02, 0.017, UV.y) * 0.12;
	float weave = 0.97 + 0.03 * sin(UV.y * 900.0) * smoothstep(2.0, 0.5, -VERTEX.z);
	ALBEDO = web_lin3(tint) * weave * (1.0 - hem);
	ROUGHNESS = 0.72;
	SPECULAR = 0.3;
	BACKLIGHT = web_lin3(tint) * 0.35;
	if (gi_on > 0.5) {
		IRRADIANCE = vec4(gi_light(wpos, n) * gi_shade(wpos, n), 1.0);
		RADIANCE = vec4(gi_light(wpos, n) * 0.3, 1.0);
	}
	WEB_LIGHT_THIN
}
