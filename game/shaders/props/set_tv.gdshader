shader_type spatial;
// The television: birds at a feeder in the snow, made for cats. on: 0 dark .. 1. scare: 1 = a paw has just hit the glass, the birds are up and away and come back one by one.
render_mode unshaded;
#include "res://shaders/house/gi.gdshaderinc"
global uniform float game_time;
uniform float on = 0.0;
uniform float scared = -100.0;      // game_time of the last paw
uniform float bright = 0.42;
// the other channel: a film of a pet camera (src/goat/replay), ten pictures side by side
uniform float films = 0.0;
uniform sampler2D film : source_color, filter_linear;
uniform vec2 grid = vec2(5.0, 2.0);
uniform int picture = 0;
uniform float hiss = 0.0;           // snow between two films
uniform float zoom = 1.0;
uniform vec2 middle = vec2(0.5);    // where the hero is: that place comes nearer

float hash(float p) { return fract(sin(p * 127.1 + 0.7) * 43758.5453); }
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y); }
float oval(vec2 p, vec2 c, vec2 r, float turn) { p -= c; float s = sin(turn), k = cos(turn); p = vec2(k * p.x + s * p.y, k * p.y - s * p.x); return (length(p / r) - 1.0) * min(r.x, r.y); }
float cut(float d) { return smoothstep(0.0025, -0.0025, d); }

vec3 bird(vec3 c, vec2 p, float id, float t) {
	float gone = t - scared - hash(id + 9.0) * 0.25;                // seconds since the fright
	float away = scared < 0.0 ? 0.0 : clamp(gone * 2.2, 0.0, 1.0) * (1.0 - smoothstep(3.0 + id * 1.7, 4.0 + id * 1.7, gone));
	float beat = floor(t * (0.8 + 0.3 * hash(id)) + id * 3.0);
	float phase = fract(t * (0.8 + 0.3 * hash(id)) + id * 3.0);
	float place = mix(hash(beat + id * 17.0), hash(beat + 1.0 + id * 17.0), smoothstep(0.82, 1.0, phase));
	float hop = sin(smoothstep(0.82, 1.0, phase) * 3.1416) * 0.035;
	vec2 at = vec2(-0.30 + 0.27 * id + place * 0.16, -0.118 + hop) + away * vec2(0.9 * (hash(id + 2.0) - 0.4), 0.75);
	float side = hash(beat + id) > 0.5 ? 1.0 : -1.0;
	vec2 q = (p - at) * vec2(side, 1.0) / 0.92;
	float peck = away > 0.0 ? 0.0 : smoothstep(0.35, 0.45, phase) * smoothstep(0.62, 0.52, phase) * step(0.4, hash(beat * 3.0 + id));
	float flap = away > 0.0 ? sin(t * 70.0 + id) : 0.0;
	vec3 blue = vec3(0.10, 0.24, 0.46), yellow = vec3(0.95, 0.68, 0.08), white = vec3(0.95), black = vec3(0.02, 0.02, 0.04);
	if (id > 1.5) { blue = vec3(0.30, 0.17, 0.09); yellow = vec3(0.86, 0.25, 0.08); white = vec3(0.55, 0.36, 0.22); }      // one is a robin
	c = mix(c, blue * 0.8, cut(oval(q, vec2(-0.078, -0.012), vec2(0.045, 0.011), 0.35)));              // tail
	for (float l = -1.0; l < 2.0; l += 2.0) c = mix(c, black, (1.0 - away) * cut(max(abs(q.x - 0.005 - l * 0.012) - 0.0022, abs(q.y + 0.052) - 0.018)));
	c = mix(c, yellow * (0.75 + 0.35 * smoothstep(-0.04, 0.03, q.y)), cut(oval(q, vec2(0.0, 0.0), vec2(0.058, 0.043), 0.45)));
	c = mix(c, blue, cut(oval(q, vec2(-0.022, 0.012 + flap * 0.030), vec2(0.048, 0.019 + abs(flap) * 0.022), 0.45 + flap * 0.9)));
	c = mix(c, white, cut(oval(q, vec2(-0.030, 0.006 + flap * 0.030), vec2(0.026, 0.0035), 0.45 + flap * 0.9)));
	vec2 h = q - vec2(0.040, 0.048) + peck * vec2(-0.022, 0.050);
	c = mix(c, white, cut(oval(h, vec2(0.0), vec2(0.030, 0.028), 0.0)));
	c = mix(c, blue * 1.25, cut(max(oval(h, vec2(0.0), vec2(0.030, 0.028), 0.0), 0.012 - h.y)));
	c = mix(c, black, id > 1.5 ? 0.0 : cut(max(oval(h, vec2(0.0), vec2(0.030, 0.028), 0.0), abs(h.y - 0.005) - 0.0035)));
	c = mix(c, black, cut(oval(h, vec2(0.040, -0.002), vec2(0.014, 0.0055), -0.15)));
	c = mix(c, black, cut(oval(h, vec2(0.013, 0.005), vec2(0.0058, 0.0058), 0.0)));
	c = mix(c, vec3(1.0), cut(oval(h, vec2(0.0148, 0.0070), vec2(0.0018, 0.0018), 0.0)));
	return c;
}

