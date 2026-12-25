shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_back;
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

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p), f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	vec2 p = UV;
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec2 t = texture(tread, p / size + 0.5).rg;
	pressed = t.r * exp(-max(game_time - t.g, 0.0) / 45.0);
	vec2 edge = size * 0.5 - abs(p);
	tall = pile * mix(0.50, 1.0, smoothstep(0.0, 0.035, min(edge.x, edge.y))) * (0.86 + 0.28 * soft(p * 9.0)) * (1.0 - 0.70 * pressed);
	// the wool lies a little to one side, in patches as the vacuum cleaner has left it
	lie = vec2(soft(p * 3.1 + 7.0) - 0.5, soft(p * 3.1 + 21.0) - 0.5) * 1.5 + vec2(0.25, 0.0) * sign(sin(p.y * 11.0));
	VERTEX = vec3(p.x, ground + tall * UV2.x, p.y);
	look = VERTEX - eye;
	NORMAL = normalize(vec3(lie.x * 0.30, 1.0, lie.y * 0.30));
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
	float px = length(look) * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	lod = max(log2(px / sqrt(max(-look.y / length(look), 0.08)) / tile.x * 1024.0) - 0.4, 0.0);
}

void fragment() {
	vec3 d = normalize(look);
	float down = max(-d.y, 0.10);
	vec2 slide = d.xz / down * tall;                       // way over the rug while the line of sight goes through the whole pile
	int steps = int(mix(16.0, 7.0, clamp(down * 1.6 + lod * 0.12, 0.0, 1.0)));
	float each = 1.0 / float(steps);
	float h = 1.0, was_h = 1.0, was_a = 0.0;
	vec2 q = UV;
	vec4 c = vec4(0.0);
	for (int i = 0; i < steps; i++) {
		h = 1.0 - (float(i) + 0.35) * each;
		q = UV + slide * (1.0 - h) - lie * h * h * tall * 0.75;
		c = web_lin4(textureLod(tex_col, q / tile, lod));
		if (c.a >= h) break;
		was_h = h;
		was_a = c.a;
	}
	if (c.a >= h && was_h > h) {                           // between the last two looks: where the line crosses the slope of the wool
		float f = clamp((was_h - was_a) / max((was_h - was_a) + (c.a - h), 1e-4), 0.0, 1.0);
		h = mix(was_h, h, f);
		q = UV + slide * (1.0 - h) - lie * h * h * tall * 0.75;
		c = web_lin4(textureLod(tex_col, q / tile, lod));
	}
	if (max(abs(q.x) - size.x * 0.5, abs(q.y) - size.y * 0.5) > 0.004) discard;
	vec3 hit = VERTEX - VIEW * (1.0 - h) * tall / down;
	vec4 clip = PROJECTION_MATRIX * vec4(hit, 1.0);
	DEPTH = clip.z / clip.w;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	DEPTH = DEPTH * 0.5 + 0.5;
#endif
	vec2 s = (textureLod(tex_relief, q / tile, lod).xy * 2.0 - 1.0) / gain;
	vec3 n = normalize(NORMAL * 1.6 + (TANGENT * s.x + BINORMAL * s.y) * 0.22);
	// thin dark lines in uneven diamonds, tied tuft by tuft
	vec2 k = floor(q / 0.0066) * 0.0066;
	k += 0.020 * (vec2(soft(k * 6.0), soft(k * 6.0 + 9.0)) - 0.5);
	vec2 g = vec2(k.x / 0.62 + k.y / 0.50, k.x / 0.62 - k.y / 0.50);
	g = abs(fract(g + 0.5) - 0.5);
	float line = 1.0 - smoothstep(0.017, 0.024, min(g.x, g.y) + 0.010 * (hash(k) - 0.5));
	vec2 e = size * 0.5 - abs(k);
	line *= step(0.10, min(e.x, e.y));
	vec3 a = mix(c.rgb, web_lin4(dark).rgb * (0.7 + 0.5 * c.r), line * 0.92);
	float open = exp(-clamp((0.86 - h) * 2.1, 0.0, 2.0));
	float side = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = min(a * mix(0.50, 1.24, open) * (1.0 + 0.25 * side) * mix(1.0, 0.88, pressed), vec3(0.92));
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
	WEB_LIGHT
}
