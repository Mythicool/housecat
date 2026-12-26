shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

// Each little print is 72 by 100. Work in faded sRGB inks until the last step.
// Centred x, y down, ivory rebate around the print and a pencilled title below.
uniform int picture_id = 0;

const vec3 INK = vec3(0.127, 0.138, 0.185);
const vec3 CREAM = vec3(1.0, 0.942, 0.805);
const vec3 GOLD = vec3(1.0, 0.712, 0.274);
const vec3 POPPY = vec3(0.843, 0.235, 0.182);
const vec3 SPRUCE = vec3(0.088, 0.255, 0.277);
const vec3 FROST = vec3(0.915, 0.94, 0.91);

float grain(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.11369, 0.13787));
	q += dot(q, q.yzx + 19.19);
	return fract((q.x + q.y) * q.z);
}

vec2 tilt(vec2 p, float a) {
	return vec2(dot(p, vec2(cos(a), sin(a))), dot(p, vec2(-sin(a), cos(a))));
}

float oval(vec2 p, vec2 r) {
	return (length(p / r) - 1.0) * min(r.x, r.y);
}

float stroke(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 ab = b - a;
	float u = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(p - a - u * ab) - mix(ra, rb, u);
}

void lay(inout vec3 c, vec3 ink, float d, float aa) {
	c = mix(c, ink, pk_ink(d, aa));
}

// A row of spruces. Individual heights, drooping branches, a dark bank below.
float grove(vec2 p, float spacing, float h) {
	float i = floor(p.x / spacing);
	float x = abs(fract(p.x / spacing) - 0.5) * spacing;
	float y = p.y + h * (0.54 + 0.47 * grain(vec2(i, h)));
	float width = (0.42 * y + 0.26 * mod(y, 0.18 * h)) * spacing / h;
	return min(-p.y, max(x - width, -y));
}

float seagull(vec2 p) {
	p.x = abs(p.x);
	return min(stroke(p, vec2(0.0), vec2(2.3, -1.8), 0.25, 0.48),
			stroke(p, vec2(2.3, -1.8), vec2(5.2, -2.1), 0.48, 0.02));
}

