// What comes too near to the lens dissolves softly into fine grains before it fills the picture: the fur of the cat, the sweater of Robin.
// Every view does it for itself (the pet cameras of src/goat/replay too), nothing has to be switched. Used by the shaders of cat and human, set by CatCamera.
// from: all there. to: only `rest` of it is left.
#ifndef NEAR_LENS
#define NEAR_LENS
bool lens_eats(vec2 pixel, float far_, float from, float to, float rest) {
	if (far_ > from) return false;
	float grain = fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
	return grain > mix(rest, 1.0, smoothstep(to, from, far_));
}
// Distance from a point to the line between a and b.
float lens_line(vec3 p, vec3 a, vec3 b) {
	vec3 w = b - a;
	return distance(p, a + w * clamp(dot(p - a, w) / max(dot(w, w), 1e-5), 0.0, 1.0));
}
#endif
