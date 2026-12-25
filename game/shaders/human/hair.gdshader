shader_type spatial;
render_mode unshaded, cull_disabled, alpha_to_coverage;
// Robin's hair, brows and lashes (see human_hair.gd). A lock is a bent strip, the strands on it are worked out here: each one has its own shade, its own end and
// its own gaps. Loose hairs, brows and lashes are ribbons that turn to the camera and never get thinner than a third of a pixel.
#include "res://shaders/web_bones.gdshaderinc"
#include "res://shaders/house/near_lens.gdshaderinc"
#include "res://shaders/house/gi.gdshaderinc"
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "moves.gdshaderinc"
uniform vec3 dark : source_color = vec3(0.128, 0.083, 0.056);
uniform vec3 tips : source_color = vec3(0.285, 0.185, 0.120);
uniform vec3 brow_tone : source_color = vec3(0.165, 0.108, 0.075);
uniform vec3 sway = vec3(0.0);           // how far the ends of the hair lag behind, metres, in the space of the skeleton
uniform float soft_gain = 1.2;
const float THIN = 0.34;
varying flat float kind;
varying flat float id;
varying vec3 strand;                     // the way of the hair, in the space of the camera
varying vec4 room;
varying float wide;

// Turns v the way that turns a into b (unit vectors).
vec3 turn_with(vec3 v, vec3 a, vec3 b) { vec3 x = cross(a, b); float c = dot(a, b); return v * c + cross(x, v) + x * dot(x, v) / max(1.0 + c, 0.1); }

void vertex() {
	WEB_BONES
	kind = CUSTOM0.w;
	id = UV2.x;
	wide = UV2.y;
	vec3 t = TANGENT, n = NORMAL, foot = VERTEX;
	if (kind > 1.5) {                    // brows and lashes stand on skin that moves
		vec3 root = (head_now * vec4(CUSTOM0.xyz, 1.0)).xyz, was = n, now = n, at = root, hair = VERTEX - root;
		vec3 h = CUSTOM0.xyz * 1000.0 - vec3(0.0, 1606.0, -78.0);
		if (kind > 2.5) {                // a lash goes with its lid around the eyeball
			vec3 to = move_face(move_lids(h));
			float s = sign(h.x);
			vec3 a = normalize(h - vec3(EYE_X * s, 0.0, 0.0)), b = normalize(to - vec3(EYE_X * s, 0.0, 0.0));
			at = (head_now * vec4((to + vec3(0.0, 1606.0, -78.0)) * 0.001, 1.0)).xyz;
			was = mat3(head_now) * a;
			now = mat3(head_now) * b;
		} else {
			live_face(CUSTOM0.xyz, transpose(mat3(head_now)) * n, at, now);
			now = normalize(now);
		}
		VERTEX = at + turn_with(hair, was, now);
		foot = at;
		n = turn_with(n, was, now);
		t = turn_with(t, was, now);
	} else {
		VERTEX += sway * COLOR.b;
	}
	if (kind > 0.5) {
		vec4 at = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
		vec3 way = normalize(mat3(MODELVIEW_MATRIX) * t);
		float pixel = 2.0 * -at.z / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y), want = wide * (1.0 - 0.8 * UV.y * UV.y);
		float fine = wide * 2.0 / (pixel * THIN);
		if (kind > 2.5) at = mix(MODELVIEW_MATRIX * vec4(foot, 1.0), at, mix(0.30, 1.0, smoothstep(0.35, 1.5, fine)));      // from far away lashes are a dark line on the lid
		// From far away fewer hairs, not dimmer ones. Such a hair has no width, and it stays where it is: each point decides for itself, and a hair with one end at the origin was a line down over the face.
		if (kind > 1.5 || fract(id * 7.31) <= fine * 1.3) at.xyz += normalize(cross(way, normalize(-at.xyz))) * UV.x * max(want, pixel * THIN * 0.5);
		VERTEX = (inverse(MODELVIEW_MATRIX) * at).xyz;
	}
	NORMAL = n;
	strand = mat3(MODELVIEW_MATRIX) * t;
	room = vec4(0.0);
	if (gi_on > 0.5) {
		vec3 wp = (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz, wn = normalize(mat3(MODEL_MATRIX) * n);
		room = vec4(gi_light(wp, wn) * gi_shade(wp, wn) * soft_gain, 1.0);
	}
}