vec3 film_birds(vec2 uv, float t) {
	vec2 p = (uv - 0.5) * vec2(1.777, -1.0);
	vec3 c = mix(vec3(0.62, 0.72, 0.84), vec3(0.93, 0.95, 0.97), smoothstep(0.45, -0.35, p.y));
	// a dim wood far behind, out of focus
	for (float i = 0.0; i < 9.0; i += 1.0) c = mix(c, vec3(0.46, 0.50, 0.56), 0.45 * smoothstep(0.050, 0.0, abs(p.x - (hash(i) - 0.5) * 2.0 - 0.05 * p.y) - 0.012 * hash(i + 5.0)));
	c = mix(c, vec3(0.88, 0.92, 0.97), smoothstep(-0.18, -0.30, p.y + 0.05 * noise(vec2(p.x * 3.0, 1.0))));
	// the feeder: roof with snow, posts, board with seeds
	vec3 wood = vec3(0.42, 0.27, 0.15) * (0.8 + 0.4 * noise(p * vec2(9.0, 120.0)));
	c = mix(c, wood * 0.8, cut(max(abs(p.x) - 0.025, abs(p.y + 0.34) - 0.17)));
	c = mix(c, wood * 0.62, cut(max(abs(abs(p.x) - 0.36) - 0.012, abs(p.y - 0.04) - 0.22)));
	float roof = max(abs(p.y - 0.28 + abs(p.x) * 0.34) - 0.018, abs(p.x) - 0.47);
	c = mix(c, wood, cut(roof));
	c = mix(c, vec3(0.97, 0.98, 1.0), cut(max(abs(p.y - 0.325 + abs(p.x) * 0.34 - 0.010 * noise(vec2(p.x * 14.0, 0.0))) - 0.030, abs(p.x) - 0.465)));
	c = mix(c, wood * 1.1, cut(max(abs(p.y + 0.195) - 0.016, abs(p.x) - 0.45)));
	c = mix(c, vec3(0.85, 0.62, 0.30) * (0.5 + noise(p * 210.0)), cut(p.y + 0.176 - 0.014 * noise(vec2(p.x * 40.0, 3.0)) - 0.004) * cut(abs(p.x) - 0.40) * step(-0.182, p.y));
	for (float i = 0.0; i < 3.0; i += 1.0) c = bird(c, p, i, t);
	// snow
	for (float i = 1.0; i < 4.0; i += 1.0) {
		vec2 g = p * (5.0 + i * 3.0) + vec2(sin(t * 0.4 + i) * 0.6, t * (0.9 + 0.3 * i));
		vec2 cell = floor(g);
		float r = 0.05 + 0.07 * hash2(cell + i);
		c = mix(c, vec3(1.0), 0.85 * smoothstep(r, r * 0.4, length(fract(g) - 0.3 - 0.4 * hash2(cell * 1.7 + i))) * step(0.55, hash2(cell + 3.0 * i)));
	}
	return c;
}

vec3 pet(vec2 uv, float t) {
	if (hiss > 0.5) {
		float n = hash2(floor(uv * vec2(192.0, 108.0)) + floor(t * 24.0) * 7.3);
		return vec3(0.62 * n * n + 0.25 * step(0.5, fract(uv.y * 1.6 + t * 2.3)));
	}
	vec2 half_ = vec2(0.5 / zoom);
	vec2 q = clamp(middle, half_, 1.0 - half_) + (uv - 0.5) / zoom;
	vec2 texel = vec2(384.0, 216.0);
	q = clamp(zoom > 1.0 ? (floor(q * texel) + 0.5 + 0.25 * (fract(q * texel) - 0.5)) / texel : q, 0.5 / texel, 1.0 - 0.5 / texel);      // near it falls apart into points
	return web_lin4(textureLod(film, (vec2(float(picture % int(grid.x)), float(picture / int(grid.x))) + q) / grid, 0.0)).rgb;
}

void fragment() {
	ALBEDO = vec3(0.010);
	ROUGHNESS = 0.18;
	SPECULAR = 0.5;
	if (on > 0.0) {
		vec3 c = films > 0.5 ? pet(UV, game_time) * 1.7 : pow(film_birds(UV, game_time), vec3(1.5));
		float open = smoothstep(0.0, 1.0, on);
		c *= step(abs(UV.y - 0.5), 0.5 * open + 0.004);             // it opens from a line in the middle
		EMISSION = c * bright * mix(3.0, 1.0, open);
	}
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, wn), 1.0);
		RADIANCE = vec4(gi_mirror(wp, reflect(normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), wn), 0.2) * 0.7, 1.0);
	}
	WEB_LIGHT
}
