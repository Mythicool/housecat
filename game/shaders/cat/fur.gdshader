shader_type spatial;
render_mode cull_back;
// The coat: many thin layers in one mesh. The layer comes from VERTEX_ID, the outermost layer is drawn first.
// COLOR: r length / 30 mm, g paler, b bare, a tabby displacement.  CUSTOM0: rest place, lie.  CUSTOM1: share of head, leg, tail, w open sky.
// CUSTOM2, CUSTOM3: normal and lie of the fur in the rest pose.
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "life.gdshaderinc"
#include "marks.gdshaderinc"
#include "coat.gdshaderinc"
#include "room.gdshaderinc"
#include "fur_light.gdshaderinc"
const int STEPS = 2;                      // looks between two layers, on the head one less
uniform sampler3D strands : filter_linear_mipmap, repeat_enable;
uniform sampler3D tufts : filter_linear_mipmap, repeat_enable;
uniform int points = 1;                   // vertices of one layer
uniform float layers = 32.0;
uniform float gap = 0.00062;              // distance between two layers, metres
uniform float strand_tile = 0.0132;       // size of one tile of the volumes, metres
uniform float tuft_tile = 0.045;
uniform float clump = 0.55;
uniform float lock_round = 0.68;
varying vec4 root;                        // rest place, height 0..1
varying vec4 mask;
varying vec4 part;
varying float long_;                      // length of the hair, metres
varying float lump;                       // larger lumps of uneven height
varying float bent;                       // how far a lid is turned here
varying vec4 lie_;                        // rest direction, projected reach along the skin
varying vec4 step_;                       // xyz: way in the rest pose to where the line of sight meets the next layer down, w: height of that step

