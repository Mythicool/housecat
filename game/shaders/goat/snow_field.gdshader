shader_type spatial;
// The deep snow of the porch. SnowField writes one height for every 2.5 cm, everything finer is made here: ripples of the wind, crumbs where somebody went, blue light in the depth, and glitter.
render_mode specular_disabled, cull_back;
global uniform vec3 sky_up;
global uniform vec3 sky_side;
global uniform vec3 sky_down;
global uniform float night;
uniform sampler2D high : filter_linear, repeat_disable;
uniform sampler2D untouched : filter_linear, repeat_disable;
uniform vec2 cells = vec2(200.0);
uniform float cell = 0.025;
uniform bool join_lawn = false;
varying vec3 wp;
varying float lawn;
varying float bank;
varying vec3 lawn_normal;

float hash(vec2 p) { uvec2 q = uvec2(ivec2(p) + 65536); uint n = q.x * 1597334677u ^ q.y * 3812015801u; n = n * 1664525u + 1013904223u; n ^= n >> 16u; n *= 1664525u; return float(n ^ (n >> 15u)) / 4294967295.0; }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }

// what the wind has drawn into it, metres
float ripple(vec2 p) { return 0.020 * (noise(p * 2.3) - 0.5) + 0.010 * (noise(p * 6.1 + 7.0) - 0.5) + 0.0035 * (noise(p * 17.0 + 3.0) - 0.5); }
float crumbs(vec2 p) { return 0.014 * (noise(p * 38.0) - 0.4) + 0.008 * (noise(p * 83.0 + 5.0) - 0.4); }

// 0 untouched .. 1 trampled
float worn(vec2 uv) { return smoothstep(0.004, 0.05, abs(textureLod(untouched, uv, 0.0).r - textureLod(high, uv, 0.0).r)); }

float whole(vec2 uv, vec2 p) {
	float w = worn(uv);
	return textureLod(high, uv, 0.0).r + mix(ripple(p), crumbs(p) * 0.6, w);
}

