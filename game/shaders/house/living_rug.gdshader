shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// The pile of the wool rug: many layers of the same flat grid (MultiMesh), the highest one first. In every layer only the wool that reaches this height is left.
// UV: place on the rug in metres from its middle. tread: where paws and feet have pressed it down (r how much, g when), written by LivingRug.stamp.
#include "res://shaders/house/gi.gdshaderinc"
global uniform float game_time;
uniform sampler2D tex_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tread : filter_linear, repeat_disable;
uniform vec2 tile = vec2(0.18);
uniform float gain = 0.5;
uniform vec2 size = vec2(2.7, 1.9);
uniform float pile = 0.032;           // length of the wool, metres
uniform float layers = 20.0;
uniform vec4 dark : source_color = vec4(0.33, 0.26, 0.21, 1.0);
varying float level;                  // height of this layer, 0..1 of the pile
varying float gap;                    // to the next layer
varying float tall;                   // length of the wool here, metres
varying vec2 way;                     // where the line of sight goes from this layer to the next one, metres on the rug
varying float pressed;
varying float lod;                    // sharpness of the wool texture. Not from derivatives: the depth pass and the colour pass would cut different hairs, which leaves black dots

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p), f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	vec2 p = UV;
	vec3 mid = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	// far away fewer layers are enough
	vec2 out_ = max(abs(eye.xz) - size * 0.5, vec2(0.0));
	float many = floor(mix(layers, layers * 0.45, smoothstep(0.6, 3.5, length(vec3(out_, max(eye.y - 0.4, 0.0))))));
	float k = float(INSTANCE_ID);
	level = 1.0 - k / many;
	gap = 1.0 / many;
	vec2 t = texture(tread, p / size + 0.5).rg;
	pressed = t.r * exp(-max(game_time - t.g, 0.0) / 45.0);
	vec2 edge = size * 0.5 - abs(p);
	float rim = min(edge.x, edge.y);
	tall = pile * mix(0.42, 1.0, smoothstep(0.0, 0.035, rim)) * (0.86 + 0.28 * soft(p * 9.0)) * (1.0 - 0.72 * pressed);
	// the wool lies a little to one side, in patches as the vacuum cleaner has left it
	vec2 lie = vec2(soft(p * 3.1 + 7.0) - 0.5, soft(p * 3.1 + 21.0) - 0.5) * 1.5 + vec2(0.25, 0.0) * sign(sin(p.y * 11.0));
	VERTEX.xz = p + lie * level * level * tall * 0.75;
	VERTEX.y += level * tall;
	vec3 to_eye = normalize(eye - VERTEX);
	way = to_eye.xz / max(to_eye.y, 0.10) * gap * tall;
	float px = length(eye - VERTEX) * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	lod = max(log2(px / sqrt(max(to_eye.y, 0.06)) / tile.x * 1024.0) - 0.4, 0.0);
	NORMAL = normalize(vec3(lie.x * 0.35, 1.0, lie.y * 0.35));
	if (k >= many - 0.5) VERTEX = vec3(0.0 / 0.0);
}

void fragment() {
	vec2 p = UV;
	float h = level;
	vec4 c = textureLod(tex_col, p / tile, lod);
	if (h > c.a) {
		// look between this layer and the next one, so the wool has no steps
		for (int i = 1; i <= 2; i++) {
			float f = float(i) / 3.0;
			c = textureLod(tex_col, (p - way * f) / tile, lod);
			h = level - gap * f;
			if (h <= c.a) { p -= way * f; break; }
		}
	}
	if (h > c.a && level > gap * 1.5) discard;
	vec2 s = (textureLod(tex_relief, p / tile, lod).xy * 2.0 - 1.0) / gain;
	vec3 n = normalize(NORMAL * 1.6 + (TANGENT * s.x + BINORMAL * s.y) * 0.22);
	// thin dark lines in uneven diamonds, tied tuft by tuft
	vec2 q = floor(p / 0.0066) * 0.0066;
	q += 0.020 * (vec2(soft(q * 6.0), soft(q * 6.0 + 9.0)) - 0.5);
	vec2 d = vec2(q.x / 0.62 + q.y / 0.50, q.x / 0.62 - q.y / 0.50);
	vec2 g = abs(fract(d + 0.5) - 0.5);
	float line = 1.0 - smoothstep(0.017, 0.024, min(g.x, g.y) + 0.010 * (hash(q) - 0.5));
	vec2 e = size * 0.5 - abs(q);
	line *= step(0.10, min(e.x, e.y));
	vec3 a = mix(c.rgb, dark.rgb * (0.7 + 0.5 * c.r), line * 0.92);
	float depth = clamp((c.a - 0.25 - h * 0.55) * 1.0 + (1.0 - level) * 0.9, 0.0, 1.0);
	float open = exp(-depth * 1.5);
	float side = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = min(a * mix(0.56, 1.22, open) * (1.0 + 0.25 * side) * mix(1.0, 0.88, pressed), vec3(0.92));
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
