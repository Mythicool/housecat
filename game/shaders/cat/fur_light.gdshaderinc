// Light on hair, shared by the layers of the coat and by the single hairs. Light runs along a hair, so the shine is a band across it.
uniform float shine = 1.0;
varying vec3 hair;                        // direction of the hair here, view space
varying float cover_;                     // millimetres of fur above this place

void light() {
	vec3 t = normalize(hair), l = LIGHT, v = VIEW, n = normalize(NORMAL);
	float nl = dot(n, l);
	float self = exp(-cover_ * 0.055 / max(nl + 0.25, 0.22));                 // the fur above takes light away
	float tl = dot(t, l), across = sqrt(max(1.0 - tl * tl, 0.0));
	float wrap = clamp((nl + 0.30) / 1.30, 0.0, 1.0);
	float gain = LIGHT_IS_DIRECTIONAL ? 1.0 : LAMP_GAIN;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * gain * self * wrap * mix(1.0, across, 0.28) / PI;
	vec3 h = normalize(l + v);
	float a = dot(normalize(t + n * 0.10), h), b = dot(normalize(t - n * 0.18), h);      // two bands, one towards the tip, one towards the root
	float gloss = pow(max(1.0 - a * a, 0.0), 22.0) * 0.009 + pow(max(1.0 - b * b, 0.0), 7.0) * 0.005;
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * self * wrap * gloss * shine;
	float edge = 1.0 - abs(dot(n, v));
	float through = pow(max(dot(-l, v), 0.0), 3.0) * edge * edge * exp(-cover_ * 0.12);  // the bright seam against the light
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * gain * through * 0.6;
}
