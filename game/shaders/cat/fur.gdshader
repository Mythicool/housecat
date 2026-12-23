shader_type spatial;
render_mode cull_back, shadows_disabled;
// The coat: many thin layers in one mesh. The layer comes from VERTEX_ID, the outermost layer is drawn first.
// COLOR: r length / 30 mm, g paler, b bare, a shade.  CUSTOM0: rest place, lie.  CUSTOM1: share of head, leg, tail, w open sky.
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "life.gdshaderinc"
#include "marks.gdshaderinc"
#include "coat.gdshaderinc"
#include "fur_light.gdshaderinc"
const int STEPS = 2;                      // looks between two layers
uniform sampler3D strands : filter_linear_mipmap, repeat_enable;
uniform sampler3D tufts : filter_linear_mipmap, repeat_enable;
uniform int points = 1;                   // vertices of one layer
uniform float layers = 32.0;
uniform float gap = 0.00048;              // distance between two layers, metres
uniform float strand_tile = 0.0132;       // size of one tile of the volumes, metres
uniform float tuft_tile = 0.045;
uniform float clump = 0.55;
varying vec4 root;                        // rest place, height 0..1
varying vec4 mask;
varying vec4 part;
varying float long_;                      // length of the hair, metres
varying float bent;                       // how far a lid is turned here
varying vec4 lean;                        // way of the hair along the skin for the next step down (view space), w: height of that step

void vertex() {
	long_ = COLOR.r * 0.030 * pressed(CUSTOM0.xyz);
	mask = COLOR;
	part = CUSTOM1;
	vec3 v = VERTEX, n = NORMAL, t = TANGENT;
	bent = live(CUSTOM0.xyz, CUSTOM1.x, v, n, t);
	float k = layers - 1.0 - float(VERTEX_ID / points);       // 0 is the lowest layer
	vec2 a = rise_of(CUSTOM0.w, CUSTOM1.x);
	float many = clamp(long_ * sin(mix(a.x, a.y, 0.5)) / gap, 6.0, layers);
	float h = (k + 1.0) / many, low = max(h - 1.0 / many, 0.0);
	float bend = mix(a.x, a.y, h * 0.5), now = mix(a.x, a.y, h), bend0 = mix(a.x, a.y, low * 0.5);
	VERTEX = v + (n * (sin(bend) * h * long_ + 0.0002) + t * cos(bend) * h * long_);
	NORMAL = n;
	mat3 m = mat3(MODELVIEW_MATRIX);
	hair = normalize(m * (n * sin(now) + t * cos(now)));
	lean = vec4(m * (t * (cos(bend) * h - cos(bend0) * low) * long_), h - low);
	root = vec4(CUSTOM0.xyz, h);
	if (h > 1.0 + 1.0 / many || long_ < 0.0002) VERTEX = vec3(0.0 / 0.0);
}

// Looks up the hair at a root place. Returns its height (r) and number (g). The tips lean to the middle of their tuft.
vec2 strand(vec3 p, float h, vec4 tuft) {
	vec3 way = (tuft.xyz * 2.0 - 1.0) * 1.6 * tuft_tile / 16.0;
	vec2 s = texture(strands, (p + way * clump * (1.0 + 1.5 * wet) * h * h) / (strand_tile * mix(1.0, 0.72, part.x))).rg;
	return vec2(s.r * tuft.a * 1.12, s.g);
}

void fragment() {
	float h = root.w;
	vec3 at = root.xyz;
	vec4 tuft = texture(tufts, at / tuft_tile);
	float lump = texture(tufts, at / (tuft_tile * 3.1) + 0.37).a;
	tuft.a = mix(0.70, 1.02, tuft.a) * mix(0.84, 1.08, lump);       // tufts and larger lumps of uneven height
	float gap_ = part.y > 0.5 && at.y < 0.026 ? toe_gap(at * 1000.0) : 0.0;
	tuft.a *= 1.0 - 0.55 * gap_;
	tuft.a = mix(tuft.a, tuft.a * mix(1.15, 0.30, clamp(length(tuft.xyz * 2.0 - 1.0) * 1.5, 0.0, 1.0)), wet);      // wet hair sticks together in points
	vec2 s = strand(at, h, tuft);
	if (h > s.x && STEPS > 0) {
		// Between this layer and the next one down: follow the line of sight, so a hair is a line and not a row of dots.
		vec3 n = normalize(NORMAL), px = dFdx(VERTEX), py = dFdy(VERTEX);
		float drop = length(lean.xyz) > 0.0 ? lean.w * long_ : 0.0;
		vec3 way = lean.xyz - (VIEW - n * dot(VIEW, n)) / max(dot(VIEW, n), 0.25) * drop * 0.75;
		vec3 rx = cross(py, n), ry = cross(n, px);
		float det = dot(px, rx);
		vec3 shift = abs(det) > 1e-14 ? (dFdx(root.xyz) * dot(way, rx) + dFdy(root.xyz) * dot(way, ry)) / det : vec3(0.0);
		for (int i = 1; i <= STEPS; i++) {
			float f = float(i) / float(STEPS + 1);
			s = strand(at + shift * f, root.w - lean.w * f, tuft);
			h = root.w - lean.w * f;
			if (h <= s.x) { at += shift * f; break; }
		}
	}
	if (h > s.x || long_ < 0.00025) discard;
	if (part.x > 0.5) {
		vec2 bare = bare_at(root.xyz * 1000.0 - vec3(0.0, EYE_AT.yz));
		if (max(bare.x, bare.y) > 0.5) discard;
	}
	float tip = h / s.x;
	float seam = smoothstep(0.0, 0.20, s.x - h);              // a hair is round: its sides turn away and are darker
	float calm = 0.72 * part.x;                               // on the face the single hairs do the drawing
	ALBEDO = hair_color(at * 1000.0, part, mask.g, tip, mix(s.y, 0.5, calm)) * mix(mix(0.62, 1.05, seam), 0.90, calm) * mix(1.0, 0.45, wet) * mix(0.55, 1.0, part.w) * (1.0 - 0.6 * gap_);
	// From far away single hairs melt together. Then what counts is how the coat looks on average: mostly tips.
	float melt = max(smoothstep(0.22, 0.75, length(dFdx(root.xyz)) * 1000.0), smoothstep(0.05, 0.25, bent));      // a lid pulls the hairs apart
	cover_ = mix((1.0 - h) * long_ * 1000.0, 3.2, melt * 0.85);
	AO = exp(-cover_ * 0.11) * mix(0.35, 1.0, part.w);
	AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
	LIGHT_VERTEX = VERTEX + NORMAL * (0.004 + (1.0 - h) * long_);
}