// The parasol, the cliff house and the canoe share the same stretch of water.
// The sky and the reflected light change with the place and time of day.
vec3 waterside(vec2 p, float aa) {
	bool lake = picture_id == 6;
	bool beach = picture_id == 0;
	float level = lake ? 46.0 : (beach ? 43.0 : 40.0);
	vec2 sun = lake ? vec2(7.0, 28.0) : (beach ? vec2(-17.0, 22.0) : vec2(17.5, 27.0));
	vec3 zenith = lake ? vec3(0.334, 0.399, 0.59) : vec3(0.182, 0.594, 0.72);
	vec3 light_ink = lake ? vec3(1.0, 0.622, 0.368) : vec3(1.0, 0.869, 0.696);
	vec3 c = mix(zenith, light_ink, smoothstep(-5.0, level, p.y));
	float globe = length(p - sun);
	c = mix(c, GOLD, 0.32 * (1.0 - smoothstep(6.0, 26.0, globe)));
	lay(c, CREAM, globe - (lake ? 9.1 : 7.3), aa);
	vec2 wind = p - (lake ? vec2(-25.0, 21.0) : vec2(22.0, 18.0));
	float cloud = min(oval(wind, vec2(15.0, 2.4)), oval(wind - vec2(5.0, -2.0), vec2(7.4, 4.1)));
	cloud = min(cloud, oval(wind - vec2(-13.0, 3.7), vec2(10.0, 0.61)));
	c = mix(c, CREAM, 0.63 * pk_ink(cloud, aa));
	float distant = 33.3 + 0.37 * abs(p.x + 20.0) + 1.3 * sin(p.x * 0.37);
	distant = min(distant, 32.0 + 0.53 * abs(p.x - 28.0) + 1.0 * sin(p.x * 0.71));
	lay(c, lake ? vec3(0.514, 0.395, 0.475) : vec3(0.348, 0.544, 0.592), distant - p.y, aa);
	if (lake) {
		float shore = 45.4 - 0.18 * abs(p.x + 6.0) + 1.2 * sin(p.x * 0.22);
		lay(c, vec3(0.206, 0.312, 0.362), grove(p - vec2(0.0, shore), 2.4, 6.2), aa);
	} else {
		vec2 g = p - (beach ? vec2(1.0, 18.0) : vec2(-17.0, 18.0));
		float birds = min(seagull(tilt(g, -0.18)), seagull(1.45 * tilt(g - vec2(8.1, 3.6), 0.29)) / 1.45);
		lay(c, INK, birds, aa);
	}
	float depth = clamp((p.y - level) / 41.0, 0.0, 1.0);
	vec3 sea = mix(lake ? vec3(0.696, 0.519, 0.455) : vec3(0.087, 0.473, 0.592),
			lake ? vec3(0.15, 0.306, 0.396) : vec3(0.326, 0.778, 0.697), depth);
	vec2 rip = vec2(p.x / 13.0, (p.y - level) * 0.45 + 0.14 * sin(0.38 * p.x));
	float wake = grain(floor(rip.yx) + 5.0);
	float glint = pk_ink(abs(fract(rip.y) - 0.5) - (0.08 + 0.18 * wake), aa * 0.45);
	float shaft = 1.0 - smoothstep(2.0, 5.0 + 15.0 * depth, abs(p.x - sun.x + 8.0 * (wake - 0.5)));
	sea = mix(sea, light_ink, shaft * 0.47);
	sea = mix(sea, CREAM, glint * (0.49 * step(0.56, wake) + 0.48 * shaft));
	lay(c, sea, level - p.y, aa);
	if (beach) {
		// A little sloop well beyond the breakers.
		vec2 s = p - vec2(17.5, 53.0);
		float sail = max(max(0.41 - s.x, s.y + 1.45), s.x - 0.48 * (s.y + 17.0));
		lay(c, CREAM, sail, aa);
		lay(c, POPPY, max(max(s.x + 0.67, s.y + 1.54), -s.x - 0.49 * (s.y + 13.5)), aa);
		lay(c, INK, min(max(abs(s.x) + 1.5 * s.y - 7.5, abs(s.y) - 0.95),
				pk_line(s, vec2(0.0, -16.0), vec2(0.0)) - 0.24), aa);
		float sand = 62.0 + 0.18 * p.x + 0.93 * sin(0.32 * p.x) - p.y;
		lay(c, CREAM, sand - 1.2, aa);
		lay(c, vec3(0.986, 0.767, 0.515), sand, aa);
		lay(c, vec3(0.758, 0.449, 0.32), oval(p - vec2(-14.0, 79.0), vec2(17.9, 3.1)), aa);
		vec2 t = tilt(p - vec2(-11.0, 49.0), -0.14);
		lay(c, INK, pk_rect(t - vec2(0.0, 7.7), vec2(0.59, 20.5), 0.4), aa);
		float band = t.x / max(5.0, (t.y + 11.8) * 1.68);
		float hem = 1.2 * abs(sin(band * 7.85));
		float canopy = max(oval(t, vec2(23.0, 10.9)), t.y - hem);
		vec3 stripe = mix(POPPY, CREAM, step(0.5, fract(1.25 * band + 0.22)));
		lay(c, stripe * (0.88 - 0.011 * t.y), canopy, aa);
		lay(c, CREAM, max(abs(t.y - hem) - 0.54, abs(t.x) - 22.9), aa);
		// A striped beach towel recedes up the slope.
		vec2 rug = p - vec2(14.0, 80.0);
		rug.x -= 0.88 * rug.y;
		lay(c, mix(SPRUCE, CREAM, step(2.0, mod(rug.x, 4.0))), pk_rect(rug, vec2(11.0, 5.8), 0.58), aa);
	} else if (lake) {
		// Dark near shore, open water down the middle and a red cedar canoe.
		float shore = 47.0 + 0.27 * (abs(p.x + 1.5) - 17.0);
		lay(c, SPRUCE, max(grove(p - vec2(0.0, shore), 6.3, 23.0), max(17.5 - abs(p.x + 2.0), p.y - shore)), aa);
		float bank = 18.0 - abs(p.x + 1.5);
		lay(c, sea * 0.63, max(abs(p.y - shore - 1.3) - 1.45, bank), aa);
		lay(c, SPRUCE, max(abs(p.y - shore + 0.32) - 0.67, bank - 0.55), aa);
		vec2 boat = p - vec2(-2.0, 65.0);
		lay(c, INK, oval(boat - vec2(1.0, 1.9), vec2(18.8, 1.2)), aa);
		float lip = boat.y + 1.2 + 0.014 * boat.x * boat.x;
		float hull = max(max(-lip, boat.y - 1.35 + 0.006 * boat.x * boat.x), abs(boat.x) + 0.87 * boat.y - 12.9);
		lay(c, POPPY, max(hull, abs(boat.x) - 17.7), aa);
		lay(c, GOLD, max(abs(lip) - 0.42, abs(boat.x) - 17.7), aa);
		lay(c, INK, stroke(boat, vec2(-4.0, -7.7), vec2(5.0, 4.6), 0.32, 0.61), aa);
		lay(c, GOLD, oval(tilt(boat - vec2(5.0, 4.6), -0.60), vec2(1.33, 3.3)), aa);
		vec2 reeds = vec2(abs(p.x), p.y);
		float stems = min(stroke(reeds, vec2(29.0, 92.0), vec2(24.0, 66.0), 0.7, 0.26),
				stroke(reeds, vec2(27.0, 91.0), vec2(15.0, 75.0), 1.68, 0.04));
		stems = min(stems, oval(tilt(reeds - vec2(24.0, 66.0), -0.19), vec2(1.0, 4.0)));
		lay(c, INK, min(stems, 88.4 - abs(p.x) * 0.24 + 1.64 * sin(p.x * 0.18) - p.y), aa);
	} else {
		// The same white cottage on the windy headland, a ridge of tiled roof.
		float cliff = 68.0 + 0.33 * p.x + 2.0 * sin(p.x * 0.33) - p.y;
		lay(c, INK, min(cliff, max(p.x - 10.0 + 0.08 * p.y, 55.0 - p.y)), aa);
		float hill = 54.8 + 0.03 * (p.x + 13.0) * (p.x + 13.0) - p.y;
		lay(c, vec3(0.368, 0.513, 0.297), hill, aa);
		lay(c, vec3(0.77, 0.683, 0.411), max(hill, -hill - 3.4), aa);
		vec2 h = p - vec2(-10.0, 50.0);
		vec2 g = h - vec2(-5.0, 0.0);
		lay(c, vec3(0.602, 0.597, 0.505), pk_rect(h - vec2(9.4, -2.1), vec2(6.2, 8.7), 0.2), aa);
		lay(c, CREAM, max(max(abs(g.x) - 8.5, g.y - 6.6), 1.03 * abs(g.x) - 19.6 - g.y), aa);
		lay(c, INK, pk_rect(h - vec2(4.4, -17.4), vec2(1.72, 5.0), 0.23), aa);
		lay(c, POPPY, max(abs(g.y + 15.5) - 5.2, abs(g.x - g.y - 25.8) - 5.62), aa);
		lay(c, vec3(0.56, 0.191, 0.166), max(abs(g.y + 20.4 - abs(g.x) * 1.03) - 0.98, abs(g.x) - 10.4), aa);
		float panes = pk_rect(vec2(abs(g.x) - 5.36, g.y + 4.0), vec2(1.7, 2.32), 0.2);
		panes = min(panes, pk_rect(vec2(abs(h.x - 9.48) - 2.93, h.y + 4.0), vec2(1.3, 2.32), 0.21));
		lay(c, SPRUCE, min(panes, pk_rect(g - vec2(0.0, 2.15), vec2(1.98, 4.5), 0.2)), aa);
		lay(c, CREAM, max(panes, abs(g.y + 4.43) - 0.28), aa);
		lay(c, GOLD, length(g - vec2(1.1, 2.95)) - 0.43, aa);
		lay(c, INK, length(g + vec2(0.0, 12.6)) - 1.92, aa);
		lay(c, GOLD, length(g + vec2(0.0, 12.6)) - 1.17, aa);
		vec2 post = vec2(mod(p.x, 7.7) - 3.85, p.y - 72.0 - p.x * 0.13);
		lay(c, CREAM, min(max(abs(post.x) - 0.66, -post.y), abs(post.y - 2.6) - 0.64), aa);
		lay(c, SPRUCE, 79.2 - p.y + 1.2 * sin(p.x * 0.41), aa);
	}
	return c;
}

