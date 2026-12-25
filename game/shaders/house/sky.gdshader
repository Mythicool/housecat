shader_type sky;
// The sky over a cold December day: clear, pale near the horizon, thin clouds, stars and the moon at night.
// sky_up and sky_side are the same colours that light the rooms (HouseLight.SKY), so what one sees and what comes in fit together.
global uniform vec3 sky_up;
global uniform vec3 sky_side;
global uniform vec3 sky_down;
uniform vec3 sun = vec3(0.0, 0.3, 1.0);
uniform vec3 sun_light = vec3(1.0);        // above the passing clouds, linear
uniform vec3 moon = vec3(0.0, 0.7, 0.7);
uniform float dark = 0.0;                  // 1 at night
uniform sampler2D cloud_map : repeat_enable, filter_linear_mipmap;
uniform vec4 cloud_geometry;              // projection scale, horizon offset, shear
uniform vec4 drift;                       // offset of each cloud layer
uniform vec4 cloud_band;                  // density thresholds, detail weight, overcast

#include "res://shaders/house/clouds.gdshaderinc"

float hash(vec2 p) { uvec2 q = uvec2(ivec2(p) + 65536); uint n = q.x * 1597334677u ^ q.y * 3812015801u; n = n * 1664525u + 1013904223u; n ^= n >> 16u; n *= 1664525u; return float(n ^ (n >> 15u)) / 4294967295.0; }

void sky() {
	vec3 d = EYEDIR;
	float up = max(d.y, 0.0);
	vec3 c = mix(sky_side, sky_up, pow(clamp(up * 1.5, 0.0, 1.0), 0.62));
	float day = 1.0 - smoothstep(0.0, 0.6, dark);
	c = max(mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, 1.0 + 0.38 * day * (1.0 - cloud_band.w) * smoothstep(0.0, 0.25, up)), vec3(0.0));
	// low sun: warm on its side, pink and blue on the other
	// Opposite the sun, rounding can take the dot below -1. A negative
	// base in pow() blooms into a bright streak across the night sky.
	float toward = clamp(0.5 + 0.5 * dot(normalize(d.xz + 1e-4), normalize(sun.xz + 1e-4)), 0.0, 1.0);
	float low = 1.0 - smoothstep(0.0, 0.26, abs(sun.y));
	vec3 warm = mix(vec3(0.72, 0.84, 1.18), vec3(1.55, 1.02, 0.62), pow(toward, 2.2));
	c *= mix(vec3(1.0), warm, low * exp(-up * 2.6));
	float s = clamp(dot(d, sun), 0.0, 1.0);
	float through;
	c = cloud_light(c, d, mix(moon, sun, day), 0.0, through);
	c += sun_light * (pow(s, 1600.0) * 1.6 * through * through + (pow(s, 90.0) * 0.06 + pow(s, 9.0) * 0.020) * through);
	if (dark > 0.3 && d.y > -0.02) {
		float md = clamp(dot(d, moon), 0.0, 1.0);
		float n = smoothstep(0.3, 1.0, dark);
		c += vec3(0.030, 0.021, 0.013) * exp(-up * 8.0) * n;              // the town behind the trees
		vec2 g = d.xz / (d.y + 1.0) * 230.0;
		vec2 cell = floor(g);
		float h = hash(cell);
		vec2 at = vec2(hash(cell + 17.0), hash(cell + 41.0)) * 0.5 + 0.25;
		float st = step(0.988, h) * (1.0 - smoothstep(0.05, 0.34, length(fract(g) - at))) * pow(hash(cell + 5.0), 3.0);
		c += mix(vec3(0.75, 0.84, 1.0), vec3(1.0, 0.90, 0.78), hash(cell + 9.0)) * st * 0.9 * smoothstep(0.05, 0.4, d.y) * through * n;
		vec3 side = normalize(cross(moon, vec3(0.0, 1.0, 0.0)));
		vec2 on = vec2(dot(d, side), dot(d, cross(side, moon))) * 110.0;
		float seas = 0.62 + 0.38 * smoothstep(0.30, 0.62, textureLod(cloud_map, on * 0.19, 0.0).r);
		c += vec3(0.86, 0.92, 1.0) * (smoothstep(0.999955, 0.999964, md) * 1.6 * seas + pow(md, 2500.0) * 0.09 + pow(md, 160.0) * 0.016) * n * through;
	}
	COLOR = mix(sky_down * 0.8, c, smoothstep(-0.02, 0.0, d.y));
}
