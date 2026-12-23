// The colours of the coat, worked out from the rest place of a hair. Another cat only needs other numbers.
group_uniforms coat;
uniform vec3 fur_color : source_color = vec3(0.365, 0.380, 0.415);
uniform vec3 fur_dark : source_color = vec3(0.215, 0.226, 0.255);
uniform vec3 fur_pale : source_color = vec3(0.535, 0.535, 0.540);
uniform vec3 fur_under : source_color = vec3(0.455, 0.452, 0.455);
uniform float stripes : hint_range(0.0, 1.0) = 0.50;
uniform float white : hint_range(0.0, 1.0) = 0.0;       // 1: white bib, belly, muzzle and paws
group_uniforms;

float band(float x, float a, float b) { return smoothstep(a, b, sin(x * 6.28318)); }

// How dark the tabby pattern is here. p: rest place in millimetres, part: share of head, leg, tail.
float tabby(vec3 p, vec4 part) {
	vec3 q = vec3(abs(p.x), p.yz);
	float wob = noise(p * 0.030) + 0.5 * noise(p * 0.085 + 7.0);
	float broken = 0.62 + 0.50 * noise(p * vec3(0.03, 0.055, 0.03) + 31.0);
	// upright stripes on the flanks, they lean and curve over shoulder and thigh, and a dark line along the back
	float lean = 0.22 * (p.y - 200.0) + 0.38 * part.y * (p.y - 175.0) * sign(p.z);
	float d = band((p.z + lean) / 25.0 + wob * 0.32, 0.25, 0.95) * smoothstep(118.0, 168.0, p.y) * broken * smoothstep(7.0, 22.0, q.x);
	d = max(d, smoothstep(13.0, 5.0, q.x + wob * 3.0) * smoothstep(205.0, 222.0, p.y) * 0.85);
	// rings on the lower legs and on the tail
	float leg = band(p.y / 18.0 + wob * 0.25 + 0.012 * p.z, 0.20, 0.90) * smoothstep(20.0, 45.0, p.y) * broken;
	d = mix(d, leg, part.y * smoothstep(150.0, 108.0, p.y));
	float t = (p.z - 166.0) / 0.973;
	d = mix(d, max(band(t / 31.0 + wob * 0.12, -0.05, 0.75) * 0.9, smoothstep(222.0, 246.0, t)), part.z);
	// the M on the forehead and two lines from the eye over the cheek
	vec3 h = p - vec3(0.0, 288.0, -234.0);
	float back = max(h.z + 8.0, 0.0), v = abs(h.x) / (1.0 + 0.022 * back);
	float brow = band((v - 1.6) / 7.2, 0.10, 0.85) * smoothstep(16.5, 13.0, v) * smoothstep(8.0, 17.0, h.y);
	float cheek = band((h.y + 0.30 * h.z + 1.0) / 15.0, 0.25, 0.9) * smoothstep(23.0, 28.0, abs(h.x)) * smoothstep(-28.0, -20.0, h.y) * smoothstep(10.0, 2.0, h.y);
	return clamp(mix(d, max(brow, cheek * 0.8), part.x), 0.0, 1.0);
}

// Colour of a hair. tip: 0 root .. 1 tip, id: random number of the hair.
vec3 hair_color(vec3 p, vec4 part, float pale, float tip, float id) {
	float dark = tabby(p, part) * stripes * (1.0 - 0.75 * pale);
	vec3 c = mix(fur_color, fur_dark, dark), below = fur_under;
	c = mix(c, fur_pale, pale * 0.80);
	if (white > 0.0) {
		float wob = 0.14 * (noise(p * 0.11) - 0.5), sock = p.z < 0.0 ? 46.0 : 70.0;
		float w = white * max(smoothstep(0.36, 0.48, pale + wob), smoothstep(sock + 3.0, sock - 3.0, p.y + 50.0 * wob));
		c = mix(c, vec3(0.84, 0.82, 0.79), w);
		below = mix(below, vec3(0.80, 0.78, 0.75), w);
	}
	vec3 h = p - vec3(0.0, 288.0, -234.0);
	float round_eye = length(vec2(abs(h.x) - 18.0, h.y));
	c = mix(c, fur_pale, part.x * 0.45 * smoothstep(18.0, 12.0, round_eye) * step(h.z, 8.0) * (1.0 - white));
	c = mix(mix(below, c, 0.35), c, smoothstep(0.10, 0.55, tip));
	c *= mix(1.0, 0.74, smoothstep(0.55, 1.0, tip) * (1.0 - 0.8 * pale));
	float lips = part.x > 0.5 && h.z < -10.0 ? smoothstep(1.5, 0.3, abs(h.y - mouth_line(vec3(abs(h.x), h.yz)))) * smoothstep(13.0, 6.0, abs(h.x)) : 0.0;
	return c * (1.0 - 0.55 * lips) * (0.79 + 0.35 * id + 0.35 * smoothstep(0.955, 0.985, id) * (1.0 - part.x));          // every hair its own tone, a few are silver
}
