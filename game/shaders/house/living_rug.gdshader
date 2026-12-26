shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_lambert_wrap, specular_disabled;
// The pile of the wool rug. The mesh is only the upper side of the pile. From there every pixel follows its line of sight down between the hairs until it meets wool,
// and writes the depth of that place, so paws and table legs really stand in it. 20 drawn layers looked the same and cost four times as much (3.7 ms against 0.8 ms, whole screen).
// It is drawn with the transparent things, as the first of them (render_priority), because there is no early depth pass there: two passes would never agree exactly on the depth.
// UV: place on the rug in metres from its middle. UV2.x: 1 on the upper side, 0 at the lower rim. tread: where paws and feet have pressed (r how much, g when), written by LivingRug.stamp.
#include "res://shaders/house/gi.gdshaderinc"
global uniform float game_time;
uniform sampler2D tex_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tread : filter_linear, repeat_disable;
uniform vec2 tile = vec2(0.18);
uniform float gain = 0.5;
uniform vec2 size = vec2(2.7, 1.9);
uniform float pile = 0.032;           // length of the wool, metres
uniform float ground = 0.008;
uniform vec4 dark : source_color = vec4(0.33, 0.26, 0.21, 1.0);
varying float tall;                   // length of the wool here, metres
varying vec2 lie;                     // where it leans to
varying float pressed;
varying vec3 look;                    // line of sight in the space of the rug, not normalized
varying float lod;
varying vec2 warp;                    // wander of the hand-tied rows, in metres

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p), f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float impression(vec2 p) {
	vec2 t = textureLod(tread, p / size + 0.5, 0.0).rg;
	return t.r * exp(-max(game_time - t.g, 0.0) / 45.0);
}

void vertex() {
	vec2 p = UV;
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	pressed = impression(p);
	vec2 edge = size * 0.5 - abs(p);
	float rim = smoothstep(0.0, 0.035, min(edge.x, edge.y));
	tall = pile * mix(0.50, 1.0, rim) * (0.86 + 0.28 * soft(p * 9.0)) * (1.0 - 0.70 * pressed);
	// The wool lies to one side in soft patches. At the hem it is caught by the binding.
	lie = vec2(soft(p * 3.1 + 7.0) - 0.5, soft(p * 3.1 + 21.0) - 0.5) * 1.35 + vec2(0.22, 0.0) * clamp(3.0 * sin(p.y * 11.0), -1.0, 1.0);
	lie *= rim * (1.0 - 0.65 * pressed);
	warp = 0.020 * (vec2(soft(p * 6.0), soft(p * 6.0 + 9.0)) - 0.5);
	VERTEX = vec3(p.x, ground + tall * UV2.x, p.y);
	look = VERTEX - eye;
	vec2 dx = vec2(0.018, 0.0);
	vec2 slope = vec2(impression(p + dx) - impression(p - dx), impression(p + dx.yx) - impression(p - dx.yx));
	vec2 tilt = lie * 0.30 + slope * 0.55;
	NORMAL = normalize(vec3(tilt.x, 1.0, tilt.y));
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
	float px = length(look) * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	lod = max(log2(px / sqrt(max(-look.y / length(look), 0.08)) / tile.x * 1024.0) - 0.4, 0.0);
}

