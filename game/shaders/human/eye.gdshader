shader_type spatial;
render_mode unshaded;
// Both eyes. The surface is the cornea, the iris lies 3 mm behind it and is seen through the bent light.
// CUSTOM0: the place in the eye, millimetres, -z is where it looks; w: -1 left, 1 right.
#include "res://shaders/web_bones.gdshaderinc"
#include "res://shaders/house/near_lens.gdshaderinc"
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "res://shaders/house/gi.gdshaderinc"
#include "face.gdshaderinc"
uniform vec3 iris_inner : source_color = vec3(0.52, 0.33, 0.16);
uniform vec3 iris_outer : source_color = vec3(0.26, 0.31, 0.22);
uniform float pupil = 0.35;              // 0 small .. 1 large
uniform vec2 lids = vec2(0.0);
uniform vec4 look = vec4(0.0);           // how each eye is turned: yaw and pitch of the left one, of the right one
const float CORNEA = 7.8;
const float CORNEA_AT = 5.35;
const float IRIS_AT = 9.6;
const float IRIS = 6.0;
varying vec3 at;
varying vec3 camera;
varying float side;

void vertex() {
	WEB_BONES
	at = CUSTOM0.xyz;
	side = CUSTOM0.w;
	camera = at + (inverse(mat3(MODELVIEW_MATRIX)) * -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz) * 1000.0;       // good enough: the eye turns little
}

void fragment() {
	if (lens_eats(FRAGCOORD.xy, length(VERTEX), 0.62, 0.30, 0.0)) discard;
	vec3 mid = vec3(0.0, 0.0, -CORNEA_AT);
	float far_ = length(at.xy), clear_ = (1.0 - smoothstep(5.5, 6.3, far_)) * step(at.z, 0.0);
	vec3 n = normalize(mix(at, at - mid, clear_)), d = normalize(at - camera), r = refract(d, n, 1.0 / 1.336);
	vec2 hit = (at + r * ((-IRIS_AT - at.z) / max(r.z, 0.05))).xy;
	float f = length(hit), ang = atan(hit.y, hit.x), hole = mix(1.35, 3.3, pupil), px = max(fwidth(f), 0.02);
	float t = clamp((f - hole) / (IRIS - hole), 0.0, 1.0);
	float fine = noise(vec3(cos(ang) * 9.0, sin(ang) * 9.0, f * 0.5)) * 0.55 + noise(vec3(cos(ang) * 24.0, sin(ang) * 24.0, f * 0.8)) * 0.45;
	fine *= smoothstep(0.35, 0.05, px);
	vec3 c = mix(web_lin3(iris_inner), web_lin3(iris_outer), smoothstep(0.10, 0.65, t + fine * 0.18)) * (0.85 + 0.45 * fine);
	c *= mix(1.0, 0.22, smoothstep(0.78, 1.0, t));
	c = mix(c, vec3(0.004), smoothstep(hole + px, hole - px, f));
	vec3 white = vec3(0.80, 0.765, 0.735) * mix(1.0, 0.86, smoothstep(9.0, 12.0, far_));
	float vein = smoothstep(0.86, 1.0, 1.0 - abs(noise(vec3(at.xy * 0.55, 4.0)))) * smoothstep(6.5, 11.0, far_);
	white = mix(white, vec3(0.70, 0.32, 0.28), 0.30 * vein + 0.10 * smoothstep(8.0, 11.5, far_));
	c = mix(white, c, clear_);
	// shade of the lids, in the space of the head
	vec2 g = side < 0.0 ? look.xy : look.zw;
	vec3 e = vec3(at.x, cos(g.y) * at.y - sin(g.y) * at.z, cos(g.y) * at.z + sin(g.y) * at.y);
	e = vec3(cos(g.x) * e.x + sin(g.x) * e.z, e.y, cos(g.x) * e.z - sin(g.x) * e.x);
	vec2 u = on_ball(vec3(e.x * side, e.yz));
	float shut = side < 0.0 ? lids.x : lids.y, line = mix(lid_down(u.x), lid_up(u.x), 0.12);
	float above = mix(lid_up(u.x), line, shut) - u.y, below = u.y - mix(lid_down(u.x), line, max(shut, 0.0));
	float shade = smoothstep(-0.8, 3.6, above) * smoothstep(-0.8, 1.3, below) * smoothstep(-16.5, -11.0, u.x) * smoothstep(17.0, 11.5, u.x);
	ALBEDO = c;
	AO = mix(0.22, 1.0, shade);
	AO_LIGHT_AFFECT = 0.8;
	ROUGHNESS = 0.07;
	SPECULAR = 0.5;
	LIGHT_VERTEX = VERTEX + NORMAL * 0.014;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), w = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, wn) * 1.2, 1.0);
		RADIANCE = vec4(gi_mirror(wp, reflect(w, wn), 0.07), 1.0);
	}
	WEB_LIGHT
}