void sun_on(vec3 L_, vec3 C_, vec3 N_, vec3 V_, vec3 A_, float R_, inout vec3 D_, inout vec3 S_) {
	vec3 t = normalize(strand), n = N_;
	float tl = dot(t, L_), tv = dot(t, V_), nl = dot(n, L_);
	float sin_l = sqrt(max(1.0 - tl * tl, 0.0)), sin_v = sqrt(max(1.0 - tv * tv, 0.0));
	float front = clamp((nl + 0.35) / 1.35, 0.0, 1.0);
	D_ += C_ * 1.0 * mix(sin_l, 1.0, 0.25) * front * 0.95 / PI;
	float th = tl + tv, a = 0.13 + 0.10 * R_, b = a * 1.9;
	float one = exp(-pow((th - 0.10) / a, 2.0)) / a, two = exp(-pow((th + 0.16) / b, 2.0)) / b;
	float rim = 0.045 + 0.5 * pow(1.0 - clamp(dot(normalize(L_ + V_), V_), 0.0, 1.0), 5.0);
	S_ += C_ * 1.0 * 0.5 * front * front * (vec3(one * rim) * 0.065 + A_ * two * 0.30);
}

void fragment() {
	if (lens_eats(FRAGCOORD.xy, length(VERTEX), 0.62, 0.30, 0.0)) discard;
	float across = UV.x, s = UV.y, shade = COLOR.r, tone = id, cover = 1.0;
	vec3 n = normalize(NORMAL), t = normalize(strand);
	if (!FRONT_FACING) n = -n;
	if (kind < 0.5) {
		// strands: they stand closer at the root and part towards the ends
		float many = 15.0, u = across + 0.17 * sin(across * 4.0 + id * 63.0) + 0.09 * sin(across * 9.0 + id * 131.0 + s * 3.0);      // no two strands are equally wide
		float x = (u * 0.5 + 0.5) * many + 0.8 * sin(s * 5.0 + id * 40.0) * s, px = max(fwidth(x), 0.001);
		float cell = floor(x), f = fract(x) - 0.5, r = hash1(vec3(cell, id * 91.0, 3.0)), r2 = hash1(vec3(cell, id * 57.0, 11.0));
		float fine = hash1(vec3(floor(x * 3.0), id * 23.0, 5.0));
		float edge = abs(across), end_ = mix(0.72, 1.0, r) - 0.42 * edge * edge;
		float gap = mix(0.02, 0.75 * r2 * r2 + 0.12, smoothstep(0.30, 1.0, s)) + 0.30 * smoothstep(0.55, 1.0, edge) * smoothstep(0.05, 0.4, s) + 0.10 * r2;
		float body = smoothstep(gap * 0.5 - 0.02, gap * 0.5 + 0.02 + px, 0.5 - abs(f - (r2 - 0.5) * 0.2));
		float melt = smoothstep(0.55, 1.1, px);                         // from far the strands are one tone
		cover = mix(body, 1.0 - gap * 0.8, melt) * smoothstep(end_ + 0.02, end_ - 0.05, s);
		cover *= smoothstep(1.02, 0.90, edge + 0.16 * r);
		cover = clamp((cover - 0.5) / max(fwidth(cover), 0.02) + 0.5, 0.0, 1.0);
		tone = mix(0.55 * r + 0.45 * fine, 0.5, melt) * 0.75 + 0.25 * id;
		shade *= mix(mix(0.55, 1.0, smoothstep(0.5, 0.15, abs(f))), 0.85, melt);
		n = normalize(n + normalize(cross(t, n)) * (f * 1.3 + (r - 0.5) * 0.7) * (1.0 - melt) * (FRONT_FACING ? 1.0 : -1.0));
	}
	vec3 c = mix(web_lin3(dark), web_lin3(tips), clamp(0.12 + 0.55 * s * s + 0.60 * (tone - 0.4), 0.0, 1.0));
	if (kind > 1.5) c = kind > 2.5 ? web_lin3(dark) * 0.55 : mix(web_lin3(brow_tone), web_lin3(tips), 0.35 * tone);
	ALBEDO = c * mix(0.45, 1.0, shade);
	ALPHA = clamp(cover, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.18;
	ALPHA_ANTIALIASING_EDGE = 0.0;
	NORMAL = n;
	AO = mix(0.25, 1.0, shade);
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = 0.42 + 0.16 * tone;
	SPECULAR = shade * 0.35;
	LIGHT_VERTEX = VERTEX + normalize(NORMAL) * 0.006;
	IRRADIANCE = room;
	RADIANCE = room * 0.6;
	WEB_LIGHT_OWN
}

// Light on hair: two highlights along a cone around the strand. The first has the colour of the light, the second went through the hair and is warm and wider.

