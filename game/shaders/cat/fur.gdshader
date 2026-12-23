shader_type spatial;
render_mode cull_back, shadows_disabled;
// The coat: many thin layers in one mesh. The layer comes from VERTEX_ID, the outermost layer is drawn first.
// COLOR: r length / 30 mm, g paler, b bare, a shade.  CUSTOM0: rest place, lie.  CUSTOM1: share of head, leg, tail, inside of the ear.
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "life.gdshaderinc"
#include "marks.gdshaderinc"
#include "coat.gdshaderinc"
#include "fur_light.gdshaderinc"
uniform sampler3D strands : filter_linear_mipmap, repeat_enable;
uniform sampler3D tufts : filter_linear_mipmap, repeat_enable;
uniform int points = 1;                   // vertices of one layer
uniform float layers = 32.0;
uniform float gap = 0.00048;              // distance between two layers, metres
uniform float strand_tile = 0.0132;       // size of one tile of the volumes, metres
uniform float tuft_tile = 0.045;
uniform vec2 rise = vec2(1.05, 0.50);     // angle between hair and skin at the root and at the tip, radians
uniform float clump = 0.55;
varying vec4 root;                        // rest place, height 0..1
varying vec4 mask;
varying vec4 part;
varying float long_;                      // length of the hair, metres

void vertex() {
	long_ = COLOR.r * 0.030;
	mask = COLOR;
	part = CUSTOM1;
	vec3 v = VERTEX, n = NORMAL, t = TANGENT;
	live(CUSTOM0.xyz, CUSTOM1.x, v, n, t);
	float k = layers - 1.0 - float(VERTEX_ID / points);       // 0 is the lowest layer
	vec2 a = mix(mix(rise, vec2(0.75, 0.22), wet), vec2(1.50, 1.35), puff * (1.0 - CUSTOM1.x * 0.6));
	float many = clamp(long_ * sin(mix(a.x, a.y, 0.5)) / gap, 6.0, layers);
	float h = (k + 1.0) / many;
	float bend = mix(a.x, a.y, h * 0.5), now = mix(a.x, a.y, h);
	VERTEX = v + (n * sin(bend) + t * cos(bend)) * h * long_;
	NORMAL = n;
	hair = normalize(mat3(MODELVIEW_MATRIX) * (n * sin(now) + t * cos(now)));
	root = vec4(CUSTOM0.xyz, h);
	if (h > 1.0 + 1.0 / many || long_ < 0.0004) VERTEX = vec3(0.0 / 0.0);
}

void fragment() {
	float h = root.w;
	vec4 tuft = texture(tufts, root.xyz / tuft_tile);
	vec3 way = (tuft.xyz * 2.0 - 1.0) * 1.6 * tuft_tile / 16.0;
	vec3 at = root.xyz + way * clump * h * h;
	vec2 s = texture(strands, at / strand_tile).rg;
	float tall = s.r * mix(0.80, 1.06, tuft.a) * 1.12;
	if (h > tall || long_ < 0.0005) discard;
	if (part.x > 0.5) {
		vec2 bare = bare_at(root.xyz * 1000.0 - vec3(0.0, EYE_AT.yz));
		if (max(bare.x, bare.y) > 0.5) discard;
	}
	float tip = h / tall;
	vec3 mm = at * 1000.0;
	ALBEDO = hair_color(mm, part, mask.g, tip, s.g) * mix(1.0, 0.45, wet);
	cover_ = (1.0 - h) * long_ * 1000.0;
	AO = exp(-cover_ * 0.11);
	AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
	LIGHT_VERTEX = VERTEX + NORMAL * (0.004 + (1.0 - h) * long_);
}
