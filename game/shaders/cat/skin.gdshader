shader_type spatial;
render_mode cull_back;
// The skin: hidden under the coat nearly everywhere, bare at lids, lips, pads and inside the ears.
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "life.gdshaderinc"
#include "marks.gdshaderinc"
#include "coat.gdshaderinc"
uniform vec3 skin_dark : source_color = vec3(0.17, 0.155, 0.165);
uniform vec3 skin_ear : source_color = vec3(0.435, 0.375, 0.375);
uniform vec3 skin_mouth : source_color = vec3(0.54, 0.315, 0.32);
varying vec3 rest;
varying vec4 mask;
varying vec4 part;

void vertex() {
	rest = CUSTOM0.xyz;
	mask = COLOR;
	part = CUSTOM1;
	vec3 v = VERTEX, n = NORMAL, t = TANGENT;
	float turn = live(rest, CUSTOM1.x, v, n, t);
	v -= n * (0.0004 + 0.0012 * min(turn, 0.8)) * smoothstep(0.015, 0.04, mask.r) * CUSTOM1.x;       // short fur must cover the skin when the lids bend it
	VERTEX = v;
	NORMAL = n;
}

void fragment() {
	vec3 mm = rest * 1000.0, h = mm - vec3(0.0, EYE_AT.yz);
	vec2 open_ = part.x > 0.5 ? bare_at(h) : vec2(0.0);
	float bald = max(open_.x, mask.b);
	// under short hair the skin is hardly darker than the coat, under long hair it is in the shade
	vec3 c = hair_color(mm, part, mask.g, 0.45, 0.5) * mix(0.72, 0.42, smoothstep(0.12, 0.40, mask.r));
	vec3 bare = skin_dark;
	if (part.x > 0.5) {
		if (h.z < -14.0) {
			bare = mix(bare, vec3(0.34, 0.26, 0.27), smoothstep(0.8, 0.0, nose_solid(h)));
			bare = mix(bare, vec3(0.02, 0.015, 0.015), smoothstep(0.6, 0.1, nostril(vec3(abs(h.x), h.yz))));
		}
		float inside = smoothstep(0.7, 0.3, mask.a);
		vec3 gum = skin_mouth * mix(0.10, 1.0, smoothstep(4.0, -13.0, h.z)) * (0.90 + 0.22 * noise(mm * 0.7));
		gum *= 1.0 - 0.28 * smoothstep(-19.0, -15.0, h.y) * smoothstep(0.2, 0.9, sin(h.z * 2.4 + 0.05 * h.x * h.x)) * smoothstep(8.0, 5.0, abs(h.x));      // ridges of the palate
		gum = mix(gum, skin_dark * 1.6, smoothstep(-19.5, -23.5, h.z) * 0.6);
		bare = mix(bare, gum, inside);
		vec3 e = to_ear(vec3(abs(h.x), h.yz));
		float deep = smoothstep(26.0, -6.0, e.y);
		vec3 ear = mix(skin_ear, skin_ear * vec3(0.42, 0.33, 0.34), deep) * (1.0 + 0.10 * noise(mm * 0.9) + 0.08 * noise(mm * 3.1));
		// folds of the gristle: two ridges run up from the opening, dark between them
		float fold_ = sin((e.x + 0.12 * e.y) * 0.55 + 1.2 * noise(vec3(e.xy * 0.10, 2.0))) * smoothstep(22.0, 4.0, e.y);
		ear *= 1.0 + 0.24 * fold_;
		ear = mix(ear, fur_pale * 0.8, smoothstep(-5.0, -0.5, ear_leaf(e).y) * 0.75);     // fine hair near the rim
		bare = mix(bare, ear, open_.y);
		AO = mix(1.0, mix(1.0, 0.25, deep), open_.y);
		AO_LIGHT_AFFECT = 0.6;
		BACKLIGHT = vec3(0.13, 0.035, 0.025) * smoothstep(4.0, 16.0, e.y) * step(ear_leaf(e).y, 2.0);
	}
	float naked = max(bald, open_.y);
	ALBEDO = mix(c, bare, naked);
	ROUGHNESS = mix(mix(0.95, 0.52, naked), 0.28, smoothstep(0.7, 0.3, mask.a));
	SPECULAR = 0.35;
}
