shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"

// The stem and calyx are separate pieces. This finish is anchored to
// each fruit's centre, including when the fruit rolls out of the bowl.
uniform bool citrus = false;
varying vec3 local;

void vertex() {
	local = (VERTEX - vec3(0.0, 0.035, 0.0)) * 1000.0;
	COLOR.rgb = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
}

float random_cell(vec2 p) {
	vec3 a = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float field(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f *= f * (3.0 - 2.0 * f);
	return mix(mix(random_cell(i), random_cell(i + vec2(1.0, 0.0)), f.x),
			mix(random_cell(i + vec2(0.0, 1.0)), random_cell(i + vec2(1.0)), f.x), f.y);
}

vec3 scramble(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

void fragment() {
	vec3 flat_n = NORMAL;
	vec3 n = normalize(local);
	float px = max(length(fwidth(local)), 0.0001);
	float span = length(n.xz);
	// Broad blush, with vertical streaks converging under the stalk.
	vec2 axis = n.xz / max(span, 0.16);
	float blush = field(n.xz * 2.4 + vec2(n.y, 0.0));
	float streak = field(axis * 13.0 + 0.92 * n.y + 0.78 * blush);
	float finer = field(axis * 37.0 + 2.85 * n.y + 1.8 * streak);
	streak += 0.56 * (finer - 0.5) * (1.0 - smoothstep(0.18, 1.0, px));
	float cap = 1.0 - smoothstep(0.08, 0.49, span);
	// Jitter in a volume, avoiding seams and stretched marks at the poles.
	vec3 p = local * (citrus ? 0.96 : 0.44) + vec3(13.15, 6.6, 12.89);
	vec3 seed = scramble(floor(p));
	vec3 delta = fract(p) - (0.28 + seed * 0.44);
	float radius = length(delta);
	float aa = min(0.34, px * (citrus ? 0.43 : 0.20));
	float detail = 1.0 - smoothstep(0.21, 0.93, px);
	float spot_radius = mix(0.11, 0.215, seed.y);
	float marks = (1.0 - smoothstep(spot_radius - aa, spot_radius + aa, radius)) * detail;
	float grain = (scramble(floor(local * 3.7)).z - 0.5) * (1.0 - smoothstep(0.07, 0.36, px));
	vec3 skin = COLOR.rgb;
	if (citrus) {
		skin *= vec3(0.84 + 0.19 * blush, 0.75 + 0.48 * blush, 0.91);
		skin = mix(skin, vec3(0.63, 0.2, 0.014), cap * 0.58);
		skin *= 1.0 - marks * 0.26 + grain * 0.10;
		float relief = (1.0 - smoothstep(0.09, 0.35, radius)) * detail;
		vec3 dent = -(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * delta) * relief;
		NORMAL = normalize(flat_n + dent * 1.35 + (TANGENT + BINORMAL) * grain * 0.24);
		ROUGHNESS = 0.47 + 0.11 * marks + 0.12 * grain;
	} else {
		float blush_end = 0.72 * cap + 0.23 * (1.0 - n.y);
		float red = smoothstep(0.09, 0.84, 0.82 * blush + 0.23 * streak + 0.30 - blush_end * 0.42);
		skin = mix(vec3(0.68, 0.239, 0.027), skin * vec3(1.43, 1.1, 0.93), red);
		skin *= 0.70 + 0.23 * streak + 0.30 * blush;
		skin = mix(skin, vec3(0.59, 0.31, 0.083), marks * 0.61);
		NORMAL = normalize(flat_n + (TANGENT - BINORMAL) * grain * 0.055);
		ROUGHNESS = 0.32 + 0.12 * (1.0 - blush) + 0.07 * grain;
	}
	ALBEDO = skin * mix(0.57, 1.0, smoothstep(-1.0, -0.2, n.y));
	SPECULAR = 0.38;
	BACKLIGHT = ALBEDO * 0.063;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		vec4 irr, rad;
		gi_all(wp, wn, normalize((INV_VIEW_MATRIX * vec4(flat_n, 0.0)).xyz), wv, ROUGHNESS, irr, rad);
		IRRADIANCE = irr;
		RADIANCE = rad;
	}
}