// Snow behind the subjects. Where the lawn starts there is an old red fence.
vec3 winter(vec2 p, float aa) {
	bool garden = picture_id == 5;
	vec3 sky = mix(vec3(0.232, 0.388, 0.527), vec3(1.0, 0.795, 0.658), smoothstep(0.0, 54.0, p.y));
	vec2 sun = p - (garden ? vec2(-13.0, 23.0) : vec2(2.0, 18.0));
	lay(sky, CREAM, length(sun) - 6.8, aa);
	float bank = 49.0 + 3.3 * sin(p.x * 0.16);
	lay(sky, vec3(0.44, 0.563, 0.671), grove(p - vec2(0.0, bank), 6.3, 27.0), aa);
	float trees = grove(p - vec2(6.4, 56.0), 13.9, 41.4);
	lay(sky, SPRUCE, trees, aa);
	lay(sky, FROST, max(trees, abs(mod(p.y + 0.7 * abs(mod(p.x - 6.4, 13.9) - 6.95), 7.35) - 4.2) - 0.55), aa);
	lay(sky, vec3(0.683, 0.769, 0.829), bank - p.y + 3.0, aa);
	if (garden) {
		vec2 slat = vec2(mod(p.x, 6.3) - 3.15, p.y - 49.4 - 0.12 * p.x);
		float fence = max(abs(slat.x) - 2.45, abs(slat.x) * 0.62 - slat.y);
		lay(sky, vec3(0.632, 0.235, 0.225), min(fence, abs(slat.y - 6.4) - 1.34), aa);
		lay(sky, FROST, oval(slat - vec2(0.0, 0.75), vec2(2.85, 1.29)), aa);
		// A curious redbreast and a few red berries, just out of reach.
		vec2 b = p - vec2(21.0, 25.0);
		float tree = stroke(b, vec2(14.0, 1.6), vec2(-8.5, 5.76), 1.38, 0.19);
		tree = min(tree, stroke(b, vec2(9.0, 2.5), vec2(3.2, -10.0), 0.96, 0.14));
		lay(sky, INK, tree, aa);
		lay(sky, FROST, stroke(b, vec2(14.0, -0.4), vec2(6.0, 1.4), 1.4, 0.38), aa);
		float berries = min(length(b - vec2(3.4, -10.4)), length(b - vec2(5.7, -8.1)));
		lay(sky, POPPY, min(berries, length(b - vec2(3.1, -7.8))) - 1.3, aa);
		float robin = min(oval(b, vec2(4.2, 4.0)), length(b + vec2(2.2, 2.5)) - 2.54);
		robin = min(robin, stroke(b, vec2(1.2, 1.0), vec2(8.0, -1.1), 1.6, 0.25));
		robin = min(robin, stroke(b, vec2(-4.0, -2.5), vec2(-6.7, -1.7), 0.85, 0.05));
		lay(sky, INK, robin, aa);
		lay(sky, POPPY, oval(b + vec2(1.8, -0.9), vec2(2.67, 2.92)), aa);
		lay(sky, CREAM, length(b + vec2(3.1, 3.0)) - 0.43, aa);
	}
	lay(sky, FROST, 59.5 - p.y + 2.1 * sin(p.x * 0.22), aa);
	return sky;
}

