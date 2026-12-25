shader_type spatial;
// A cat's eye. The surface is the cornea, the iris lies 5 mm behind it and is seen through the bent light.
// Eye space: millimetres, -z is where the eye looks, y up.
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "eye_shape.gdshaderinc"
#include "room.gdshaderinc"
#include "flow.gdshaderinc"
uniform vec3 iris_inner : source_color = vec3(0.50, 0.31, 0.145);
uniform vec3 iris_middle : source_color = vec3(0.355, 0.415, 0.205);
uniform vec3 iris_outer : source_color = vec3(0.195, 0.345, 0.225);
uniform vec3 shine_back : source_color = vec3(0.55, 1.0, 0.60);
uniform float pupil = 0.35;
uniform float shut = 0.0;
uniform vec2 look = vec2(0.0);           // gaze: yaw, pitch
uniform float side = 1.0;                // 1 right eye, -1 left eye
uniform mat4 to_cat = mat4(1.0);         // from the world to the space of the cat, only right while it flows
const float BALL = 10.3;
const float CORNEA = 8.9;
const float CORNEA_AT = 2.65;
const float IRIS_AT = 6.6;
const float IRIS = 8.3;
varying vec3 at;
varying vec3 camera;
varying vec3 iris_n;                     // normal of the iris, view space
varying float in_pupil;
varying float on_iris;

void vertex() {
	at = VERTEX * 1000.0;
	camera = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz * 1000.0;
	if (flows()) {
		mat4 m = to_cat * MODEL_MATRIX;
		vec3 v = (m * vec4(VERTEX, 1.0)).xyz, n = vec3(0.0, 1.0, 0.0), t = vec3(0.0, 0.0, 1.0);
		flow(vec3(0.0), vec4(1.0, 0.0, 0.0, 0.0), v, n, t);
		VERTEX = (inverse(m) * vec4(v, 1.0)).xyz;
	}
}

