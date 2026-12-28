shader_type spatial;
render_mode diffuse_burley, specular_disabled, cull_disabled;
// A dust bunny: a loose ball of lost hair with two tufts, drawn in shells, and round it single hairs that stand off. One mesh for the whole herd.
// VERTEX: on the ball in the rest pose, radius 1, nose to -Z. UV: how high in the fur (shell) or along the hair, and the side of the hair. UV2: which part (0 ball, 1 tail, 2 and 3 tufts), what it is (0 shell, 1 hair, 2 thing that got caught).
// CUSTOM0: four random numbers of the hair or the thing. INSTANCE_CUSTOM: its number 0..1, turn of the tufts, tufts laid back 0..1, whole 0..1 (0 = only dust). COLOR: trembling, proud, eyes shut, one tuft alone.
#include "res://shaders/under/cave.gdshaderinc"
global uniform float game_time;
uniform sampler3D fluff : filter_linear_mipmap, repeat_enable;          // one tile of tangled hair, bunnies/looks.gd
uniform vec3 pale : source_color = vec3(0.60, 0.61, 0.63);
uniform vec3 gloom : source_color = vec3(0.17, 0.165, 0.17);
uniform vec3 lint : source_color = vec3(0.56, 0.51, 0.45);
uniform float dense = 1.0;                  // 1 = as much fluff as there is
uniform float core = 0.62;                  // how bright it is deep inside
const float TILE = 2.1;                     // tiles of hair in one radius
const float LONG[4] = { 0.40, 0.30, 0.20, 0.20 };
const vec3 TUFT = vec3(0.34, 0.74, 0.02);
const vec2 GAP = vec2(0.33, 0.13);          // where two gaps in the fluff could be eyes
varying vec3 rest;
varying vec3 way;
varying vec4 some;
varying vec3 lit;
varying vec3 out_;
varying float whole;
varying float number;
varying float level;
varying flat vec2 what;
varying flat float shut;

mat3 about_x(float a) { float c = cos(a), s = sin(a); return mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c)); }
mat3 about_y(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c)); }
mat3 about_z(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, s, 0), vec3(-s, c, 0), vec3(0, 0, 1)); }

void vertex() {
	number = INSTANCE_CUSTOM.x;
	whole = INSTANCE_CUSTOM.w;
	what = UV2;
	some = CUSTOM0;
	shut = COLOR.b;
	int part = int(UV2.x + 0.5);
	vec3 p = VERTEX, n = NORMAL, t = TANGENT.xyz;
	rest = p;
	way = normalize(p + vec3(0.0, 0.0001, 0.0));
	float proud = COLOR.g;
	// every one has its own lumps
	vec3 bump = part < 2 ? way : p * 0.6;
	float lump = textureLod(fluff, bump * 0.21 + number * vec3(3.1, 5.7, 1.3), 3.0).r;
	float grown = 0.82 + 0.85 * lump + 0.06 * proud;
	if (UV2.y < 0.5) p += n * UV.x * LONG[part] * mix(0.8, 1.25, proud);
	if (part < 2) p *= mix(grown, 1.04, 0.45 * proud);
	// With Herd's fourteen stable seeds this gives each trinket and
	// each of the two empty choices exactly twice.
	if (UV2.y > 1.5 && int(some.x * 7.9) != int(fract(number * 6.0) * 7.0)) p = vec3(0.0 / 0.0);
	if (part >= 2) {
		float side = part == 2 ? -1.0 : 1.0;
		float alone = part == 2 ? COLOR.a : 0.0;
		float tall = mix(0.86, 1.22, fract(number * (part == 2 ? 13.7 : 29.3)));
		float back = -0.16 + 1.25 * INSTANCE_CUSTOM.z + 0.75 * alone - 0.10 * sin(game_time * 1.3 + number * 40.0 + side);
		float bend = max(p.y, 0.0);
		vec3 q = p;
		q.y *= tall;
		mat3 m = about_y(INSTANCE_CUSTOM.y * 0.9) * about_z(-side * (0.20 + 0.25 * INSTANCE_CUSTOM.z + 0.30 * (fract(number * 5.3) - 0.5))) * about_x(back + bend * bend * (0.10 + 0.30 * back));
		p = vec3(side, 1.0, 1.0) * TUFT * mix(1.0, grown, 0.7) + m * q;
		n = m * n;
		t = m * t;
	}
	p *= 1.0 + 0.022 * sin(game_time * 2.6 + number * 50.0);          // it breathes, or the air moves it
	p.x += 0.020 * COLOR.r * sin(game_time * 67.0 + number * 9.0);
	float low = -0.74;
	if (p.y < low) p.y = low + (p.y - low) * 0.18;                      // it sits, so it is flat below
	float apart = 1.0 - whole;
	p += way * apart * (0.5 + 1.6 * some.y) + vec3(0.0, -0.5, 0.0) * apart * apart;
	p.y += 0.78;
	level = 0.0;
	vec3 at = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	vec3 wn = normalize(mat3(MODEL_MATRIX) * n);
	vec3 eye = CAMERA_POSITION_WORLD - at;
	float far = length(eye);
	float size = length(MODEL_MATRIX[0].xyz);
	float pixel = far * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	level = max(log2(pixel * TILE * 64.0 / size), 0.0);
	if (UV2.y > 0.5 && UV2.y < 1.5) {
		// a hair turns its flat side to whoever looks, and never gets thinner than a pixel
		vec3 wt = normalize(mat3(MODEL_MATRIX) * t);
		vec3 across = normalize(cross(wt, eye));
		float thick = max(size * 0.0034 * mix(1.0, 0.4, UV.x), pixel * 0.42);
		if (some.z > mix(1.0, 0.35, smoothstep(0.0004, 0.0016, pixel)) || whole < some.w * 0.8) thick = 0.0;
		at += across * UV.y * thick;
		wn = normalize(mix(wn, normalize(eye), 0.3));
	}
	out_ = wn;
	lit = cave_light(at, wn);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * wn);
}

