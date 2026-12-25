// The colours of the coat, worked out from the rest place of a hair. Another cat only needs other numbers.
group_uniforms coat;
#include "res://shaders/house/web_color.gdshaderinc"
uniform vec3 fur_color : source_color = vec3(0.488, 0.515, 0.565);
uniform vec3 fur_dark : source_color = vec3(0.300, 0.321, 0.364);
uniform vec3 fur_pale : source_color = vec3(0.675, 0.713, 0.778);
uniform vec3 fur_under : source_color = vec3(0.592, 0.632, 0.698);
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

// Colours of the coat at a place: of the hair (result) and of the soft wool below it. Costly, so ask only once.
vec3 coat_color(vec3 p, vec4 part, float pale, out vec3 below) {
	float dark = tabby(p, part) * stripes * (1.0 - 0.75 * pale);
	vec3 c = mix(web_lin3(fur_color), web_lin3(fur_dark), dark);
	below = web_lin3(fur_under);
	c = mix(c, web_lin3(fur_pale), pale * mix(0.80, 0.92, part.x));
	if (white > 0.0) {
		float wob = 0.14 * (noise(p * 0.11) - 0.5), sock = p.z < 0.0 ? 46.0 : 70.0;
		float w = white * max(smoothstep(0.36, 0.48, pale + wob), smoothstep(sock + 3.0, sock - 3.0, p.y + 50.0 * wob));
		c = mix(c, vec3(0.84, 0.82, 0.79), w);
		below = mix(below, vec3(0.80, 0.78, 0.75), w);
	}
	if (part.x > 0.5) {
		vec3 h = p - vec3(0.0, 288.0, -234.0);
		float round_eye = length(vec2(abs(h.x) - 18.0, h.y));
		c = mix(c, web_lin3(fur_pale), part.x * 0.32 * smoothstep(20.0, 13.5, round_eye) * step(h.z, 8.0) * (1.0 - white));
		if (h.z < -10.0) {
			float lips = smoothstep(1.5, 0.3, abs(h.y - mouth_line(vec3(abs(h.x), h.yz)))) * smoothstep(13.0, 6.0, abs(h.x));
			c *= 1.0 - 0.55 * lips;
			below *= 1.0 - 0.55 * lips;
		}
	}
	return c;
}

// Dense fur falls apart into locks, narrow across the lie of the hair and long along it. They are what one sees of a coat from the distance of the
// camera, where single hairs melt together. p: rest place, lie: of the fur there, metres. wide: metres of one pixel.
// Returns the way to the middle of the lock (xyz, 1 = as far as the next one) and how pale it is (w, 0.5 = middle).
uniform float lock_tile = 0.060;          // 16 locks
uniform float lock_long = 0.0052;         // metres between two looks along the hair
vec4 lock_at(sampler3D tufts_, vec3 p, vec3 lie, float wide) {
	float level = max(log2(wide / lock_tile * 64.0 + 1e-6), 0.8);
	vec4 s = textureLod(tufts_, p / lock_tile, level) * 1.2 + textureLod(tufts_, (p + lie * lock_long) / lock_tile, level) + textureLod(tufts_, (p - lie * lock_long * 0.9) / lock_tile, level);
	s /= 3.2;
	s.xyz = (s.xyz * 2.0 - 1.0) * 1.6;
	return vec4(s.xyz - lie * dot(s.xyz, lie), 0.5 + (s.w - 0.5) * 1.7);
}
// How open the coat is here: 0 in the middle of a lock .. 1 in the parting between two.
float parting(vec4 lock_, vec4 part) { return smoothstep(0.22, 0.60, length(lock_.xyz)) * (1.0 - 0.75 * part.x) * (1.0 - 0.55 * part.y); }

// The tone of one hair. tip: 0 root .. 1 tip, id: random number of the hair.
vec3 hair_tone(vec3 c, vec3 below, vec4 part, float pale, float tip, float id) {
	c = mix(mix(below, c, 0.35), c, smoothstep(0.10, 0.55, tip));
	c *= mix(1.0, 0.74, smoothstep(0.55, 1.0, tip) * (1.0 - 0.8 * pale));
	return c * (0.79 + 0.35 * id + 0.35 * smoothstep(0.955, 0.985, id) * (1.0 - part.x));      // every hair its own tone, a few are silver
}

uniform float lock_tones = 0.75;
// What the locks do to the colour: each has its own tone, and where the coat opens the pale wool shows.
vec3 lock_tone(vec3 c, vec3 below, vec4 lock_, float open_, vec4 part) {
	c *= 1.0 + (lock_.w - 0.5) * lock_tones * (1.0 - 0.7 * part.x);
	return mix(c, below * 1.05, 0.40 * open_);
}