// Robin and a friend. The pair lean towards one another in the two portraits.
// The glasses, untidy fringe, freckles and brick jumper belong to Robin.
vec3 portrait(vec3 c, vec2 p, float aa, bool robin) {
	bool snowy = picture_id == 8;
	bool laugh = picture_id == 2;
	bool hug = picture_id == 4;
	vec3 hair = robin ? vec3(0.23, 0.143, 0.132) : vec3(0.609, 0.278, 0.139);
	vec3 skin = robin ? vec3(0.943, 0.704, 0.545) : vec3(1.0, 0.789, 0.601);
	vec3 blush = vec3(0.872, 0.378, 0.296);
	vec3 pullover = robin ? vec3(0.713, 0.299, 0.182) : vec3(0.109, 0.4, 0.406);
	vec2 q = vec2(abs(p.x), p.y);
	float hairline = oval(p - vec2(0.0, -2.0), vec2(14.8, 16.8));
	hairline = min(hairline, stroke(q, vec2(11.8, 0.0), vec2(15.9, 12.5), 3.56, 0.24));
	hairline = min(hairline, oval(q - vec2(10.4, 6.0), vec2(4.29, 8.15)));
	lay(c, hair * 0.86, hairline, aa);
	float shoulder = pk_rect(p - vec2(0.0, 38.0), vec2(25.0, 22.5), 15.7);
	shoulder = min(shoulder, oval(p - vec2(0.0, 57.0), vec2(25.9, 30.2)));
	float rib = 0.97 + 0.03 * cos(q.x * 2.86 + 0.041 * q.y);
	lay(c, pullover * rib * mix(1.19, 0.82, smoothstep(-11.0, 14.0, p.x)), shoulder, aa);
	float collar = oval(p - vec2(0.0, 15.38), vec2(8.39, 5.8));
	lay(c, pullover * 0.72, collar, aa);
	lay(c, skin * vec3(0.92, 0.77, 0.73), pk_rect(p - vec2(0.0, 12.0), vec2(5.84, 7.4), 4.3), aa);
	lay(c, mix(skin, blush, 0.51), oval(q - vec2(12.8, 1.41), vec2(2.28, 3.54)), aa);
	float cheek = oval(p + vec2(0.0, 0.69), vec2(12.87, 14.88));
	vec3 tone = skin * mix(1.04, 0.92, smoothstep(-6.5, 12.0, p.x));
	tone = mix(tone, blush, 0.55 * (1.0 - smoothstep(0.19, 4.34, length(q - vec2(8.17, 4.34)))));
	lay(c, tone, cheek, aa);
	// Asymmetric locks framing the brow.
	float locks = oval(tilt(p + vec2(6.74, 10.86), -0.58), vec2(9.5, 4.22));
	locks = min(locks, stroke(p, vec2(2.26, -12.8), vec2(12.9, -3.6), 5.36, 0.66));
	locks = min(locks, stroke(p, vec2(-1.94, -13.5), vec2(-4.4, -6.44), 3.74, 0.22));
	locks = min(locks, stroke(p, vec2(-4.1, -15.2), vec2(-13.8, -17.2), 2.85, 0.17));
	if (!robin) locks = min(locks, oval(tilt(p - vec2(6.6, -11.3), 0.59), vec2(10.74, 4.57)));
	lay(c, hair, locks, aa);
	lay(c, hair * 1.51, stroke(p, vec2(-8.3, -11.15), vec2(-3.0, -14.0), 0.61, 0.06), aa);
	vec2 eye = q - vec2(5.74, 0.24);
	float brow = max(abs(eye.y + 5.34 - 0.14 * eye.x * eye.x) - 0.49, abs(eye.x) - 2.68);
	lay(c, hair, brow, aa);
	if (laugh || hug) {
		float lid = max(abs(eye.y - (laugh ? -0.66 : 0.78) * (1.0 - 0.15 * eye.x * eye.x)) - 0.46, abs(eye.x) - 2.8);
		lay(c, INK, lid, aa);
	} else {
		lay(c, INK, oval(eye, vec2(1.09, 1.74)), aa);
		lay(c, CREAM, length(eye + vec2(0.24, 0.71)) - 0.42, aa);
	}
	if (robin) {
		float rim = length(eye) - 4.56;
		c = mix(c, vec3(0.70, 0.869, 0.895), 0.09 * pk_ink(rim, aa));
		float temples = pk_line(q, vec2(10.25, -0.36), vec2(13.96, -1.53));
		float bridge = pk_line(q, vec2(0.0, -0.53), vec2(1.6, -0.28));
		lay(c, vec3(0.244, 0.139, 0.115), min(abs(rim), min(temples, bridge)) - 0.53, aa);
		lay(c, GOLD, max(abs(rim) - 0.23, length(eye + vec2(2.74, 3.52)) - 1.15), aa);
	}
	lay(c, blush, stroke(p, vec2(-0.34, 1.28), vec2(-0.74, 4.2), 0.29, 0.99), aa);
	if (aa < 0.75) {
		float fleck = min(length(q - vec2(5.7, 5.85)), length(q - vec2(8.74, 4.9)));
		lay(c, hair, min(fleck, length(q - vec2(7.7, 6.17))) - 0.27, aa);
	}
	float smile = 7.56 - 0.10 * p.x * p.x;
	if (laugh) {
		float mouth = max(oval(p - vec2(0.0, 6.49), vec2(5.98, 4.77)), smile - p.y - 0.96);
		lay(c, vec3(0.36, 0.119, 0.15), mouth, aa);
		lay(c, CREAM, max(mouth, p.y - smile - 0.57), aa);
		lay(c, blush, max(mouth, oval(p - vec2(0.71, 11.4), vec2(3.8, 1.73))), aa);
	} else {
		lay(c, vec3(0.472, 0.157, 0.166), max(abs(p.y - smile - 0.48) - 0.4, q.x - 3.56), aa);
	}
	if (snowy) {
		vec3 wool = robin ? CREAM : GOLD;
		lay(c, wool * 0.86, max(oval(p + vec2(0.0, 13.16), vec2(14.89, 11.94)), p.y + 10.3), aa);
		lay(c, wool, length(p + vec2(2.86, 25.45)) - 4.0, aa);
		lay(c, wool * (0.95 + 0.05 * cos(3.1 * p.x)), pk_rect(p + vec2(0.0, 11.7), vec2(15.6, 3.28), 2.19), aa);
		float scarf = min(oval(p - vec2(0.0, 18.35), vec2(14.32, 5.2)),
				pk_rect(tilt(p - vec2(4.6, 28.78), -0.21), vec2(4.59, 12.1), 1.25));
		lay(c, wool * (0.95 - 0.19 * step(4.65, mod(p.y + 0.2 * p.x, 6.1))), scarf, aa);
	}
	return c;
}

