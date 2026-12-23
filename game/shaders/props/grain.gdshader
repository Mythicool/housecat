shader_type spatial;
// Grains, splinters and drops that fly once and then lie still. The place of an instance is where it ends up. INSTANCE_CUSTOM: xyz = from there to the start, w = seconds of the flight.
// COLOR: colour, its alpha = seconds that it waits before it starts (times 0.1). Nothing is calculated on the processor while they fly.
render_mode specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
uniform float born = 0.0;           // game_time of the start
uniform float life = 60.0;          // seconds until they shrink away, 0 = they stay
uniform float rough = 0.8;
uniform float spec = 0.4;
uniform float gone = 0.0;           // 1 = swept or wiped away
uniform float fall = 0.0;           // a prepared heap (flight below 0): how far it falls, metres
uniform float yaw = 0.0;            // and how the whole heap is turned
global uniform float game_time;
varying vec3 tone;

void vertex() {
	float wait = COLOR.a * 10.0;
	float t = max(game_time - born - wait, 0.0);
	vec3 way = INSTANCE_CUSTOM.xyz;
	float T = max(INSTANCE_CUSTOM.w, 0.001);
	if (INSTANCE_CUSTOM.w < 0.0) {
		way = vec3(cos(yaw) * way.x + sin(yaw) * way.z, max(way.y + fall, 0.0), cos(yaw) * way.z - sin(yaw) * way.x);
		T = sqrt(way.y / 4.9) + 0.05;
	}
	float s = min(t / T, 1.0);
	vec3 away = way * (1.0 - s) + vec3(0.0, 4.9 * T * T * (s - s * s), 0.0);
	float spin = (1.0 - s) * 11.0 * T * (1.0 + fract(float(INSTANCE_ID) * 0.618) * 2.0);
	mat3 r = mat3(vec3(cos(spin), 0.0, -sin(spin)), vec3(0.0, 1.0, 0.0), vec3(sin(spin), 0.0, cos(spin))) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(spin), sin(spin)), vec3(0.0, -sin(spin), cos(spin)));
	float size = game_time < born + wait ? 0.0 : 1.0;
	if (life > 0.0) size *= 1.0 - smoothstep(life, life + 4.0, t);
	size *= 1.0 - gone;
	VERTEX = r * VERTEX * size;
	NORMAL = r * NORMAL;
	// away is a way in the world, VERTEX is in the space of the instance
	VERTEX += inverse(mat3(MODEL_MATRIX)) * away;
	tone = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

void fragment() {
	ALBEDO = tone;
	ROUGHNESS = rough;
	SPECULAR = spec;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, n) * gi_shade(wp, n), 1.0);
		if (rough < 0.4) RADIANCE = vec4(gi_mirror(wp, reflect(normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), n), ROUGHNESS), 1.0);
	}
}