void fragment() {
	if (lens_eats(FRAGCOORD.xy, lens_line(CAMERA_POSITION_WORLD, lens_a, lens_b), 0.46, 0.22, 0.10)) discard;
	vec3 mid = vec3(0.0, 0.0, -CORNEA_AT);
	float clear_ = smoothstep(0.05, -0.25, length(at - mid) - CORNEA - 0.05) * step(at.z, 0.0);
	clear_ = 1.0 - smoothstep(7.6, 8.3, length(at.xy)) * 1.0;
	clear_ *= step(at.z, 0.0);
	vec3 n = normalize(mix(at, at - mid, clear_));
	vec3 d = normalize(at - camera);
	vec3 r = refract(d, n, 1.0 / 1.336);
	vec2 hit = (at + r * ((-IRIS_AT - at.z) / max(r.z, 0.05))).xy;
	float far = length(hit), ang = atan(hit.y, hit.x);

	// the pupil: two arcs that meet above and below, a circle when it is wide open
	float a = mix(0.50, 6.5, pow(pupil, 0.9)), b = mix(6.0, 6.5, pupil), big = (a * a + b * b) / (2.0 * a);
	float hole = length(vec2(abs(hit.x) + big - a, hit.y)) - big;
	hole = mix(hole, ell2(hit, vec2(a, b)), smoothstep(0.15, 0.55, pupil));       // the wider it opens, the rounder its ends
	float px = max(fwidth(hole), 0.02);
	in_pupil = smoothstep(px, -px, hole);

	// the iris: threads from the pupil to the rim
	float t = clamp(hole / max(IRIS - (far - hole), 0.5), 0.0, 1.0);
	float wave = noise(vec3(hit * 0.55, 3.0)) * 0.9;
	float fine = noise(vec3(cos(ang) * 11.0, sin(ang) * 11.0, far * 0.55 + wave)) * 0.55 + noise(vec3(cos(ang) * 27.0, sin(ang) * 27.0, far * 0.9)) * 0.45;
	float sharp = smoothstep(0.30, 0.05, px);
	fine *= sharp;
	vec3 c = mix(iris_inner, iris_middle, smoothstep(0.00, 0.30, t + fine * 0.12));
	c = mix(c, iris_outer, smoothstep(0.35, 0.95, t + fine * 0.12));
	c *= 0.80 + 0.42 * fine + 0.12 * noise(vec3(hit * 1.1, 9.0));
	c *= mix(0.45, 1.0, smoothstep(0.0, 0.10, t));                          // dark hem of the pupil
	c *= mix(1.0, 0.10, smoothstep(6.9, 8.2, far));                         // dark ring at the rim
	c = mix(c, vec3(0.004), in_pupil);
	vec3 white = mix(vec3(0.55, 0.50, 0.47), vec3(0.10, 0.08, 0.075), smoothstep(9.2, 8.2, length(at.xy)));
	on_iris = clear_;

	// shade of the lids and of the wet edge
	vec3 e = at;
	e = vec3(cos(look.x) * e.x + sin(look.x) * e.z, e.y, cos(look.x) * e.z - sin(look.x) * e.x);
	e = vec3(e.x, cos(look.y) * e.y - sin(look.y) * e.z, sin(look.y) * e.y + cos(look.y) * e.z);
	vec3 k = eye_space(e * vec3(side, 1.0, 1.0) * EYE_BIG);
	vec2 u = k.xy / max(k.z, 2.0) * 10.5;
	float line = mix(lid_down(u.x), lid_up(u.x), 0.22);
	float above = mix(lid_up(u.x), line, shut) - u.y, below = u.y - mix(lid_down(u.x), line, shut);
	float shade = smoothstep(-0.5, 4.2, above) * smoothstep(-0.8, 1.6, below);
	c = mix(white, c, clear_);
	// the inner corner: a fold of pink skin, always wet
	float nook = smoothstep(-6.6, -8.4, u.x + 0.35 * u.y * 0.3 + 0.4 * noise(at * 0.9));
	c = mix(c, vec3(0.36, 0.20, 0.19), nook);
	on_iris *= 1.0 - nook;
	ALBEDO = c;
	AO = mix(0.12, 1.0, shade);
	AO_LIGHT_AFFECT = 0.75;
	ROUGHNESS = 0.06;
	SPECULAR = 0.55;
	vec3 wet = n + vec3(0.0, 0.9, 0.0) * smoothstep(0.75, 0.15, below) + vec3(0.0, -0.5, 0.0) * smoothstep(0.6, 0.1, above);
	mat3 to_view = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX);
	NORMAL = normalize(to_view * normalize(wet));
	iris_n = normalize(to_view * normalize(vec3(-hit / IRIS * 0.55, -1.0)));
	LIGHT_VERTEX = VERTEX + normalize(to_view * vec3(0.0, 0.0, -1.0)) * 0.016;      // in front of the lids, or the coarse shadow of the coat would cover the eye
	IRRADIANCE = room_here(VERTEX, NORMAL, INV_VIEW_MATRIX);
	RADIANCE = room_mirror(VERTEX, NORMAL, ROUGHNESS, INV_VIEW_MATRIX);
}

void light() {
	vec3 n = normalize(NORMAL), h = normalize(LIGHT + VIEW);
	float nl = clamp(dot(n, LIGHT), 0.0, 1.0), nh = clamp(dot(n, h), 0.0, 1.0);
	float a2 = LIGHT_IS_DIRECTIONAL ? 0.00035 : 0.0012, q = nh * nh * (a2 - 1.0) + 1.0;
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * min(a2 / (PI * q * q) * 0.012, 14.0) * nl;
	vec3 i = normalize(iris_n);
	float inner = clamp(dot(i, LIGHT) * 0.75 + 0.25, 0.0, 1.0);             // light spreads behind the cornea
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? 1.0 : LAMP_GAIN) * mix(nl, inner * 1.25, on_iris) / PI;
	float back = pow(clamp(dot(LIGHT, VIEW), 0.0, 1.0), 26.0) * clamp(dot(i, VIEW), 0.0, 1.0);
	SPECULAR_LIGHT += shine_back * LIGHT_COLOR * ATTENUATION * back * in_pupil * on_iris * smoothstep(0.35, 0.95, pupil) * 0.55;
}
