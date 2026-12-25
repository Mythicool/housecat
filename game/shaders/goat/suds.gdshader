shader_type spatial;
// Soap suds on the floor: small domes of bubbles, white in the light, with a hint of colour at the edge. INSTANCE_CUSTOM: r born (game_time within its minute, because these numbers are short), g how long, b a number of its own.
render_mode cull_back, diffuse_burley, shadows_disabled;
#include "res://shaders/house/gi.gdshaderinc"
global uniform float game_time;
varying float own;
varying float age;

void vertex() {
	own = INSTANCE_CUSTOM.b;
	age = mod(mod(game_time, 60.0) - INSTANCE_CUSTOM.r + 60.0, 60.0) / max(INSTANCE_CUSTOM.g, 0.01);
	float big = smoothstep(0.0, 0.05, age) * (1.0 - smoothstep(0.45 + 0.4 * own, 1.0, age));          // it swells at once and pops one bubble after the other
	VERTEX *= age < 1.0 ? big : 0.0;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 2.5);
	vec3 oil = 0.5 + 0.5 * cos(6.28 * (rim * 1.4 + own + vec3(0.0, 0.33, 0.67)));
	ALBEDO = mix(vec3(0.93, 0.95, 0.96), oil, rim * 0.28);
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
	if (gi_on > 0.5) {
		vec3 l = gi_light((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, vec3(0.0, 1.0, 0.0));
		IRRADIANCE = vec4(l, 1.0);
		RADIANCE = vec4(l, 1.0);
	}
}
