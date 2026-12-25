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

void sun_on(vec3 L_, vec3 C_, vec3 N_, vec3 V_, vec3 A_, float R_, inout vec3 D_, inout vec3 S_) {
	vec3 color = seen_light(C_);
	vec3 t = normalize(hair), l = L_, v = V_, n = normalize(N_);
	float nl = dot(n, l);
	float self = exp(-cover_ * 0.055 / max(nl + 0.25, 0.22));                 // the fur above takes light away
	float tl = dot(t, l), across = sqrt(max(1.0 - tl * tl, 0.0));
	float wrap = clamp((nl + 0.30) / 1.30, 0.0, 1.0);
	float gain = true ? SUN_GAIN : LAMP_GAIN, rim = true ? plush * 0.6 : plush;
	D_ += color * 1.0 * gain * self * wrap * mix(1.0, across, 0.28) / PI;
	vec3 h = normalize(l + v);
	float a = dot(normalize(t + n * 0.10), h), b = dot(normalize(t - n * 0.18), h);      // two bands, one towards the tip, one towards the root
	float gloss = pow(max(1.0 - a * a, 0.0), 22.0) * 0.009 + pow(max(1.0 - b * b, 0.0), 7.0) * 0.005;
	S_ += color * 1.0 * self * wrap * gloss * shine;
	float edge = 1.0 - abs(dot(n, v));
	D_ += color * 1.0 * gain * self * wrap * rim * edge * edge * edge / PI;
	float through = pow(max(dot(-l, v), 0.0), 3.0) * edge * edge * exp(-cover_ * 0.12);  // the bright seam against the light
	D_ += color * 1.0 * gain * through * 0.6;
}
