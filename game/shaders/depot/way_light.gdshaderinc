// Our cardboard and our printed words in the light of the house: the same two functions as steel_light.gdshaderinc, answered by the light probes of the rooms.
// Include it first, then steel_light.gdshaderinc finds HALL_KNOWN and stays away.
#define HALL_KNOWN
#include "res://shaders/house/gi.gdshaderinc"

vec3 hall_light(vec3 p, vec3 n) { return gi_light_in(p, n, gi_candidates(p.xz)) * gi_shade(p, n); }

vec3 hall_mirror(vec3 p, vec3 d, float ro) { return gi_mirror(p, d, ro); }