// Smokey. The first-day picture has larger, rounder pupils and no collar.
// The cat in the snow is watching the bird. In Robin's arms both are asleep.
vec3 smokey(vec3 c, vec2 p, float aa) {
	bool kitten = picture_id == 7;
	bool nap = picture_id == 4;
	bool snow = picture_id == 5;
	vec3 coat = vec3(0.426, 0.492, 0.591);
	vec3 bib = vec3(0.876, 0.876, 0.823);
	vec3 tabby = vec3(0.215, 0.266, 0.342);
	vec3 nose = vec3(0.855, 0.456, 0.424);
	if (!kitten) {
		vec2 t = p - vec2(0.0, 20.0);
		// The visible bend and raised tip are outside the body silhouette.
		vec2 bend = vec2(-t.x - 16.0, t.y - 6.9);
		float tail = min(max(abs(length(bend) - 7.0) - 3.7, -bend.y), min(
				pk_line(t, vec2(-23.0, 6.9), vec2(-23.0, nap ? 3.0 : -6.8)) - 3.7,
				pk_line(t, vec2(-16.0, 13.9), vec2(-8.0, 13.9)) - 3.69));
		vec3 tail_ink = mix(coat, tabby, 0.72 * step(4.1, mod(t.y + 0.2 * t.x, 7.0)));
		lay(c, tail_ink, tail, aa);
		lay(c, coat * 0.88, oval(t, vec2(14.6, 17.45)), aa);
		lay(c, bib * 0.94, oval(t - vec2(0.0, 3.0), vec2(8.92, 12.6)), aa);
		lay(c, vec3(0.669, 0.139, 0.141), pk_rect(t + vec2(0.0, 9.41), vec2(12.7, 2.64), 2.3), aa);
		lay(c, GOLD, length(t + vec2(0.0, 6.41)) - 2.43, aa);
		lay(c, INK, length(t + vec2(0.0, 5.26)) - 0.54, aa);
	}
	vec2 q = vec2(abs(p.x), p.y);
	vec3 velvet = coat * mix(1.22, 0.89, smoothstep(-13.5, 11.5, p.x));
	float ear = max(max(0.93 * (14.0 - q.x) - p.y - 17.82, q.x - 14.1 - 0.12 * (p.y + 17.82)), p.y + 2.4);
	lay(c, velvet, ear - 0.51, aa);
	lay(c, nose, max(ear + 1.77, p.y + 5.93), aa);
	float face = oval(p, vec2(16.0, 12.0));
	face = min(face, oval(q - vec2(7.8, 3.86), vec2(8.36, 6.35)));
	lay(c, velvet, face, aa);
	float markings = stroke(q, vec2(0.0, -12.0), vec2(0.0, -6.2), 1.25, 0.15);
	markings = min(markings, stroke(q, vec2(6.0, -11.0), vec2(3.54, -6.38), 1.32, 0.15));
	markings = min(markings, stroke(q, vec2(16.0, 0.12), vec2(11.53, 1.46), 1.1, 0.14));
	markings = min(markings, stroke(q, vec2(16.0, 3.78), vec2(12.37, 4.33), 0.87, 0.13));
	lay(c, tabby, max(markings, face), aa);
	vec2 eye = q - vec2(6.41, -0.81);
	if (nap) {
		lay(c, INK, max(abs(eye.y - 0.73 + 0.14 * eye.x * eye.x) - 0.48, abs(eye.x) - 3.65), aa);
	} else {
		float iris = length(eye) - (kitten ? 4.14 : 3.66);
		lay(c, INK, iris - 0.51, aa);
		lay(c, mix(vec3(0.51, 0.618, 0.364), GOLD, smoothstep(-2.71, 3.3, eye.y)), iris, aa);
		vec2 pupil = vec2(sign(p.x) * eye.x, eye.y);
		pupil -= snow ? vec2(1.0, -0.84) : vec2(-0.25, -0.08);
		lay(c, INK * 0.67, oval(pupil, vec2(kitten ? 3.11 : 1.79, kitten ? 3.6 : 2.96)), aa);
		lay(c, CREAM, length(pupil + vec2(0.93, 1.39)) - 0.92, aa);
	}
	float muzzle = min(oval(q - vec2(2.93, 5.24), vec2(4.75, 3.54)), oval(p - vec2(0.0, 7.2), vec2(3.19, 2.6)));
	lay(c, bib, muzzle, aa);
	lay(c, INK, min(pk_line(q, vec2(0.0, 3.71), vec2(0.0, 6.02)), pk_line(q, vec2(0.0, 6.02), vec2(2.18, 7.13))) - 0.23, aa);
	lay(c, nose, max(abs(p.x) + 0.85 * (p.y - 3.05) - 1.52, abs(p.y - 3.35) - 1.14), aa);
	if (aa < 0.97) {
		float whiskers = stroke(q, vec2(5.1, 4.34), vec2(20.32, 2.2), 0.22, 0.12);
		whiskers = min(whiskers, stroke(q, vec2(5.2, 5.45), vec2(20.9, 6.4), 0.23, 0.12));
		whiskers = min(whiskers, stroke(q, vec2(4.48, 6.42), vec2(17.6, 10.0), 0.22, 0.09));
		lay(c, CREAM, whiskers, aa);
		lay(c, tabby, min(length(q - vec2(3.97, 4.5)), length(q - vec2(5.14, 5.68))) - 0.25, aa);
	}
	return c;
}