void vertex() {
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float top = whole(UV, p);
	lawn = 0.0;
	bank = 0.0;
	lawn_normal = NORMAL;
	if (join_lawn) {
		// The outer three sides of the field run 65 cm past the rail.
		// Ease the last few cm down into the lawn, below the walkable deck.
		vec2 edge = (min(vec2(UV.x, 1.0), 1.0 - UV) * cells - 0.5) * cell;
		float inset = min(edge.x, edge.y);
		// Wind reaches over the lip of the bank, then dies away inside the rail.
		bank = 1.0 - smoothstep(0.55, 0.78, inset);
		float apron = 1.0 - smoothstep(0.19, 0.34, inset);
		float above = top - VERTEX.y;
		lawn = apron * (1.0 - smoothstep(0.025, 0.145, above));
		top -= apron * max(above + 0.005, 0.0) * (1.0 - smoothstep(-0.012, 0.14, above));
		// Even the highest ripple or kicked-up lip must end under the crust.
		top = mix(min(top, VERTEX.y - 0.014), top, smoothstep(0.025, 0.10, inset));
	}
	VERTEX.y = top;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec2 e = 1.0 / cells;
	// a wide filter for the big shape, so that no cell can be seen
	float a = textureLod(high, UV + e * vec2(-1.0, -1.0), 0.0).r, b = textureLod(high, UV + e * vec2(0.0, -1.0), 0.0).r, c = textureLod(high, UV + e * vec2(1.0, -1.0), 0.0).r;
	float d = textureLod(high, UV + e * vec2(-1.0, 0.0), 0.0).r, f = textureLod(high, UV + e * vec2(1.0, 0.0), 0.0).r;
	float g = textureLod(high, UV + e * vec2(-1.0, 1.0), 0.0).r, h = textureLod(high, UV + e * vec2(0.0, 1.0), 0.0).r, i = textureLod(high, UV + e * vec2(1.0, 1.0), 0.0).r;
	vec2 slope = vec2((c + 2.0 * f + i) - (a + 2.0 * d + g), (g + 2.0 * h + i) - (a + 2.0 * b + c)) / (8.0 * cell);
	float w = worn(UV);
	float near = 1.0 - smoothstep(0.8, 5.0, length(VERTEX));
	vec2 p = wp.xz;
	const float s = 0.004;
	vec2 fine = vec2(ripple(p + vec2(s, 0.0)) - ripple(p - vec2(s, 0.0)), ripple(p + vec2(0.0, s)) - ripple(p - vec2(0.0, s))) * (1.0 - w);
	fine += vec2(crumbs(p + vec2(s, 0.0)) - crumbs(p - vec2(s, 0.0)), crumbs(p + vec2(0.0, s)) - crumbs(p - vec2(0.0, s))) * w * 0.55;
	vec2 grain = (vec2(noise(p * 420.0), noise(p * 420.0 + 31.0)) - 0.5) * 0.34 * near;
	slope += fine / (2.0 * s) + grain;
	vec3 n = normalize(mix(normalize(vec3(-slope.x, 1.0, -slope.y)), lawn_normal, lawn));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// how deep below its surroundings this place lies: less sky, and the light that is left has gone through snow and is blue
	float here = textureLod(high, UV, 0.0).r, round_ = 0.0;
	for (int k = 0; k < 8; k++) {
		float t = float(k) * 0.7853982;
		round_ += max(textureLod(high, UV + e * vec2(cos(t), sin(t)) * 3.2, 0.0).r - here, 0.0) + max(textureLod(high, UV + e * vec2(cos(t), sin(t)) * 7.0, 0.0).r - here, 0.0) * 0.6;
	}
	float pit = clamp(round_ / 8.0 / 0.16, 0.0, 1.0) * (1.0 - lawn);
	ALBEDO = mix(vec3(0.80, 0.84, 0.90), vec3(0.70, 0.79, 0.92), pit * 0.8);
	vec3 footprint = fwidth(wp);
	if (bank > 0.0) {
		// Continue outdoor.gdshader's wind pattern up the bank, yielding to tracks.
		float face = (bank - lawn) * (1.0 - w);
		vec2 q = wp.xz * vec2(0.72, 4.6);
		q.y += 1.8 * noise(wp.xz * 0.69);
		float flecks = noise(wp.xz * 9.0 + wp.y * 3.0) * 0.6 + noise(wp.xz * 31.0 + wp.y * 11.0) * 0.4;
		float drift = noise(q) - 0.5;
		ALBEDO *= 1.0 + (lawn + face) * (0.095 * drift + 0.025 * (flecks - 0.5));
		// Shallow scoops follow the fall of the snow. Filter out narrow
		// ridges at grazing angles before they can break into dots.
		float detail = 1.0 - smoothstep(0.35, 0.95, dot(footprint, vec3(4.0, 8.0, 14.0)));
		float ridge = noise(vec2(wp.x * 3.4, q.y * 2.7 - wp.y * 8.0)) - 0.5;
		// Cool the steeper face below the rail, keeping the crest light.
		float scoop = 0.16 + 0.12 * (1.0 - n.y) - 0.17 * drift - 0.22 * detail * ridge;
		ALBEDO *= 1.0 - vec3(1.0, 0.84, 0.63) * face * scoop;
	}
	vec3 l = mix(sky_side, n.y > 0.0 ? sky_up * 1.15 : sky_down * 0.8, abs(n.y)) * 0.75 + sky_side * 0.15;
	IRRADIANCE = vec4(l * mix(vec3(1.0), vec3(0.42, 0.52, 0.66), pit), 1.0);
	RADIANCE = vec4(0.0);
	ROUGHNESS = 0.9;
	SSS_STRENGTH = 0.0;
}

// light goes a little way into the snow, so there is no hard edge between day and shadow. Some crystals happen to face the eye.
void light() {
	float nl = dot(NORMAL, LIGHT);
	float soft = clamp((nl + 0.22) / 1.22, 0.0, 1.0);
	float wrapped = 0.90 * soft * soft * mix(1.0, 1.0 / max(soft, 0.05), 0.75);
	DIFFUSE_LIGHT += mix(wrapped, max(nl, 0.0), lawn) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 at = floor(wp * 260.0);
	float one = hash(at.xz + at.y * 17.0);
	if (one > 0.985) {
		vec3 way = normalize(vec3(hash(at.xz * 1.7 + 3.0), hash(at.xz * 2.3 + 9.0), hash(at.zx * 1.3 + 5.0)) * 2.0 - 1.0 + NORMAL * 1.2);
		float hit = max(dot(way, normalize(LIGHT + VIEW)), 0.0);
		SPECULAR_LIGHT += pow(hit, 90.0) * 3.0 * ATTENUATION * LIGHT_COLOR * max(nl, 0.0);
	}
}
