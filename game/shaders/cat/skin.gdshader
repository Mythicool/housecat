shader_type spatial;
render_mode cull_back;
// The skin: hidden under the coat nearly everywhere, bare at lids, lips, pads and inside the ears.
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "life.gdshaderinc"
#include "coat.gdshaderinc"
uniform vec3 skin_dark : source_color = vec3(0.20, 0.18, 0.19);
uniform vec3 skin_pink : source_color = vec3(0.62, 0.45, 0.42);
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
	vec3 mm = rest * 1000.0;
	vec3 fur = hair_color(mm, part, mask.g, 0.1, 0.5) * 0.35;
	vec3 bare = mix(skin_dark, skin_pink, part.w * 0.85);
	bare *= 0.92 + 0.12 * noise(mm * 1.5);
	ALBEDO = mix(fur, bare, smoothstep(0.3, 0.8, mask.b));
	ROUGHNESS = mix(0.95, 0.55, mask.b);
	SPECULAR = 0.35;
}
