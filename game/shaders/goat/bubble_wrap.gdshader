shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, cull_disabled;
#include "res://shaders/house/gi.gdshaderinc"
// Plastic film with 6 x 8 bubbles. UV2.x: number of the bubble, -1 = the film between them. UV2.y: 0 at its foot .. 1 at its top. Burst ones are flat and wrinkled.
uniform int low = 0;                  // bubbles 0 .. 23, a bit for each that has burst
uniform int high = 0;                 // 24 .. 47
uniform float open : hint_range(0.0, 1.0) = 1.0;       // 0 = still rolled up .. 1
varying float burst;
varying float up;
varying vec2 place;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	int i = int(round(UV2.x));
	burst = 0.0;
	if (i >= 0) burst = float((i < 24 ? low >> i : high >> (i - 24)) & 1);
	up = UV2.y;
	place = VERTEX.xz;
	if (burst > 0.5) {
		float w = sin(VERTEX.x * 310.0 + float(i) * 2.3) * sin(VERTEX.z * 270.0 + float(i) * 5.1);
		VERTEX.y = 0.0016 + 0.0022 * up * (0.5 + 0.5 * w);
		NORMAL = normalize(vec3(0.35 * w * up, 1.0, 0.35 * cos(VERTEX.x * 290.0 + float(i)) * up));
	}
	float z = VERTEX.z + 0.4;             // the far end is still a roll
	float edge = open * 0.8;
	if (open < 1.0 && z > edge) {
		float a = (z - edge) / 0.045;
		float r = 0.045 + 0.006 * a / 6.28;
		VERTEX = vec3(VERTEX.x, r - (r - VERTEX.y) * cos(a), edge - 0.4 + (r - VERTEX.y) * sin(a));
	}
}

void fragment() {
	float f = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	float film = step(up, 0.001);
	float ring = smoothstep(0.0, 0.10, up) * (1.0 - smoothstep(0.10, 0.42, up)) * (1.0 - burst);
	ALBEDO = mix(vec3(0.82, 0.89, 0.92), vec3(0.95), f);
	ALPHA = clamp(mix(0.13 + 0.50 * f + 0.20 * ring, 0.10 + 0.25 * f, max(film, burst * 0.7)), 0.0, 0.85);
	ROUGHNESS = mix(0.07, 0.30, max(burst, film * 0.5));
	SPECULAR = 0.75;
	METALLIC = 0.0;
	WEB_LIGHT
}
