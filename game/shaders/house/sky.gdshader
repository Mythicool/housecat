shader_type sky;
// The sky over a cold December day: clear, pale near the horizon, thin clouds. The colours follow the height of the sun.
uniform vec3 sun = vec3(0.0, 0.3, 1.0);
uniform vec3 sun_light = vec3(1.0);
uniform vec3 moon = vec3(0.0, 0.7, 0.7);
uniform float dark = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { s += a * noise(p); p = p * 2.07 + 11.3; a *= 0.5; } return s; }

void sky() {
	vec3 d = EYEDIR;
	float up = max(d.y, 0.0);
	float e = clamp(sun.y / 0.37, 0.0, 1.0);                           // 1 at noon
	float glow_h = 1.0 - smoothstep(0.0, 0.30, abs(sun.y));             // near sunrise and sunset
	vec3 zen = mix(vec3(0.16, 0.24, 0.46), vec3(0.20, 0.38, 0.74), e);
	vec3 hor = mix(vec3(0.80, 0.62, 0.52), vec3(0.72, 0.84, 1.00), smoothstep(0.0, 0.7, e));
	float toward = max(dot(normalize(vec3(d.x, 0.0, d.z) + 1e-4), normalize(vec3(sun.x, 0.0, sun.z) + 1e-4)), 0.0);
	hor = mix(hor, vec3(1.35, 0.62, 0.25), glow_h * pow(toward, 3.0) * 0.9);
	hor = mix(hor, vec3(0.46, 0.44, 0.60), glow_h * (1.0 - toward) * 0.6);
	vec3 c = mix(hor, zen, pow(smoothstep(0.0, 0.75, up), 0.55));
	float s = max(dot(d, sun), 0.0);
	c += sun_light * (pow(s, 900.0) * 1.2 + pow(s, 60.0) * 0.28 + pow(s, 8.0) * 0.14) * smoothstep(-0.08, 0.05, sun.y);
	float cl = 0.0;
	if (d.y > 0.01) {
		vec2 p = d.xz / (d.y + 0.16);
		cl = smoothstep(0.48, 0.86, fbm(p * vec2(1.3, 2.4) + 3.0)) * smoothstep(0.01, 0.16, d.y);
		vec3 lit = mix(vec3(0.95, 0.94, 0.96), sun_light * 1.25, 0.25 + 0.5 * glow_h) * (0.65 + 0.45 * e);
		c = mix(c, lit, cl * 0.62);
	}
	vec3 n = mix(vec3(0.020, 0.028, 0.050), vec3(0.006, 0.010, 0.024), smoothstep(0.0, 0.5, up));
	n += vec3(0.045, 0.030, 0.018) * exp(-up * 9.0);                    // the town behind the trees
	if (d.y > 0.0) {
		vec2 g = d.xz / (d.y + 1.0) * 160.0;
		float st = step(0.985, hash(floor(g))) * smoothstep(0.45, 0.0, length(fract(g) - 0.5));
		n += vec3(0.75, 0.82, 1.0) * st * 0.5 * hash(floor(g) + 5.0) * smoothstep(0.02, 0.3, d.y) * (1.0 - cl);
	}
	float md = dot(d, moon);
	float disc = smoothstep(0.99985, 0.99990, md);
	n += vec3(0.80, 0.88, 1.0) * (disc * 3.0 * (0.75 + 0.25 * noise(d.xy * 180.0)) + pow(max(md, 0.0), 900.0) * 0.10 + pow(max(md, 0.0), 40.0) * 0.02);
	n = mix(n, vec3(0.055, 0.065, 0.090), cl * 0.45);
	c = mix(c * (1.0 - smoothstep(0.0, 0.8, dark)), n, smoothstep(0.35, 1.0, dark));
	// under the horizon: snow
	vec3 ground = mix(vec3(0.62, 0.66, 0.74) * (0.35 + 0.9 * e), vec3(0.010, 0.013, 0.022), dark);
	COLOR = mix(c, ground, smoothstep(0.0, -0.02, d.y));
}
