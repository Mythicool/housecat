shader_type spatial;
// The deep snow of the porch, browser version: unshaded, with the light of gi.gdshaderinc. SnowField writes one height for every 2.5 cm, everything finer is made here: ripples of the wind, crumbs where somebody went,
// blue light in the depth, and glitter. What changes slowly (the slope of the big shape, the depth of a trench, the shadow that the snow throws on itself) is worked out for the corners of the mesh, one for each height,
// so a pixel never looks at the heights.
// Never call a uniform like a local variable of gi.gdshaderinc ("high" is one): Godot mixes them up, and the game ends at the start.
render_mode unshaded, cull_back;
#include "res://shaders/house/gi.gdshaderinc"
uniform sampler2D snow_now : filter_linear, repeat_disable;
uniform sampler2D snow_full : filter_linear, repeat_disable;
uniform vec2 snow_cells = vec2(200.0);
uniform float snow_cell = 0.025;
varying vec3 wp;
varying vec2 slope_;
varying vec3 kept_;           // x: 0 untouched .. 1 trampled, y: how deep below its surroundings, z: how much of the sun the snow before it lets through

float hash(vec2 p) { uvec2 q = uvec2(ivec2(p) + 65536); uint n = q.x * 1597334677u ^ q.y * 3812015801u; n = n * 1664525u + 1013904223u; n ^= n >> 16u; n *= 1664525u; return float(n ^ (n >> 15u)) / 4294967295.0; }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
// how steep noise() is, along x and y
vec2 noise_slope(vec2 p) {
	vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	float a = hash(i), b = hash(i + vec2(1, 0)), c = hash(i + vec2(0, 1)), d = hash(i + vec2(1, 1));
	return 6.0 * f * (1.0 - f) * vec2(mix(b - a, d - c, u.y), mix(c - a, d - b, u.x));
}

// what the wind has drawn into it, metres
float ripple(vec2 p) { return 0.020 * (noise(p * 2.3) - 0.5) + 0.010 * (noise(p * 6.1 + 7.0) - 0.5) + 0.0035 * (noise(p * 17.0 + 3.0) - 0.5); }
float crumbs(vec2 p) { return 0.014 * (noise(p * 38.0) - 0.4) + 0.008 * (noise(p * 83.0 + 5.0) - 0.4); }

float lies(vec2 uv) { return textureLod(snow_now, uv, 0.0).r; }
float above(vec2 uv, float y) { return max(textureLod(snow_now, uv, 0.0).r - y, 0.0); }

void vertex() {
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz, e = 1.0 / snow_cells;
	float y = lies(UV), w = smoothstep(0.004, 0.05, abs(textureLod(snow_full, UV, 0.0).r - y));
	VERTEX.y = y + mix(ripple(p), crumbs(p) * 0.6, w);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
	// a wide filter for the big shape, so that no cell can be seen
	float a = lies(UV - e), b = lies(UV + e * vec2(0.0, -1.0)), c = lies(UV + e * vec2(1.0, -1.0)), d = lies(UV + e * vec2(-1.0, 0.0));
	float f = lies(UV + e * vec2(1.0, 0.0)), g = lies(UV + e * vec2(-1.0, 1.0)), h = lies(UV + e * vec2(0.0, 1.0)), i = lies(UV + e);
	slope_ = vec2((c + 2.0 * f + i) - (a + 2.0 * d + g), (g + 2.0 * h + i) - (a + 2.0 * b + c)) / (8.0 * snow_cell);
	// how deep below its surroundings this place lies
	vec2 q = e * 3.2, r = e * 2.26, s = e * 7.0;
	float pit = above(UV + vec2(q.x, 0.0), y) + above(UV - vec2(q.x, 0.0), y) + above(UV + vec2(0.0, q.y), y) + above(UV - vec2(0.0, q.y), y) + above(UV + r, y) + above(UV - r, y) + above(UV + vec2(r.x, -r.y), y) + above(UV + vec2(-r.x, r.y), y);
	pit += 1.2 * (above(UV + vec2(s.x, 0.0), y) + above(UV - vec2(s.x, 0.0), y) + above(UV + vec2(0.0, s.y), y) + above(UV - vec2(0.0, s.y), y));
	// the sun stands low: heap and trench throw long shadows. Sixteen looks along the light, from 4 cm to 3.6 m
	float flat_ = max(length(sun_dir.xz), 1e-3), sun_ = 1.0;
	vec2 way = sun_dir.xz / flat_ / snow_cell * e;
	for (int k = 1; k <= 16; k++) {
		float far = 0.03 * pow(1.35, float(k));
		sun_ = min(sun_, 1.0 - smoothstep(-0.004 - 0.012 * far, 0.010 + 0.030 * far, lies(UV + way * far) - y - 0.006 - far * sun_dir.y / flat_));
	}
	kept_ = vec3(w, clamp(pit / 8.0 / 0.16, 0.0, 1.0), sun_);
}

void fragment() {
	float w = kept_.x, pit = kept_.y, near = 1.0 - smoothstep(0.8, 5.0, length(VERTEX));
	vec2 p = wp.xz;
	vec2 fine = (0.046 * noise_slope(p * 2.3) + 0.061 * noise_slope(p * 6.1 + 7.0) + 0.0595 * noise_slope(p * 17.0 + 3.0)) * (1.0 - w);
	fine += (0.45 * noise_slope(p * 38.0) + 0.45 * noise_slope(p * 83.0 + 5.0)) * w * 0.55;
	vec2 slope = slope_ + fine + (vec2(noise(p * 420.0), noise(p * 420.0 + 31.0)) - 0.5) * 0.34 * near;
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 white = mix(vec3(0.80, 0.84, 0.90), vec3(0.70, 0.79, 0.92), pit * 0.8);      // the first one is the snow of outdoor.gdshader: no seam where the garden begins
	// in the depth there is less sky, and the light that is left has gone through snow and is blue
	vec3 soft_ = (mix(sky_side, n.y > 0.0 ? sky_up * 1.15 : sky_down * 0.8, abs(n.y)) * 0.75 + sky_side * 0.15) * mix(vec3(1.0), vec3(0.42, 0.52, 0.66), pit);
	soft_ = soft_ * gi_near(wp, n) + gi_lamp_out(wp, n) * mix(1.0, 0.6, pit);
	// light goes a little way into the snow, so there is no hard edge between day and shadow. Some crystals happen to face the eye
	vec3 sun_ = sun_color * sun_seen(wp, vec3(0.0, 1.0, 0.0)) * kept_.z;
	float nl = dot(n, sun_dir), turn = clamp((nl + 0.22) / 1.22, 0.0, 1.0);
	vec3 all_ = white * (soft_ + 0.90 * turn * turn * mix(1.0, 1.0 / max(turn, 0.05), 0.75) * sun_);
	vec3 at = floor(wp * 260.0);
	float one_ = hash(at.xz + at.y * 17.0);
	if (one_ > 0.985) {
		vec3 face = normalize(vec3(hash(at.xz * 1.7 + 3.0), hash(at.xz * 2.3 + 9.0), hash(at.zx * 1.3 + 5.0)) * 2.0 - 1.0 + n * 1.2);
		all_ += pow(max(dot(face, normalize(sun_dir + normalize(CAMERA_POSITION_WORLD - wp))), 0.0), 90.0) * 9.0 * sun_ * max(nl, 0.0);
	}
	ALBEDO = web_srgb(all_);
}
