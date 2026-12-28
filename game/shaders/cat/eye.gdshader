shader_type spatial;
// A cat's eye. The surface is the cornea, the iris lies 5 mm behind it and is seen through the bent light.
// Eye space: millimetres, -z is where the eye looks, y up.
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "eye_shape.gdshaderinc"
#include "room.gdshaderinc"
#include "flow.gdshaderinc"
uniform vec3 iris_inner : source_color = vec3(0.47, 0.355, 0.192);
uniform vec3 iris_middle : source_color = vec3(0.438, 0.50, 0.316);
uniform vec3 iris_outer : source_color = vec3(0.267, 0.379, 0.296);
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
	float clear_ = (1.0 - smoothstep(7.6, 8.3, length(at.xy))) * step(at.z, 0.0);
	vec3 n = normalize(mix(at, at - mid, clear_));
	vec3 d = normalize(at - camera);
	vec3 r = refract(d, n, 1.0 / 1.336);
	vec2 hit = (at + r * ((-IRIS_AT - at.z) / max(r.z, 0.05))).xy;
	float far = length(hit);

	// Two arcs open into a circle. Leave a ring of pigment visible through the cornea.
	float a = mix(0.27, 5.43, pupil);
	float b = mix(5.28, 5.43, pupil);
	float big = (a * a + b * b) / (2.0 * a);
	float hole = length(vec2(abs(hit.x) + big - a, hit.y)) - big;
	hole = mix(hole, ell2(hit, vec2(a, b)), smoothstep(0.18, 0.80, pupil));
	float px = max(fwidth(hole), 0.02);
	in_pupil = smoothstep(px, -px, hole);

	// Fibres curve a little on their way out from the pupil. Sample around a circle to avoid an angular seam.
	float t = clamp(hole / max(IRIS - (far - hole), 0.5), 0.0, 1.0);
	vec2 ray = hit / max(far, 0.001);
	float seed = 7.0 * side;
	float cloud = noise(vec3(hit * 0.64, seed));
	ray += vec2(-ray.y, ray.x) * cloud * 0.025;
	float fan = noise(vec3(ray * 13.0, far * 0.33 + seed));
	float sharp = smoothstep(0.32, 0.045, px);
	float thread = noise(vec3(ray * 45.0, far * 0.75 + seed)) * sharp;
	float fibre = noise(vec3(ray * 87.0, far * 1.15 + seed)) * smoothstep(0.16, 0.05, px);
	float grain = noise(vec3(hit * 4.1, seed)) * sharp;
	float collar = t + 0.16 * fan + 0.115 * thread + 0.083 * cloud;
	vec3 c = mix(iris_inner, iris_middle, smoothstep(0.02, 0.43, collar));
	c = mix(c, iris_outer, smoothstep(0.32, 0.88, t + 0.11 * fan + 0.07 * grain));
	c *= 0.71 + 0.31 * fan + 0.34 * thread + 0.18 * cloud + 0.16 * grain + 0.31 * fibre;
	c += vec3(0.048, 0.038, 0.012) * smoothstep(0.08, 0.0, abs(collar - 0.27)) * sharp;
	// Broken patches of pigment between the fibres, shaded by the upper lid.
	float speck = smoothstep(0.38, 0.69, cloud + 0.37 * grain - 0.21 * fan);
	c *= 1.0 - 0.5 * speck * sharp * smoothstep(0.10, 0.48, t);
	// Let the fibres break up the edge of the pupil and the iris collarette.
	float margin = hole + 0.055 * thread + 0.04 * grain;
	float band = t + 0.11 * fan + 0.06 * thread;
	c *= 1.0 - 0.20 * smoothstep(0.15, 0.02, abs(band - 0.31)) * sharp;
	c += iris_inner * (0.20 + 0.11 * fibre) * smoothstep(0.08, 0.012, abs(band - 0.39)) * sharp;
	c *= mix(0.14, 1.0, smoothstep(0.0, 0.34, margin));                       // pigmented edge of the pupil
	c *= mix(1.0, 0.08, smoothstep(6.74, 8.05, far + 0.19 * fan));
	// A faint return along the lower edge of the opening.
	float bounce = smoothstep(2.0, -5.5, hit.y) * smoothstep(0.12, 0.9, pupil);
	vec3 pupil_color = vec3(0.002, 0.003, 0.0045) + vec3(0.62, 0.85, 1.0) * 0.005 * bounce;
	c = mix(c, pupil_color, in_pupil);
	vec3 white = mix(vec3(0.21, 0.165, 0.145), vec3(0.024, 0.018, 0.016), smoothstep(9.9, 8.1, length(at.xy)));
	on_iris = clear_;

	// shade of the lids and of the wet edge
	vec3 e = at;
	e = vec3(e.x, cos(look.y) * e.y - sin(look.y) * e.z, sin(look.y) * e.y + cos(look.y) * e.z);
	e = vec3(cos(look.x) * e.x - sin(look.x) * e.z, e.y, cos(look.x) * e.z + sin(look.x) * e.x);
	vec3 k = eye_space(e * vec3(side, 1.0, 1.0) * EYE_BIG);
	// Match the blink angles and the fixed corners in close_lids.
	vec2 u = k.xy / max(k.z, 2.0) * 10.5;
	float up = atan(lid_up(u.x), 10.5), down = atan(lid_down(u.x), 10.5);
	float line = mix(down, up, 0.22), angle = atan(k.y, k.z);
	float close = shut * smoothstep(EYE_WIDE + 2.3, EYE_WIDE - 0.8, abs(u.x + 0.2));
	float above = 10.5 * (mix(up, line - 0.14, close) - angle);
	float below = 10.5 * (angle - mix(down, line + 0.09, close));
	float shade = smoothstep(-0.45, 5.8, above) * smoothstep(-0.7, 1.45, below);
	c = mix(white, c, clear_);
	// the inner corner: a fold of pink skin, always wet
	float nook = smoothstep(-7.5, -9.1, u.x + 0.24 * u.y + 0.09 * noise(e * 1.5));
	c = mix(c, vec3(0.11, 0.046, 0.043), nook);
	c *= mix(0.42, 1.0, smoothstep(-0.3, 5.8, above));
	on_iris *= 1.0 - nook;
	ALBEDO = c;
	AO = mix(0.12, 1.0, shade);
	AO_LIGHT_AFFECT = 0.75;
	ROUGHNESS = 0.125;
	SPECULAR = 0.38;
	vec3 wet = n + vec3(0.0, 0.15, 0.0) * smoothstep(1.35, 0.04, below) + vec3(0.0, -0.05, 0.0) * smoothstep(1.35, 0.08, above);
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