void vertex() {
	long_ = COLOR.r * 0.030 * pressed(CUSTOM0.xyz);
	mask = COLOR;
	part = CUSTOM1;
	vec3 v = VERTEX, n = NORMAL, t = TANGENT;
	bent = live(CUSTOM0.xyz, CUSTOM1.x, v, n, t);
	long_ *= flow(CUSTOM0.xyz, CUSTOM1, v, n, t);
	float k = layers - 1.0 - float(VERTEX_ID / points);       // 0 is the lowest layer
	vec2 a = rise_of(CUSTOM0.w, CUSTOM1.x);
	float many = clamp(long_ * sin(mix(a.x, a.y, 0.5)) / (gap * mix(1.0, 1.6, CUSTOM1.x)), 5.0 - CUSTOM1.x, layers);      // on the head single hairs hide the gaps
	float h = (k + 1.0) / many, low = max(h - 1.0 / many, 0.0);
	if (h > 1.0 + 1.0 / many || long_ < 0.0002) {
		VERTEX = vec3(0.0 / 0.0);
	} else {
		float bend = mix(a.x, a.y, h * 0.5), now = mix(a.x, a.y, h), bend0 = mix(a.x, a.y, low * 0.5);
		VERTEX = v + (n * (sin(bend) * h * long_ + 0.0002) + t * cos(bend) * h * long_);
		NORMAL = n;
		mat3 m = mat3(MODELVIEW_MATRIX);
		hair = normalize(m * (n * sin(now) + t * cos(now)));
		// All worked out here and not with derivatives in fragment(): those are not the same in the depth pass, so the passes would cut
		// different hairs, which leaves black dots.
		vec3 tv = m * t, nv = m * n, bv = cross(nv, tv), eye = -normalize((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
		vec2 seen = vec2(dot(eye, tv), dot(eye, bv)) / max(dot(eye, nv), 0.25) * (h - low) * long_ * 0.75;
		vec3 n0 = normalize(CUSTOM2.xyz), t0 = normalize(CUSTOM3.xyz);
		lie_ = vec4(CUSTOM3.xyz, cos(bend) * long_);
		step_ = vec4(t0 * ((cos(bend) * h - cos(bend0) * low) * long_ - seen.x) - cross(n0, t0) * seen.y, h - low);
		root = vec4(CUSTOM0.xyz, h);
		lump = mix(0.84, 1.08, textureLod(tufts, CUSTOM0.xyz / (tuft_tile * 3.1) + 0.37, 0.0).a);
		room = room_light((MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * n));
	}
}

// Looks up the hair at a root place. Returns its height (r) and number (g). The tips lean to the middle of their tuft.
// level: how far the volume is minified, worked out once for all looks.
vec2 strand(vec3 p, float h, vec4 tuft, float level) {
	vec3 way = (tuft.xyz * 2.0 - 1.0) * 1.6 * tuft_tile / 16.0;
	vec2 s = textureLod(strands, (p + way * clump * (1.0 + 1.5 * wet) * h * h) / (strand_tile * mix(1.0, 0.72, part.x)), level).rg;
	return vec2(s.r * tuft.a * 1.12, s.g);
}

// Across the snout the fur is shorter than the locks on the flanks. Lay
// the grain from the bridge out over the cheeks in rest space so that it
// follows the face through a blink or a turn. The coordinate along each
// hair changes more slowly than the one across it.
float velvet(vec3 p, float level, float bend) {
	vec3 q = p - vec3(0.0, 0.277, -0.257);
	q.y += q.x * q.x * 4.5;
	float r = sqrt(dot(q.xy, q.xy) + 0.000002);
	vec2 fan = 0.128 * q.xy / r;
	fan.y += (bend - 0.5) * 0.014;
	vec3 field = vec3(fan, 0.47 * r + 0.18 * q.z);
	float grain = textureLod(strands, field / strand_tile, level + 0.65).g;
	return (grain - 0.5) * smoothstep(0.003, 0.009, r) * smoothstep(0.034, 0.014, q.z);
}

void fragment() {
	if (lens_eats(FRAGCOORD.xy, lens_line(CAMERA_POSITION_WORLD, lens_a, lens_b), 0.46, 0.22, 0.10)) discard;
	vec3 rest_x = dFdx(root.xyz), rest_y = dFdy(root.xyz);
	float wide = max(length(rest_x), length(rest_y)), level = max(log2(wide / strand_tile * 128.0 + 1e-6), 0.0);
	float h = root.w;
	vec3 at = root.xyz;
	vec4 tuft = textureLod(tufts, at / tuft_tile, max(log2(wide / tuft_tile * 64.0 + 1e-6), 0.0));
	tuft.a = mix(0.70, 1.02, tuft.a) * lump;                  // tufts of uneven height
	float gap_ = part.y > 0.5 && at.y < 0.026 ? toe_gap(at * 1000.0) : 0.0;
	tuft.a *= 1.0 - 0.55 * gap_;
	tuft.a = mix(tuft.a, tuft.a * mix(1.15, 0.30, clamp(length(tuft.xyz * 2.0 - 1.0) * 1.5, 0.0, 1.0)), wet);      // wet hair sticks together in points
	int looks = part.x > 0.5 ? STEPS - 1 : STEPS;
	// Even a full-height strand cannot reach the deepest sample here.
	if (long_ < 0.00025 || h - step_.w * (float(looks) / float(looks + 1)) > tuft.a * 1.12) discard;
	vec2 s = strand(at, h, tuft, level);
	if (h > s.x) {
		// Between this layer and the next one down: follow the line of sight, so a hair is a line and not a row of dots.
		for (int i = 1; i <= looks; i++) {
			float f = float(i) / float(looks + 1);
			s = strand(at + step_.xyz * f, root.w - step_.w * f, tuft, level);
			h = root.w - step_.w * f;
			if (h <= s.x) { at += step_.xyz * f; break; }
		}
	}
	if (h > s.x) discard;
	if (part.x > 0.5) {
		vec2 bare = bare_at(root.xyz * 1000.0 - vec3(0.0, EYE_AT.yz));
		if (max(bare.x, bare.y) > 0.5) discard;
	}
	// Follow the visible part of a lock partway along the lie. Adjacent layers
	// now catch the same broad highlight even when their roots are far apart.
	vec3 lie = normalize(lie_.xyz);
	vec4 lock_;
	float tint = 1.0;
	if (part.x > 0.95 && at.z < -0.220) {
		// One directional sample in place of the three used for long locks.
		float grain = velvet(at + lie * lie_.w * h, level, mask.a);
		tint += 0.53 * grain;
		lock_ = vec4(0.0, 0.0, 0.0, 0.5);
	} else {
		lock_ = lock_at(tufts, at + lie * lie_.w * h * 0.62, lie, wide);
	}
	float open_ = parting(lock_, part);
	float tip = clamp(h / max(s.x, 0.02), 0.0, 1.0);
	float seam = smoothstep(0.0, 0.20, s.x - h);              // a hair is round: its sides turn away and are darker
	float calm = mix(0.23, 0.77, part.x);                     // on the face the single hairs do the drawing
	// Sample the follicle near the visible strand. Colouring only its root
	// drags the spot across the pad as successive layers lean sideways.
	vec3 surface = root.xyz + lie * lie_.w * root.w * 0.80;
	vec3 below, c = coat_color_at(at * 1000.0, surface * 1000.0, part, mask.g, mask.a, below);
	ALBEDO = hair_tone(c, below, part, mask.g, tip, mix(s.y, 0.5, calm)) * mix(mix(0.62, 1.05, seam), 0.90, calm) * mix(1.0, 0.45, wet) * mix(0.55, 1.0, part.w) * (1.0 - 0.6 * gap_);
	ALBEDO = lock_tone(ALBEDO, below, lock_, open_, part) * tint;
	if (powder > 0.01) ALBEDO = mix(ALBEDO, SNOW, snow_on(root.xyz, part.x, h, vec2(textureLod(tufts, root.xyz / (tuft_tile * 1.3) + 0.21, 0.0).a, s.y)));
	vec3 round_ = normalize(NORMAL - mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * lock_.xyz) * lock_round * (1.0 - 0.8 * part.x));      // every lock is round, so one side of it catches the light
	// From far away single hairs melt together. Then what counts is how the coat looks on average: mostly tips.
	float melt = max(smoothstep(0.22, 0.75, length(rest_x) * 1000.0), smoothstep(0.05, 0.25, bent));      // a lid pulls the hairs apart
	cover_ = mix((1.0 - h) * long_ * 1000.0, 3.2, melt * 0.85);
	AO = exp(-cover_ * 0.11) * mix(0.35, 1.0, part.w);
	AO_LIGHT_AFFECT = 0.0;
	IRRADIANCE = soft_light(room, round_, NORMAL, VIEW, mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0));
	RADIANCE = room;
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
	LIGHT_VERTEX = VERTEX + NORMAL * (0.004 + (1.0 - h) * long_);
	NORMAL = round_;
}
