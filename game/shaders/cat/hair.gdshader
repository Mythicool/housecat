shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Single longer hairs that stand out of the coat and make its edge soft. Every hair is a ribbon that turns to the camera.
// All corners of a ribbon carry the data of its root (like the coat). VERTEX_ID tells which corner it is.
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "life.gdshaderinc"
#include "marks.gdshaderinc"
#include "coat.gdshaderinc"
#include "fur_light.gdshaderinc"
uniform sampler3D tufts : filter_linear, repeat_enable;
uniform int points = 1;                   // number of hairs
uniform int rows = 5;                     // cross lines of one ribbon
uniform float tuft_tile = 0.045;
uniform float clump = 0.55;
uniform float thick = 0.000072;           // metres
uniform float amount = 1.0;
const float THIN = 0.45;                  // no ribbon is thinner than this many pixels
varying vec3 tone;

void vertex() {
	int corner = VERTEX_ID / points;
	float s = float(corner / 2) / float(rows - 1), side = float(corner % 2) * 2.0 - 1.0;
	vec3 r = hash3(CUSTOM0.xyz * 4111.0), r2 = hash3(CUSTOM0.xyz * 3001.0 + 9.0);
	vec3 v = VERTEX, n = NORMAL, t = TANGENT;
	live(CUSTOM0.xyz, CUSTOM1.x, v, n, t);
	bool free_ = CUSTOM1.w > 1.5;         // tufts in the ears: they follow their own direction
	float long_ = COLOR.r * 0.030 * pressed(CUSTOM0.xyz) * (free_ ? 0.7 + 0.5 * r.x : 0.86 + 0.24 * r.x) * (1.0 - 0.5 * (CUSTOM1.y > 0.5 && CUSTOM0.y < 0.026 ? toe_gap(CUSTOM0.xyz * 1000.0) : 0.0));
	vec2 a = rise_of(CUSTOM0.w, CUSTOM1.x) + (r.y - 0.5) * 0.18;
	vec3 b = normalize(cross(n, t));
	t = normalize(t + b * (r.z - 0.5) * 0.45);
	if (free_) a = vec2(0.0, 0.35);
	float h = free_ ? s : mix(mix(0.30, 0.08, CUSTOM1.x), 1.0, s);
	float bend = mix(a.x, a.y, h * 0.5), now = mix(a.x, a.y, h);
	vec3 p = v + (n * sin(bend) + t * cos(bend)) * h * long_;
	if (!free_) {
		vec3 way = (textureLod(tufts, CUSTOM0.xyz / tuft_tile, 0.0).xyz * 2.0 - 1.0) * 1.6 * tuft_tile / 16.0;
		way -= n * dot(way, n);
		p -= way * clump * h * h * 0.6;
	}
	vec4 at = MODELVIEW_MATRIX * vec4(p, 1.0);
	mat3 m = mat3(MODELVIEW_MATRIX);
	hair = normalize(m * (n * sin(now) + t * cos(now)));
	vec3 nv = normalize(m * n), eye = normalize(-at.xyz);
	float pixel = 2.0 * -at.z / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float want = thick * mix(1.0, 0.72, CUSTOM1.x) * (1.0 - 0.75 * s * s), wide = max(want, pixel * THIN);
	vec3 across = normalize(cross(hair, eye));
	at.xyz += across * side * wide * 0.5;
	VERTEX = (inverse(MODELVIEW_MATRIX) * at).xyz;
	NORMAL = n;
	cover_ = (1.0 - h) * long_ * 1000.0 * 0.7;
	vec3 mm = CUSTOM0.xyz * 1000.0;
	tone = free_ ? fur_pale * (0.7 + 0.5 * r2.x) : hair_color(mm, CUSTOM1, COLOR.g, 0.35 + 0.65 * h, r2.x);
	float gap_ = CUSTOM1.y > 0.5 && mm.y < 26.0 ? toe_gap(mm) : 0.0;
	tone *= mix(1.0, 0.45, wet) * mix(0.55, 1.0, min(CUSTOM1.w, 1.0)) * (1.0 - 0.6 * gap_);
	// thin hairs that would be smaller than a pixel become fewer, not dimmer, so nothing flickers
	float root_pixel = 2.0 * -(MODELVIEW_MATRIX * vec4(v, 1.0)).z / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float share = clamp(thick / (root_pixel * THIN) * 1.25, 0.0, 1.0), facing = dot(nv, eye);
	tone = mix(tone, hair_color(mm, CUSTOM1, COLOR.g, 0.8, 0.5), free_ ? 0.0 : 0.6 * smoothstep(1.0, 0.4, share));
	bool gone = r2.y > amount * share || facing < -0.45 || long_ < 0.0006;
	if (!free_ && CUSTOM1.x > 0.5) {
		vec2 bare = bare_at(mm - vec3(0.0, EYE_AT.yz));
		if (max(bare.x, bare.y) > 0.2 || nose_solid(mm - vec3(0.0, EYE_AT.yz)) < 0.9) gone = true;
	}
	if (gone) VERTEX = vec3(0.0 / 0.0);
}

void fragment() {
	ALBEDO = tone;
	AO = exp(-cover_ * 0.08);
	AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
	LIGHT_VERTEX = VERTEX + NORMAL * 0.006;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
