shader_type spatial;
// Closed, hollow vessels. The near outside wall and the far inside wall
// each reflect once, even with the separate water surface between them.
render_mode blend_premul_alpha, cull_back, specular_schlick_ggx, shadows_disabled;
#include "res://shaders/house/gi.gdshaderinc"

uniform sampler2D tex_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 tile = vec2(0.5);
uniform int form = 0; // 0 pressed tumbler, 1 stemware, 2 clear water, 3 picture pane

varying float height_mm;
varying float outside;
varying float slope;

void vertex() {
	height_mm = VERTEX.y * 1000.0;
	outside = smoothstep(0.0, 0.012, dot(VERTEX.xz, NORMAL.xz));
	slope = NORMAL.y;
}

// Coverage of a narrow wheel cut in a pixel. Keep the finest lines soft
// as the glass recedes into the room.
float incision(float d, float half_width, float px) {
	return max(0.0, min(d + 0.5 * px, half_width) - max(d - 0.5 * px, -half_width)) / px;
}

float wheel_cut(float h, float px, float u) {
	if (form == 0) {
		return 0.75 * incision(h - 72.5, 0.23, px) + 0.55 * incision(h - 74.45, 0.11, px);
	}
	// Diamond cuts repeat sixteen times around the bowl. Work on the
	// unrolled outer surface, in mm, with a separate fine line above.
	float repeat_x = u * (16.0 / (TAU * 0.041));
	float x = (fract(repeat_x + 0.5) - 0.5) * 16.1;
	float y = h - 156.0;
	float step_x = fwidth(repeat_x) * 16.1;
	float bevel = abs(y) + abs(x) * 0.53 - 3.24;
	float diamond = incision(bevel, 0.19, px + step_x * 0.53);
	float pip = incision(length(vec2(x * 0.62, y)), 0.53, px + step_x * 0.62);
	return 0.69 * diamond + 0.51 * pip + 0.73 * incision(y - 5.1, 0.15, px);
}

// The narrow polished bevel about each thumb cut reflects light long
// before the broad, nearly straight face does.
vec2 facet_edge(float h, float u) {
	float across = u * (8.0 / (TAU * 0.036472));
	float x = (fract(across) - 0.5) * 26.4;
	float y = max(0.0, max(h - 51.0, 3.0 * (11.0 - h)));
	float d = length(vec2(x, y)) - 10.95;
	float px = max(fwidth(d), 0.075);
	// The inside edge returns a dark band next to the polished edge.
	// Both disappear into the wall at a distance.
	float light = incision(d, 0.22, px) * (0.74 + 0.22 * x / 13.2);
	float dark = incision(d + 0.51, 0.27, px) * (0.72 - 0.24 * x / 13.2);
	return vec2(light, dark);
}

// A few tiny air lenses cling to the wall below the waterline. They
// belong to the liquid surface, so the empty glass stays clean.
float air_lenses(float h, float u) {
	vec2 p = vec2(u * 1000.0, h) / 5.6;
	vec2 q = floor(p);
	vec3 seed = fract(vec3(q.xyx) * vec3(0.1031, 0.11369, 0.13787));
	seed += dot(seed, seed.yzx + 19.19);
	vec3 rnd = fract((seed.xxy + seed.yzz) * seed.zyx);
	float d = length((fract(p) - 0.22 - 0.56 * rnd.xy) * 5.6);
	float px = max(0.045, length(fwidth(p)) * 5.6);
	float rim = incision(d - (0.145 + 0.24 * rnd.x), 0.082, px);
	return outside * step(0.941, rnd.z) * rim;
}

void fragment() {
	float px = max(fwidth(height_mm), 0.09);
	float e = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	e = e * e * e;
	if (form == 3) {
		// Low-reflection picture glass. A trace of the window still
		// follows the viewer, without washing out the photograph.
		float dust = texture(tex_relief, UV / tile).z;
		ALBEDO = vec3(0.019, 0.023, 0.022) * e;
		ALPHA = mix(0.045, 0.56, e);
		ROUGHNESS = 0.059 + 0.10 * dust * dust;
		SPECULAR = 0.29;
	} else if (form == 2) {
		float air = air_lenses(height_mm, UV.x);
		float curl = smoothstep(0.03, 0.40, slope) * (1.0 - smoothstep(0.77, 0.995, slope));
		ALBEDO = vec3(0.42, 0.72, 0.79) * (0.00035 + e * 0.012 + curl * 0.031 + air * 0.12);
		ALPHA = clamp(mix(0.082, 0.52, e) + curl * 0.39 + air * 0.44, 0.0, 1.0);
		ROUGHNESS = 0.042;
		SPECULAR = 0.35;
	} else {
		vec4 smudge = texture(tex_relief, UV / tile);
		float base = 1.0 - smoothstep(form == 0 ? 7.0 : 82.0, form == 0 ? 14.0 : 99.0, height_mm);
		float lip = smoothstep(0.0, 0.8, height_mm - (form == 0 ? 117.3 : 204.04));
		float thick = max(base, lip);
		float cut = clamp(wheel_cut(height_mm, px, UV.x) * mix(0.22, 1.0, outside), 0.0, 1.0);
		vec2 facet = form == 0 ? facet_edge(height_mm, UV.x) * outside : vec2(0.0);
		vec3 tint = vec3(0.50, 0.78, 0.73);
		// Direct winter sun crosses several transparent layers. Keep the
		// plain areas clear and reserve diffuse scatter for the wheel marks.
		ALBEDO = tint * (0.00018 + 0.0022 * thick + 0.021 * e + 0.046 * facet.x) + vec3(0.22, 0.25, 0.24) * cut;
		ALPHA = clamp(mix(0.088 + 0.24 * thick, 0.81, e) + 0.43 * cut + 0.12 * facet.x + 0.44 * facet.y, 0.0, 1.0);
		ROUGHNESS = 0.044 + 0.13 * smudge.z * smudge.z + 0.29 * cut;
		SPECULAR = 0.5;
	}
	METALLIC = 0.0;
	PREMUL_ALPHA_FACTOR = 1.0;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 look = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		int rooms = gi_candidates(wp.xz);
		IRRADIANCE = vec4(gi_light_in(wp, n, rooms), 1.0);
		RADIANCE = vec4(gi_mirror_in(wp, reflect(look, n), ROUGHNESS, rooms), 1.0);
	}
}