vec3 indoors(vec2 p, float aa) {
	if (picture_id == 2) {
		vec3 c = mix(vec3(0.21, 0.246, 0.36), vec3(0.914, 0.399, 0.269), smoothstep(0.0, 64.0, p.y));
		float cord = p.y - 16.2 + 0.0091 * p.x * p.x;
		lay(c, INK, abs(cord) - 0.33, aa);
		vec2 lamp = vec2(mod(p.x + 5.54, 11.0) - 5.5, cord - 2.1);
		float bulb = length(lamp);
		c = mix(c, GOLD, 0.48 * (1.0 - smoothstep(1.0, 6.58, bulb)));
		lay(c, CREAM, bulb - 1.66, aa);
		return c;
	}
	vec3 c = mix(vec3(0.997, 0.778, 0.493), vec3(0.777, 0.419, 0.257), p.y / 98.0);
	if (picture_id == 7) {
		c = mix(vec3(0.194, 0.409, 0.434), vec3(0.474, 0.693, 0.611), p.y / 91.0);
		vec2 dot_pos = mod(p + vec2(5.8 * floor(p.y / 12.0), 0.0), 12.0) - 6.0;
		lay(c, c * 1.16, length(dot_pos) - 1.28, aa);
		lay(c, vec3(0.44, 0.233, 0.151), pk_rect(p - vec2(0.0, 68.0), vec2(31.0, 24.0), 1.38), aa);
	} else {
		vec2 win = p - vec2(14.0, 18.0);
		float daylight = max(pk_rect(win, vec2(17.2, 25.7), 1.63), 0.98 - min(abs(win.x), abs(win.y)));
		lay(c, CREAM, daylight, aa);
		// A climbing stem of round, sunlit leaves edging the window.
		vec2 leaf = vec2(p.x + 26.5 - 0.057 * p.y, p.y);
		lay(c, SPRUCE, abs(leaf.x - 0.74 * sin(leaf.y * 0.32)) - 0.45, aa);
		leaf.y = mod(leaf.y - 5.7 * step(0.0, leaf.x), 11.5) - 5.75;
		leaf.x = abs(leaf.x);
		lay(c, vec3(0.172, 0.389, 0.299), oval(tilt(leaf - vec2(3.59, -0.61), -0.68), vec2(4.81, 2.04)), aa);
		if (picture_id == 1) {
			vec2 check = vec2(p.x + 0.42 * p.y, p.y * 1.78);
			float plaid = step(5.5, mod(check.x, 12.0)) + step(5.5, mod(check.y, 12.0));
			lay(c, mix(POPPY, CREAM, 0.36 * plaid), 64.0 - p.y, aa);
		}
	}
	return c;
}

