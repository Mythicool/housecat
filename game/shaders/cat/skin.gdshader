shader_type spatial;
render_mode cull_back;
// The skin: hidden under the coat nearly everywhere, bare at lids, lips, pads and inside the ears.
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "life.gdshaderinc"
#include "marks.gdshaderinc"
#include "coat.gdshaderinc"
uniform vec3 skin_dark : source_color = vec3(0.20, 0.18, 0.19);
uniform vec3 skin_pink : source_color = vec3(0.56, 0.42, 0.41);
varying vec3 rest;
varying vec4 mask;
varying vec4 part;

void vertex() {
	rest = CUSTOM0.xyz;
	mask = COLOR;
	part = CUSTOM1;
	vec3 v = VERTEX, n = NORMAL, t = TANGENT;
	live(rest, CUSTOM1.x, v, n, t);
	VERTEX = v;
	NORMAL = n;
}

void fragment() {
	vec3 mm = rest * 1000.0, h = mm - vec3(0.0, EYE_AT.yz);
	vec2 open_ = part.x > 0.5 ? bare_at(h) : vec2(0.0);
	float bald = max(open_.x, mask.b);
	vec3 fur = hair_color(mm, part, mask.g, 0.1, 0.5) * 0.35;
	vec3 bare = mix(skin_dark, vec3(0.30, 0.085, 0.085) * smoothstep(12.0, -4.0, h.z), smoothstep(0.7, 0.3, mask.a));
	bare = mix(bare, skin_pink * mix(0.55, 1.0, smoothstep(-6.0, 22.0, to_ear(vec3(abs(h.x), h.yz)).y)), open_.y);
	bare *= 0.92 + 0.12 * noise(mm * 1.5);
	float naked = max(bald, open_.y);
	ALBEDO = mix(fur, bare, naked);
	ROUGHNESS = mix(0.95, 0.50, naked);
	SPECULAR = 0.35;
}
