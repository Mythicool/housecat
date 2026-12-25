shader_type sky;
#include "res://shaders/house/web_color.gdshaderinc"
// The sky over a cold December day: clear, pale near the horizon, thin clouds, stars and the moon at night.
// sky_up and sky_side are the same colours that light the rooms (HouseLight.SKY), so what one sees and what comes in fit together.
global uniform vec3 sky_up;
global uniform vec3 sky_side;
global uniform vec3 sky_down;
global uniform float game_time;
uniform vec3 sun = vec3(0.0, 0.3, 1.0);
uniform vec3 sun_light = vec3(1.0);        // linear colour times energy
uniform vec3 moon = vec3(0.0, 0.7, 0.7);
uniform float dark = 0.0;                  // 1 at night
uniform float clouds = 0.35;               // share of the sky that is covered

float hash(vec2 p) { uvec2 q = uvec2(ivec2(p) + 65536); uint n = q.x * 1597334677u ^ q.y * 3812015801u; n = n * 1664525u + 1013904223u; n ^= n >> 16u; n *= 1664525u; return float(n ^ (n >> 15u)) / 4294967295.0; }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { s += a * noise(p); p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 11.3; a *= 0.5; } return s; }

void sky() {
	vec3 d = EYEDIR;
	float up = max(d.y, 0.0);
	vec3 c = mix(sky_side, sky_up, pow(clamp(up * 1.5, 0.0, 1.0), 0.62));
	float day = 1.0 - smoothstep(0.0, 0.6, dark);
	c = max(mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, 1.0 + 0.55 * day * (1.0 - clouds) * smoothstep(0.0, 0.25, up)), vec3(0.0));      // the eye sees a deeper blue than the film
	// low sun: warm on its side, pink and blue on the other
	float toward = 0.5 + 0.5 * dot(normalize(vec3(d.x, 0.0, d.z) + 1e-4), normalize(vec3(sun.x, 0.0, sun.z) + 1e-4));
	float low = 1.0 - smoothstep(0.0, 0.26, abs(sun.y));
	vec3 warm = mix(vec3(0.72, 0.84, 1.18), vec3(1.55, 1.02, 0.62), pow(toward, 2.2));
	c *= mix(vec3(1.0), warm, low * exp(-up * 2.6));
	float s = max(dot(d, sun), 0.0);
	c += sun_light * (pow(s, 1600.0) * 1.6 + pow(s, 90.0) * 0.06 + pow(s, 9.0) * 0.020);
	// thin clouds, stretched by the wind, bright where the sun is behind them
	float cl = 0.0;
	if (d.y > 0.01) {
		vec2 p = d.xz / (d.y + 0.14) * vec2(0.9, 1.7) + game_time * vec2(0.0035, 0.001);
		float n = fbm(p + 0.6 * fbm(p * 0.7 + 4.0));
		cl = smoothstep(0.72 - 0.55 * clouds, 1.02 - 0.45 * clouds, n + 0.12) * smoothstep(0.01, 0.14, d.y);
		vec3 lit = sky_side * 1.05 + sun_light * (0.11 + 0.16 * pow(s, 5.0)) * mix(1.0, 0.75, n);
		lit = mix(lit, sky_up * mix(1.05, 0.80, n), smoothstep(0.6, 1.0, clouds));
		c = mix(c, lit, cl * 0.80);
	}
	if (dark > 0.3) {
		float n = smoothstep(0.3, 1.0, dark);
		c += vec3(0.030, 0.021, 0.013) * exp(-up * 8.0) * n;              // the town behind the trees
		vec2 g = d.xz / (d.y + 1.0) * 230.0;
		vec2 cell = floor(g);
		float h = hash(cell);
		vec2 at = vec2(hash(cell + 17.0), hash(cell + 41.0)) * 0.5 + 0.25;
		float st = step(0.988, h) * smoothstep(0.34, 0.05, length(fract(g) - at)) * pow(hash(cell + 5.0), 3.0);
		c += mix(vec3(0.75, 0.84, 1.0), vec3(1.0, 0.90, 0.78), hash(cell + 9.0)) * st * 0.9 * smoothstep(0.05, 0.4, d.y) * (1.0 - cl) * n;
		float md = dot(d, moon);
		vec3 side = normalize(cross(moon, vec3(0.0, 1.0, 0.0)));
		vec2 on = vec2(dot(d, side), dot(d, cross(side, moon))) * 110.0;
		float seas = 0.62 + 0.38 * smoothstep(0.30, 0.62, fbm(on * 1.3 + 5.0));
		c += vec3(0.86, 0.92, 1.0) * (smoothstep(0.999955, 0.999964, md) * 1.6 * seas + pow(max(md, 0.0), 2500.0) * 0.09 + pow(max(md, 0.0), 160.0) * 0.016) * n * (1.0 - 0.7 * cl);
	}
	COLOR = web_srgb(mix(c, sky_down * 0.8, smoothstep(0.0, -0.02, d.y)));
}
