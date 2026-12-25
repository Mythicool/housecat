// The light of the rooms on the cat, see shaders/house/gi.gdshaderinc. When a test runs without the house, the light of the environment stays.
#include "res://shaders/house/near_lens.gdshaderinc"
uniform vec3 lens_a = vec3(0.0, -90.0, 0.0);      // hips and head of the cat in the world, so that every view knows how near it is
uniform vec3 lens_b = vec3(0.0, -90.0, 0.1);
#define GI_MOVER                     // it throws no shadow on itself
#include "res://shaders/house/gi.gdshaderinc"
// The sun is many times stronger than the light in the shade of a room, and the fur keeps part of every light for itself. These three numbers bring the
// coat as a whole to the brightness of a matte card with the colour fur_color, in the sun and in the shade (measured by tests/t_cat_looks.gd).
uniform float SOFT_GAIN = 2.35;
uniform float LAMP_GAIN = 1.0;
// In full sun a matte card of this gray is nearly white in the picture, and so was the cat. A person still sees a gray cat, so the coat takes only a third of the sun.
uniform float SUN_GAIN = 0.30;
// The eye of a person knows that the cat is gray, also in yellow light. A picture does not know it and shows a brown cat. So part of the colour of the light is left out.
uniform float GRAY_EYE = 0.3;
vec3 seen_light(vec3 c) { return mix(c, vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), GRAY_EYE); }
// Soft light from all sides for coat and skin, for IRRADIANCE. Worked out per vertex, because it changes slowly.
// Use the place in the rest pose (CUSTOM0) for it and never VERTEX: the depth pass leaves this value out, and when it shares work with the position,
// the driver rounds the position differently in the two passes. Then the picture gets black holes.
varying vec4 room;

// p, n: place and normal in the world
vec4 room_light(vec3 p, vec3 n) { return gi_on < 0.5 ? vec4(0.0) : vec4(seen_light(gi_soft(p, n) * gi_shade(p, n) * SOFT_GAIN + gi_lamp(p, n) * LAMP_GAIN * 1.3), 1.0); }

// The same in fragment() for small things. p, n: in the space of the camera, as VERTEX and NORMAL are there.
vec4 room_here(vec3 p, vec3 n, mat4 to_world) { return room_light((to_world * vec4(p, 1.0)).xyz, normalize(mat3(to_world) * n)); }

// What a smooth place mirrors, for RADIANCE.
vec4 room_mirror(vec3 p, vec3 n, float w_rough, mat4 to_world) {
	if (gi_on < 0.5) return vec4(0.0);
	vec3 w_q = (to_world * vec4(p, 1.0)).xyz, m = normalize(mat3(to_world) * reflect(normalize(p), n));
	return vec4(gi_mirror(w_q, m, w_rough), 1.0);
}