vec3 photograph(vec2 p, float aa) {
	if (picture_id == 0 || picture_id == 3 || picture_id == 6) return waterside(p, aa);
	bool snowy = picture_id == 5 || picture_id == 8;
	vec3 c;
	if (snowy) c = winter(p, aa);
	else c = indoors(p, aa);
	bool hug = picture_id == 4;
	bool kitten = picture_id == 7;
	if (picture_id == 2 || picture_id == 8 || hug) {
		// One drawing pass for Robin alone, two for the pair.
		int sitters = hug ? 1 : 2;
		for (int i = 0; i < sitters; i++) {
			bool left = i == 0;
			vec2 at = left ? vec2(-14.7, 45.5) : vec2(14.1, 41.1);
			float scale = snowy ? 0.94 : 1.013;
			if (hug) {
				at = vec2(-6.4, 29.9);
				scale = 1.19;
			}
			vec2 pose = tilt(p - at, left ? 0.205 : -0.215) / scale;
			c = portrait(c, pose, aa / scale, left);
		}
	}
	if (picture_id == 1 || hug || picture_id == 5 || kitten) {
		vec2 at = kitten ? vec2(0.0, 43.8) : (hug ? vec2(7.8, 56.8) : (snowy ? vec2(-4.0, 44.2) : vec2(4.1, 41.0)));
		float scale = kitten ? 1.56 : (hug ? 0.858 : (snowy ? 1.04 : 1.17));
		float turn = hug ? -0.19 : (snowy ? -0.13 : (kitten ? -0.075 : 0.063));
		if (!kitten && !hug) {
			vec2 shadow = p - vec2(at.x - 2.0, at.y + 35.9 * scale);
			lay(c, c * 0.665, oval(shadow, vec2(22.6, 3.92)), aa);
		}
		c = smokey(c, tilt(p - at, turn) / scale, aa / scale);
		vec2 paws = vec2(abs(p.x - at.x), p.y);
		if (kitten) {
			lay(c, vec3(0.811, 0.542, 0.321), 60.4 - p.y, aa);
			lay(c, vec3(0.698, 0.411, 0.233), max(60.4 - p.y, abs(p.x) - 4.29), aa);
			lay(c, vec3(0.608, 0.32, 0.22), abs(p.y - 62.77) - 0.52, aa);
			// A pencilled heart on the box.
			vec2 mark = vec2(abs(p.x + 16.0), p.y - 78.0);
			float heart = min(length(mark - vec2(2.6, -1.4)) - 3.66, max(mark.x + 0.82 * mark.y - 5.54, -mark.y));
			lay(c, POPPY, heart, aa);
		} else if (hug) {
			vec2 arm = tilt(p - vec2(-3.6, 79.3), -0.19);
			lay(c, vec3(0.693, 0.251, 0.153), pk_rect(arm + vec2(13.4, 0.0), vec2(24.6, 6.27), 5.02), aa);
			lay(c, vec3(0.946, 0.687, 0.53), oval(arm - vec2(15.2, 0.4), vec2(9.96, 4.12)), aa);
			lay(c, vec3(0.948, 0.702, 0.552), stroke(arm, vec2(13.0, 0.0), vec2(19.8, -4.6), 3.7, 1.7), aa);
		}
		float feet = kitten ? 60.8 : (hug ? 73.5 : (snowy ? 80.6 : 82.1));
		vec2 paw = vec2(paws.x - 7.74 * scale, paws.y - feet) / scale;
		if (!hug && !kitten) {
			lay(c, vec3(0.491, 0.553, 0.633), stroke(paw, vec2(0.0, -0.4), vec2(-0.47, -12.0), 3.57, 3.32), aa / scale);
		}
		lay(c, FROST, oval(paw, vec2(4.57, 3.22)), aa / scale);
		lay(c, vec3(0.597, 0.639, 0.713), stroke(vec2(abs(paw.x), paw.y), vec2(1.34, 2.89), vec2(1.14, 0.31), 0.26, 0.02), aa / scale);
		if (picture_id == 1) {
			vec2 ball = p - vec2(-21.0, 80.69);
			float yarn = length(ball);
			lay(c, vec3(0.577, 0.132, 0.153), max(abs(ball.y - 5.0 - 1.45 * sin(ball.x * 0.41)) - 0.62, -ball.x), aa);
			lay(c, POPPY, yarn - 7.23, aa);
			float twist = abs(mod(ball.x + 0.87 * ball.y + 0.075 * ball.y * ball.y, 2.38) - 1.19);
			lay(c, vec3(0.965, 0.502, 0.34), max(yarn - 6.94, twist - 0.35), aa);
		}
	}
	if (snowy) {
		vec2 drift = p / 7.8;
		vec2 cell = floor(drift);
		vec2 fleck = fract(drift) - 0.16 - 0.68 * vec2(grain(cell), grain(cell + 12.0));
		float radius = grain(4.2 + cell);
		float snow = pk_ink(length(fleck) * 7.8 - 0.81 * radius, aa);
		c = mix(c, CREAM, snow * 0.81);
	}
	return c;
}