void fragment() {
	vec3 mine = mix(pale, lint, 0.25 + 0.5 * fract(number * 17.0));
	mine *= mix(1.05, 1.42, fract(number * 11.0));
	float dark = 1.0;
	float h = 1.0;
	vec3 n = out_;
	if (what.y < 0.5) {
		h = UV.x;
		vec3 q = rest * TILE + number * vec3(7.0, 3.0, 5.0);
		vec3 lean = way * h * 0.30;                                         // a hair that goes up is a short streak and not a dot
		vec4 hair = textureLod(fluff, q + lean, level);
		float curl = textureLod(fluff, q * 0.31 + 0.4, max(level - 1.5, 1.0)).r;
		float reach = clamp(0.30 + 1.9 * curl, 0.35, 1.0);
		if (what.x < 0.5) {
			vec2 d = (vec2(abs(way.x), way.y) - GAP) * vec2(1.0, 0.85 + 2.2 * shut);
			float gap = way.z < 0.0 ? smoothstep(0.055, 0.155, length(d)) : 1.0;
			reach *= mix(0.12, 1.0, gap);
			dark = mix(0.07, 1.0, smoothstep(0.03, 0.17, length(d)));
			if (way.z > 0.0) dark = 1.0;
		} else if (what.x > 1.5) {
			reach *= mix(0.95, 0.14, smoothstep(0.22, 0.86, rest.y));
			// Pale fibres catch on the folded edges of the tufts.
			float edge = smoothstep(0.035, 0.12, abs(rest.x));
			mine = mix(mine, pale * 1.55, 0.36 * edge);
		}
		float u = h / reach;
		if (u > 1.0) discard;
		float stands = hair.r + 0.10 * hair.g;
		float need = mix(0.05, 0.46, u * u) / dense * mix(1.0, 0.45, clamp(level * 0.33, 0.0, 1.0));
		if (h > 0.001 && stands < need) discard;
		if (whole < 0.98 && hair.g * 0.8 + 0.2 * h > whole * 1.1) discard;
		if (h <= 0.001 && whole < 0.7) discard;
		dark *= mix(0.84, 1.0, smoothstep(0.0, 0.6, h)) * mix(0.80, 1.12, smoothstep(need, need + 0.45, stands));
		float tone = hair.g;                                                // every hair has its own gray
		ALBEDO = mix(gloom, mine, mix(core, 1.0, h)) * mix(0.75, 1.25, tone);
		n = normalize(n + (vec3(hair.g, curl * 1.6, hair.r) - 0.5) * 0.55);
	} else if (what.y < 1.5) {
		ALBEDO = mix(mine * mix(0.55, 1.45, some.x), vec3(0.34, 0.12, 0.10), step(0.985, some.x));
		if (some.y > 0.99) ALBEDO = vec3(0.14, 0.22, 0.27);
		dark = mix(0.55, 1.0, UV.x);
	} else {
		int kind = int(some.x * 7.9);
		ALBEDO = kind == 0 ? vec3(0.50, 0.05, 0.05) : kind == 1 ? vec3(0.52, 0.32, 0.14) : kind == 2 ? vec3(0.76, 0.74, 0.68) : kind == 3 ? vec3(0.62, 0.44, 0.08) : vec3(0.12, 0.21, 0.27);
		if (kind == 3) {
			// A crease through a scrap of gold foil catches the light.
			float ridge = smoothstep(0.62, 0.98, UV.x);
			ALBEDO = mix(vec3(0.89, 0.40, 0.044), vec3(1.0, 0.86, 0.42), ridge);
		}
		if (whole < 0.5) discard;
	}
	NORMAL = normalize(mat3(VIEW_MATRIX) * n) * (what.y < 0.5 || FRONT_FACING ? 1.0 : 1.0);
	float rim = pow(1.0 - clamp(abs(dot(normalize(mat3(VIEW_MATRIX) * out_), VIEW)), 0.0, 1.0), 2.5);
	ALBEDO *= dark * (1.0 + 0.55 * rim);
	ROUGHNESS = 1.0;
	BACKLIGHT = ALBEDO * (what.x > 1.5 ? 0.9 : 0.45) * h;
	IRRADIANCE = vec4(lit * mix(core, 1.0, h), 1.0);
}
