// The light of the rooms on the cat, see shaders/house/gi.gdshaderinc. When a test runs without the house, the light of the environment stays.
#include "res://shaders/house/gi.gdshaderinc"
// The sun is many times stronger than the light in the shade of a room. A coat that is gray in the sun would be black everywhere else, and the player
// wants a gray cat. So soft light and lamps count more on the cat than on the furniture, sun and moon do not.
const float SOFT_GAIN = 2.3;
const float LAMP_GAIN = 2.0;
// Soft light from all sides for coat and skin, for IRRADIANCE. Worked out per vertex, because it changes slowly.
// Use the place in the rest pose (CUSTOM0) for it and never VERTEX: the depth pass leaves this value out, and when it shares work with the position,
// the driver rounds the position differently in the two passes. Then the picture gets black holes.
varying vec4 room;

// p, n: place and normal in the world
vec4 room_light(vec3 p, vec3 n) { return gi_on < 0.5 ? vec4(0.0) : vec4(gi_light(p, n) * gi_shade(p, n) * SOFT_GAIN, 1.0); }

// The same in fragment() for small things. p, n: in the space of the camera, as VERTEX and NORMAL are there.
vec4 room_here(vec3 p, vec3 n, mat4 to_world) { return room_light((to_world * vec4(p, 1.0)).xyz, normalize(mat3(to_world) * n)); }

// What a smooth place mirrors, for RADIANCE.
vec4 room_mirror(vec3 p, vec3 n, float rough, mat4 to_world) {
	if (gi_on < 0.5) return vec4(0.0);
	vec3 q = (to_world * vec4(p, 1.0)).xyz, m = normalize(mat3(to_world) * reflect(normalize(p), n));
	return vec4(gi_mirror(q, m, rough), 1.0);
}