// Little captions in brown pencil. Vary the slant and baseline across a word.
float pencil(vec2 p, float aa) {
	int n = 8;
	ivec4 a, b, d = ivec4(0);
	if (picture_id == 0) { a = ivec4(15,6,6,0); b = ivec4(4,21,20,25); } // OFF DUTY
	else if (picture_id == 1) { n = 10; a = ivec4(25,15,21,14); b = ivec4(7,0,16,1); d = ivec4(23,19,0,0); } // YOUNG PAWS
	else if (picture_id == 2) { n = 6; a = ivec4(3,1,14,4); b = ivec4(9,4,0,0); } // CANDID
	else if (picture_id == 3) { n = 10; a = ivec4(19,5,1,0); b = ivec4(2,18,5,5); d = ivec4(26,5,0,0); } // SEA BREEZE
	else if (picture_id == 4) { n = 6; a = ivec4(21,19,0,20); b = ivec4(23,15,0,0); } // US TWO
	else if (picture_id == 5) { n = 10; a = ivec4(6,9,18,19); b = ivec4(20,0,19,14); d = ivec4(15,23,0,0); } // FIRST SNOW
	else if (picture_id == 6) { n = 9; a = ivec4(12,1,11,5); b = ivec4(0,4,1,25); d = ivec4(19,0,0,0); } // LAKE DAYS
	else if (picture_id == 7) { n = 7; a = ivec4(4,1,25,0); b = ivec4(15,14,5,0); } // DAY ONE
	else { n = 11; a = ivec4(23,9,14,20); b = ivec4(5,18,0,23); d = ivec4(1,12,11,0); } // WINTER WALK
	p.y += 0.22 * sin(0.62 * p.x + float(picture_id)) + 0.014 * p.x;
	p.x += 0.22 * p.y;
	return pk_type(p, 0.811, aa, n, a, b, d);
}

void fragment() {
	vec2 p = UV * vec2(72.0, 100.0) - vec2(36.0, 0.0);
	float aa = max(0.056, 0.46 * length(fwidth(p)));
	float detail = 1.0 - smoothstep(0.17, 0.63, aa);
	float speck = (grain(floor(p * vec2(5.67, 6.03))) - 0.5) * detail;
	float aperture = pk_rect(p - vec2(0.0, 46.9), vec2(33.0, 43.9), 0.94);
	vec3 c = vec3(0.963, 0.912, 0.807);
	if (aperture < aa) {
		vec3 dye;
		if (aa < 4.1) {
			dye = photograph(p + vec2(speck, -speck) * 0.24, aa);
		} else {
			dye = mix(vec3(0.373, 0.501, 0.56), vec3(0.68, 0.477, 0.321), p.y / 100.0);
		}
		vec2 lens = (p - vec2(0.0, 46.9)) / vec2(33.0, 43.9);
		dye *= 1.043 - 0.098 * dot(lens, lens);
		dye = mix(dye, vec3(0.955, 0.765, 0.583), 0.034);
		dye *= 1.0 - 0.15 * smoothstep(-0.74, 0.0, aperture);
		lay(c, dye, aperture, aa);
	}
	if (p.y > 91.0 && aa < 1.3) {
		c = mix(c, vec3(0.358, 0.251, 0.202), pencil(p - vec2(0.0, 94.8), aa));
	}
	c = clamp(c + 0.068 * speck, vec3(0.0), vec3(1.0));
	ALBEDO = 0.91 * mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
	ROUGHNESS = 0.71;
	SPECULAR = 0.23;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		vec4 irr, rad;
		gi_all(wp, wn, wn, wv, ROUGHNESS, irr, rad);
		IRRADIANCE = irr;
		RADIANCE = rad;
	}
}
