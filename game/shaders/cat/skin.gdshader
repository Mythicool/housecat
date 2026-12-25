shader_type spatial;
render_mode unshaded, cull_back;
// The skin: hidden under the coat nearly everywhere, bare at lids, lips, pads and inside the ears.
#include "res://shaders/web_bones.gdshaderinc"
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "life.gdshaderinc"
#include "marks.gdshaderinc"
#include "coat.gdshaderinc"
#include "room.gdshaderinc"
uniform vec3 skin_dark : source_color = vec3(0.17, 0.155, 0.165);
uniform vec3 skin_ear : source_color = vec3(0.435, 0.375, 0.375);
uniform float mouth_open = 0.0;          // behind closed lips it is dark
uniform vec3 skin_mouth : source_color = vec3(0.54, 0.315, 0.32);
varying vec3 rest;
varying vec4 mask;
varying vec4 part;

void vertex() {
	WEB_BONES
	rest = CUSTOM0.xyz;
	mask = COLOR;
	part = CUSTOM1;
	vec3 v = VERTEX, n = NORMAL, t = TANGENT;
	float turn = live(rest, CUSTOM1.x, v, n, t);
	// The skin lies a little deeper than the coat begins, or it would show through where a joint or a lid bends the coarser coat.
	v -= n * (0.0004 + 0.0012 * min(turn, 0.8)) * smoothstep(0.015, 0.04, mask.r) * CUSTOM1.x;
	v -= n * min(mask.r * 0.009, 0.0014) * smoothstep(0.03, 0.08, mask.r) * (1.0 - CUSTOM1.x);
	VERTEX = v;
	NORMAL = n;
	room = room_light((MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * n));
}

void fragment() {
	if (lens_eats(FRAGCOORD.xy, lens_line(CAMERA_POSITION_WORLD, lens_a, lens_b), 0.46, 0.22, 0.10)) discard;
	vec3 mm = rest * 1000.0, h = mm - vec3(0.0, EYE_AT.yz);
	vec2 open_ = part.x > 0.5 ? bare_at(h) : vec2(0.0);
	// the skin between the lips stretches to a wide pink band when the mouth opens
	vec3 half_ = vec3(abs(h.x), h.yz);
	float lip = part.x > 0.5 && h.y < -8.0 && h.z < 8.0 ? mouth_open * smoothstep(2.0, 0.8, abs(h.y - mouth_line(half_))) * smoothstep(1.0, -0.5, mouth_back(half_)) : 0.0;
	float bald = max(max(open_.x, mask.b), lip);
	// under short hair the skin is hardly darker than the coat, under long hair it is in the shade
	vec3 below, c = coat_color(mm, part, mask.g, below);
	c = hair_tone(c, below, part, mask.g, 0.45, 0.5) * mix(0.72, 0.42, smoothstep(0.12, 0.40, mask.r));
	vec3 bare = web_lin3(skin_dark);
	if (part.x > 0.5) {
		if (h.z < -14.0) {
			bare = mix(bare, vec3(0.34, 0.26, 0.27), smoothstep(0.8, 0.0, nose_solid(h)));
			bare = mix(bare, vec3(0.02, 0.015, 0.015), smoothstep(0.6, 0.1, nostril(vec3(abs(h.x), h.yz))));
		}
		float inside = max(smoothstep(0.7, 0.3, mask.a), lip);
		vec3 gum = web_lin3(skin_mouth) * mix(0.10, 1.0, smoothstep(4.0, -13.0, h.z)) * (0.90 + 0.22 * noise(mm * 0.7));
		gum *= 1.0 - 0.28 * smoothstep(-19.0, -15.0, h.y) * smoothstep(0.2, 0.9, sin(h.z * 2.4 + 0.05 * h.x * h.x)) * smoothstep(8.0, 5.0, abs(h.x));      // ridges of the palate
		gum = mix(gum, web_lin3(skin_dark) * 1.6, smoothstep(-19.5, -23.5, h.z) * 0.6);
		bare = mix(bare, gum * mix(0.08, 1.0, mouth_open), inside);
		vec3 e = to_ear(vec3(abs(h.x), h.yz));
		float deep = smoothstep(26.0, -6.0, e.y);
		vec3 ear = mix(web_lin3(skin_ear), web_lin3(skin_ear) * vec3(0.42, 0.33, 0.34), deep) * (1.0 + 0.10 * noise(mm * 0.9) + 0.08 * noise(mm * 3.1));
		// folds of the gristle: two ridges run up from the opening, dark between them
		float fold_ = sin((e.x + 0.12 * e.y) * 0.55 + 1.2 * noise(vec3(e.xy * 0.10, 2.0))) * smoothstep(22.0, 4.0, e.y);
		ear *= 1.0 + 0.24 * fold_;
		ear = mix(ear, web_lin3(fur_pale) * 0.8, smoothstep(-5.0, -0.5, ear_leaf(e).y) * 0.75);     // fine hair near the rim
		bare = mix(bare, ear, open_.y);
		AO = mix(1.0, mix(1.0, 0.25, deep), open_.y);
		AO_LIGHT_AFFECT = 0.6;
		BACKLIGHT = vec3(0.13, 0.035, 0.025) * smoothstep(4.0, 16.0, e.y) * step(ear_leaf(e).y, 2.0);
	}
	float naked = max(bald, open_.y);
	ALBEDO = mix(c, bare, naked);
	ROUGHNESS = mix(mix(0.95, 0.52, naked), 0.28, max(smoothstep(0.7, 0.3, mask.a), 0.6 * lip));
	SPECULAR = 0.35;
	IRRADIANCE = room;
	RADIANCE = room;
	if (lip > 0.0) {                                          // stretched skin faces another way than at rest: take the direction from the triangles
		vec3 flat_ = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		NORMAL = normalize(mix(NORMAL, dot(flat_, VIEW) < 0.0 ? -flat_ : flat_, 0.85 * lip));
		SPECULAR = mix(0.35, 0.22, lip);
	}
	WEB_LIGHT_THIN
}
