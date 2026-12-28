// light() for everything in the hall: the usual one (Burley, GGX), but the sun has the exact soft rim of cave_sun(). Without it the rim is a raster of dots.
// Nobody has to include it: close.gd (teach) gives it to every shader that knows the light of the hall. Who does it by hand says at the end of fragment():
//   cave_here = vec3(cave_sun(w, 0.0), 0.16 * SPECULAR * SPECULAR, mix(1.0, cave_cat(w, wn), 0.6));          w: the place in the world, wn: where the surface looks there
#include "res://shaders/under/cave.gdshaderinc"
varying vec3 cave_here;          // how much of the sun one sees from here, how much a surface that is no metal mirrors from the front, and how much light the body of the cat leaves over for it

float cave_edge(float c) {
	float m = clamp(1.0 - c, 0.0, 1.0), m2 = m * m;
	return m2 * m2 * m;
}

void light() {
	float nl = dot(NORMAL, LIGHT), here = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? cave_here.x : cave_here.z);
	if (nl > 0.0 && here > 0.0) {
		vec3 h = normalize(VIEW + LIGHT);
		float nv = max(dot(NORMAL, VIEW), 0.0001), lh = clamp(dot(LIGHT, h), 0.0, 1.0), nh = clamp(dot(NORMAL, h), 0.0, 1.0);
		float bend = 2.0 * lh * lh * ROUGHNESS - 0.5;
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * here * nl * (1.0 + bend * cave_edge(nv)) * (1.0 + bend * cave_edge(nl));
		float a = max(ROUGHNESS * ROUGHNESS, 0.002);
		float k = nh * nh * (a * a - 1.0) + 1.0;
		vec3 f0 = mix(vec3(cave_here.y), ALBEDO, METALLIC);
		vec3 f = f0 + (clamp(dot(f0, vec3(16.5)), METALLIC, 1.0) - f0) * cave_edge(lh);
		SPECULAR_LIGHT += LIGHT_COLOR * here * nl * a * a / (PI * k * k) * 0.5 / mix(2.0 * nl * nv, nl + nv, a) * f * SPECULAR_AMOUNT;
	}
#ifdef CAVE_THIN
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * here * (1.0 - max(nl, 0.0)) * BACKLIGHT;          // wool and paper let some through
#endif
}
