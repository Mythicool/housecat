// Light on hair, shared by the layers of the coat and by the single hairs. Light runs along a hair, so the shine is a band across it.
uniform float shine = 1.0;
varying vec3 hair;                        // direction of the hair here, view space
varying float cover_;                     // millimetres of fur above this place

uniform float plush = 0.75;               // how bright the edge of the coat is: there one looks along the pale sides of the hairs

// The soft light of the room on a lock. It was worked out for the smooth body, so here only the difference counts: what turns up gets more of it.
vec4 soft_light(vec4 all, vec3 n, vec3 smooth_, vec3 v, vec3 up) {
	float edge = 1.0 - clamp(dot(smooth_, v), 0.0, 1.0);
	return vec4(all.rgb * clamp(1.0 + 0.55 * dot(n - smooth_, up), 0.5, 1.5) * (1.0 + plush * edge * edge * edge), all.a);
}

void light() {
	vec3 color = seen_light(LIGHT_COLOR);
	vec3 t = normalize(hair), l = LIGHT, v = VIEW, n = normalize(NORMAL);
	float nl = dot(n, l);
	float self = exp(-cover_ * 0.055 / max(nl + 0.25, 0.22));                 // the fur above takes light away
	float tl = dot(t, l), across = sqrt(max(1.0 - tl * tl, 0.0));
	float wrap = clamp((nl + 0.30) / 1.30, 0.0, 1.0);
	float gain = LIGHT_IS_DIRECTIONAL ? SUN_GAIN : LAMP_GAIN, rim = LIGHT_IS_DIRECTIONAL ? plush * 0.6 : plush;
	DIFFUSE_LIGHT += color * ATTENUATION * gain * self * wrap * mix(1.0, across, 0.28) / PI;
	vec3 h = normalize(l + v);
	float a = dot(normalize(t + n * 0.10), h), b = dot(normalize(t - n * 0.18), h);      // two bands, one towards the tip, one towards the root
	float gloss = pow(max(1.0 - a * a, 0.0), 22.0) * 0.009 + pow(max(1.0 - b * b, 0.0), 7.0) * 0.005;
	SPECULAR_LIGHT += color * ATTENUATION * self * wrap * gloss * shine;
	float edge = 1.0 - abs(dot(n, v));
	DIFFUSE_LIGHT += color * ATTENUATION * gain * self * wrap * rim * edge * edge * edge / PI;
	float through = pow(max(dot(-l, v), 0.0), 3.0) * edge * edge * exp(-cover_ * 0.12);  // the bright seam against the light
	DIFFUSE_LIGHT += color * ATTENUATION * gain * through * 0.6;
}
