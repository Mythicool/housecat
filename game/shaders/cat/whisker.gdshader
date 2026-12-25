shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Whiskers: ribbons that turn to the camera, thick at the root and thin at the tip. All corners carry the data of the root.
// NORMAL: direction at the root, TANGENT: where it bends to, COLOR: r length / 0.1 m, g bend, b 1 = on the lip (moves), a random.
#include "res://shaders/web_bones.gdshaderinc"
#include "room.gdshaderinc"
uniform mat4 head_now = mat4(1.0);
uniform int points = 1;
uniform int rows = 14;
uniform float forward = 0.0;              // -1 flat along the cheeks, 0 at ease, 1 pushed ahead
uniform vec3 sway = vec3(0.0);            // how far the tips lag behind (metres, space of the cat)
uniform vec3 color : source_color = vec3(0.86, 0.86, 0.85);
uniform float thick = 0.00021;
varying float fade;
varying float s_;
varying vec3 dir;

vec3 around(vec3 v, vec3 axis, float a) { float c = cos(a); return v * c + cross(axis, v) * sin(a) + axis * dot(axis, v) * (1.0 - c); }

void vertex() {
	WEB_BONES
	int corner = VERTEX_ID / points;
	float s = float(corner / 2) / float(rows - 1), side = float(corner % 2) * 2.0 - 1.0;
	float long_ = COLOR.r * 0.1;
	vec3 up = normalize(mat3(head_now) * vec3(0.0, 1.0, 0.0)), d = NORMAL, c = TANGENT * COLOR.g;
	float right = CUSTOM0.x > 0.0 ? 1.0 : -1.0;
	float a = forward * (forward > 0.0 ? 0.75 : 0.95) * COLOR.b * right;
	d = around(d, up, a);
	c = around(c, up, a) * (forward > 0.0 ? 1.0 - 0.6 * forward : 1.0 - 0.3 * forward);
	vec3 p = VERTEX + (d * s + c * s * s) * long_ + sway * s * s * long_ / 0.06;
	vec3 along = normalize(d + 2.0 * c * s);
	vec4 at = MODELVIEW_MATRIX * vec4(p, 1.0);
	dir = normalize(mat3(MODELVIEW_MATRIX) * along);
	float pixel = 2.0 * -at.z / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float want = thick * (0.40 + 0.60 * long_ / 0.06) * (0.6 + 0.4 * COLOR.b) * (1.0 - 0.92 * s), wide = max(want, pixel * 1.1);
	fade = clamp(want / wide * 1.15, 0.0, 1.0);
	at.xyz += normalize(cross(dir, -normalize(at.xyz))) * side * wide * 0.5;
	VERTEX = (inverse(MODELVIEW_MATRIX) * at).xyz;
	room = room_light((MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * up));
	NORMAL = up;
	s_ = s;
}

void sun_on(vec3 L_, vec3 C_, vec3 N_, vec3 V_, vec3 A_, float R_, inout vec3 D_, inout vec3 S_) {
	float tl = dot(normalize(dir), L_), across = sqrt(max(1.0 - tl * tl, 0.0));
	D_ += C_ * 1.0 * across * 0.62 / PI;
	float a = dot(normalize(dir), normalize(L_ + V_));
	S_ += C_ * 1.0 * pow(max(1.0 - a * a, 0.0), 60.0) * 0.05;
}

void fragment() {
	if (lens_eats(FRAGCOORD.xy, lens_line(CAMERA_POSITION_WORLD, lens_a, lens_b), 0.46, 0.22, 0.10)) discard;
	ALBEDO = web_lin3(color) * mix(0.55, 1.0, smoothstep(0.0, 0.12, s_));
	ALPHA = fade * mix(0.95, 0.60, s_);
	ROUGHNESS = 0.5;
	IRRADIANCE = room;
	RADIANCE = room;
	WEB_LIGHT_OWN
}

