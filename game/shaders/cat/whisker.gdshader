shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Whiskers: ribbons that turn to the camera, thick at the root and thin at the tip. All corners carry the data of the root.
// NORMAL: direction at the root, TANGENT: where it bends to, COLOR: r length / 0.1 m, g bend, b 1 = on the lip (moves), a random.
#include "room.gdshaderinc"
#include "life.gdshaderinc"
uniform int points = 1;
uniform int rows = 14;
uniform float forward = 0.0;              // -1 flat along the cheeks, 0 at ease, 1 pushed ahead
uniform vec3 sway = vec3(0.0);            // how far the tips lag behind (metres, space of the cat)
uniform vec3 color : source_color = vec3(0.86, 0.86, 0.85);
uniform float thick = 0.000198;
varying float fade;
varying float s_;
varying float tone;
varying vec3 dir;

void vertex() {
	int corner = VERTEX_ID / points;
	float s = float(corner / 2) / float(rows - 1), side = float(corner % 2) * 2.0 - 1.0;
	s = pow(s, 1.25);                    // more cross sections near the root
	float long_ = COLOR.r * 0.1;
	vec3 up = normalize(mat3(head_now) * vec3(0.0, 1.0, 0.0)), d = NORMAL, c = TANGENT * COLOR.g;
	// Follow the same cheek and lid motion as the fur at the root.
	vec3 start = VERTEX;
	live(CUSTOM0.xyz, 1.0, start, d, c);
	float right = CUSTOM0.x > 0.0 ? 1.0 : -1.0;
	// The high rows have to clear the cheekbone as the fan folds back.
	float sweep = 0.66 - 0.26 * smoothstep(0.272, 0.277, CUSTOM0.y);
	float a = forward * (forward > 0.0 ? 0.72 : sweep) * COLOR.b * right;
	d = spin(d, up, a);
	c = spin(c, up, a) * (forward > 0.0 ? 1.0 - 0.6 * forward : 1.0 + 0.18 * forward * COLOR.b);
	// Start 0.35 mm below the surface. The stiff base rises through the down
	// along the normal of the whisker pad before the shaft sweeps out.
	vec3 out_ = (CUSTOM0.xyz * 1000.0 - vec3(0.0, EYE_AT.yz) - vec3(7.9 * right, -15.4, -17.4)) / vec3(81.0, 56.25, 102.01);
	vec3 rise = normalize(mat3(head_now) * out_) * COLOR.b;
	float base = exp(-s * long_ * 500.0);
	vec3 curve = c + sway / 0.06;
	vec3 p = start + rise * (0.00111 - 0.00146 * base) + (d + curve * s) * (s * long_);
	vec3 along = normalize(d + 2.0 * curve * s + rise * (0.73 * base)), n_ = up;
	flow(CUSTOM0.xyz, vec4(1.0, 0.0, 0.0, 0.0), p, n_, along);
	vec4 at = MODELVIEW_MATRIX * vec4(p, 1.0);
	dir = normalize(mat3(MODELVIEW_MATRIX) * along);
	float pixel = 2.0 * -at.z / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float want = thick * (0.54 + 0.46 * long_ / 0.06) * (0.63 + 0.37 * COLOR.b) * (0.85 + 0.28 * COLOR.a) * (1.0 - 0.96 * s);
	float wide = max(want, pixel * 1.15);
	fade = clamp(want / wide * 1.15, 0.0, 1.0);
	at.xyz += normalize(cross(dir, -normalize(at.xyz))) * side * wide * 0.5;
	VERTEX = (inverse(MODELVIEW_MATRIX) * at).xyz;
	room = room_light((MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * up));
	NORMAL = up;
	s_ = s;
	tone = mix(0.76, 1.08, COLOR.a);
}

void fragment() {
	if (lens_eats(FRAGCOORD.xy, lens_line(CAMERA_POSITION_WORLD, lens_a, lens_b), 0.46, 0.22, 0.10)) discard;
	ALBEDO = color * tone * mix(0.10, 1.0, smoothstep(0.01, 0.16, s_));
	ALPHA = fade * mix(0.95, 0.60, s_);
	ROUGHNESS = 0.5;
	IRRADIANCE = room;
	RADIANCE = room;
}

void light() {
	float tl = dot(normalize(dir), LIGHT), across = sqrt(max(1.0 - tl * tl, 0.0));
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * across * 0.62 / PI;
	float a = dot(normalize(dir), normalize(LIGHT + VIEW));
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * pow(max(1.0 - a * a, 0.0), 60.0) * 0.05;
}