void fragment() {
	vec3 d = normalize(look);
	float down = max(-d.y, 0.10);
	vec2 slide = d.xz / down * tall;
	// The view enters part-way down the pile on the selvedge. March only the
	// remaining distance here, so the roots sit directly on the woven ground.
	float entry = UV2.x;
	// The mesh is coarser than a paw. Resolve the rest of its impression at
	// yarn scale, preserving the compression already applied at the vertices.
	float paw = impression(UV + slide * (0.33 * entry));
	float weight = mix(pressed, paw, smoothstep(0.10, 0.34, down));
	float height = min((1.0 - 0.70 * weight) / (1.0 - 0.70 * pressed), 1.0);
	float start = min(entry, height);
	int steps = int(mix(16.0, 7.0, clamp(down * 1.6 + lod * 0.12, 0.0, 1.0)));
	float each = start / float(steps);
	float h = start, was_h = start, was_a = 0.0;
	vec2 q = UV;
	// Find the body of a tuft using filtered heights, then resolve individual
	// fibres at the actual pixel footprint. Avoid skipping between stray hairs.
	float level = max(lod, 2.8 - 1.65 * down);
	for (int i = 0; i < steps; i++) {
		h = start - (float(i) + 0.35) * each;
		q = UV + slide * (entry - h) - lie * h * h * tall * 0.75;
		float yarn = textureLod(tex_col, q / tile, level).a * height;
		if (yarn >= h) {
			float f = clamp((was_h - was_a) / max((was_h - was_a) + (yarn - h), 1e-4), 0.0, 1.0);
			h = mix(was_h, h, f);
			break;
		}
		was_h = h;
		was_a = yarn;
	}
	q = UV + slide * (entry - h) - lie * h * h * tall * 0.75;
	if (max(abs(q.x) - size.x * 0.5, abs(q.y) - size.y * 0.5) > 0.004) discard;
	vec3 hit = VERTEX - VIEW * (entry - h) * tall / down;
	vec4 clip = PROJECTION_MATRIX * vec4(hit, 1.0);
	DEPTH = clip.z / clip.w;
	// A fibre follows its row even at the steep side of a paw print. At
	// close range full parallax would stretch its fine grain across the dip.
	float strand = min(entry, 0.67);
	vec2 row = UV + slide * (entry - strand) - lie * strand * strand * tall * 0.75;
	vec2 grain = mix(row, q, mix(0.12, 1.0, smoothstep(0.0, 2.7, lod)));
	vec4 c = textureLod(tex_col, grain / tile, lod);
	vec4 relief = textureLod(tex_relief, grain / tile, lod);
	vec2 s = (relief.xy * 2.0 - 1.0) / gain;
	vec3 n = normalize(NORMAL + (TANGENT * s.x + BINORMAL * s.y) * mix(0.19, 0.07, weight));

	// The dark wool forms broad diamonds and a row of little lozenges between
	// two narrow guard stripes. Keep their edges tied to knots at grazing angles.
	float bend = mix(0.18, 0.92, smoothstep(0.10, 0.78, down));
	vec2 base = mix(row, q, bend * (1.0 - 0.65 * weight));
	vec2 knot = floor(base / 0.0066 + 0.5);
	float dye = hash(knot) - 0.5;
	vec2 k = mix(base, knot * 0.0066, 0.52) + warp;
	vec2 g = vec2(k.x / 0.62 + k.y / 0.50, k.x / 0.62 - k.y / 0.50);
	g = abs(fract(g + 0.5) - 0.5);
	float aa = min(0.0011 + 0.00016 * exp2(lod), 0.0065);
	float dist = min(g.x, g.y) * 0.389 + 0.0028 * dye;
	vec2 e = size * 0.5 - abs(k - warp * 0.75);
	float edge = min(e.x, e.y);
	float line = (1.0 - smoothstep(0.008 - aa, 0.008 + aa, dist)) * smoothstep(0.091, 0.098, edge);
	if (edge < 0.110) {
		float bead = abs(fract(max(e.x, e.y) * 10.0) - 0.5) * 0.076 + abs(edge - 0.050);
		float motif = 1.0 - smoothstep(0.0035 - aa, 0.0035 + aa, abs(bead - 0.013));
		float rail = 1.0 - smoothstep(0.005 - aa, 0.005 + aa, abs(edge - 0.095));
		float pick = 1.0 - smoothstep(0.003 - aa, 0.003 + aa, abs(edge - 0.024));
		line = max(line, max(rail * 0.84, max(pick * 0.45, motif * 0.61)));
	}
	vec3 a = mix(c.rgb, dark.rgb * (0.7 + 0.5 * c.r), line * (0.90 + 0.06 * dye));
	float open = exp(-clamp((0.86 - h / height) * 2.1, 0.0, 2.0));
	float side = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float nap = mix(0.85, 1.06, relief.w) * (1.0 + 0.085 * dye);
	ALBEDO = min(a * mix(0.50, 1.24, open) * (1.0 + 0.25 * side) * nap * mix(1.0, 0.68, weight), vec3(0.92));
	ALPHA = 1.0;
	NORMAL = n;
	ROUGHNESS = 1.0;
	AO = mix(0.42, 1.0, open);
	AO_LIGHT_AFFECT = 0.55;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, wn) * gi_shade(wp + vec3(0.0, 0.01, 0.0), vec3(0.0, 1.0, 0.0)), 1.0);
		RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	}
}
