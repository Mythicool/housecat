shader_type spatial;
// The body of a heap of soil, flour or rice: small bits next to each other, each with its own shade and slope. It rises while it is poured.
render_mode unshaded;
#include "res://shaders/house/gi.gdshaderinc"
uniform vec3 dark : source_color = vec3(0.2);
uniform vec3 light : source_color = vec3(0.4);
uniform float grain = 0.004;        // size of one bit, metres
uniform float rough = 0.9;
uniform float bump = 0.7;           // 0 = a smooth powder, 0.7 = coarse bits with dark gaps
uniform float born = 0.0;
uniform float pour = 0.5;
global uniform float game_time;
varying vec3 at;

vec3 hash3(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

void vertex() {
	at = VERTEX;
	float up = smoothstep(0.0, 1.0, (game_time - born - 0.15) / (pour + 0.35));
	VERTEX = vec3(VERTEX.x * mix(0.3, 1.0, up), VERTEX.y * up - 0.002 * (1.0 - up), VERTEX.z * mix(0.3, 1.0, up));
}

void fragment() {
	// the nearest bit and its middle
	vec3 p = at / (grain * 1.15);
	vec3 c = floor(p);
	float best = 9.0, second = 9.0;
	vec3 to = vec3(0.0), id = vec3(0.0);
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 n = c + vec3(float(x), float(y), float(z));
		vec3 d = n + hash3(n) - p;
		float l = dot(d, d);
		if (l < best) { second = best; best = l; to = d; id = n; }
		else if (l < second) second = l;
	}
	float far = smoothstep(0.35, 1.6, length(VERTEX));          // from far away the bits flow together
	vec3 h = hash3(id + 7.3);
	float gap = smoothstep(0.0, 0.35, sqrt(second) - sqrt(best));
	ALBEDO = mix(web_lin3(dark), web_lin3(light), mix(h.x, 0.5, far)) * mix(mix(1.0 - 0.75 * bump, 1.0, gap), 1.0 - 0.2 * bump, far);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wn = normalize(wn - to * bump * (1.0 - far) + (h - 0.5) * 0.6 * bump * (1.0 - far));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		IRRADIANCE = vec4(gi_light(wp, wn) * gi_shade(wp, wn), 1.0);
	}
	WEB_LIGHT
}
