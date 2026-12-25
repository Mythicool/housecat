shader_type spatial;
// Pressed snow, browser version: the ball that a limp cat becomes, and the lumps that hang in its fur (one mesh for all of them, bent by the bones). Indoors it takes the light of the room, outdoors that of the sky.
render_mode unshaded;
#define GI_MOVER                // the round shadow of the cat is its own shadow here
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/web_bones.gdshaderinc"
uniform float ball_radius = 0.2;   // metres. Never call a uniform like a local variable of gi.gdshaderinc (r, o, p ...): Godot mixes them up and the game ends at the start
uniform float fine = 0.0;       // 1: the lumps in the fur. COLOR: r at which coat a lump begins to grow, CUSTOM0: its middle
uniform float grown = 1.0;      // 0 .. 1 snow on the coat, for the lumps
uniform float dirt = 0.0;       // 0 clean .. 1 it has rolled through a kitchen
varying vec3 wp;
varying vec3 own;

float hash(vec3 p) { uvec3 q = uvec3(ivec3(p) + 65536); uint n = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u; n = n * 1664525u + 1013904223u; n ^= n >> 16u; n *= 1664525u; return float(n ^ (n >> 15u)) / 4294967295.0; }
float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
// lumps as big as a hand, as a paw, as a crumb. In metres, so they do not grow with the ball
float lumps(vec3 p) { return 0.050 * (noise(p * 9.0) - 0.5) + 0.026 * (noise(p * 24.0) - 0.5) + 0.009 * (noise(p * 70.0) - 0.5); }

void vertex() {
	if (fine < 0.5) {
		vec3 d = normalize(VERTEX);
		float full = min(ball_radius / 0.2, 1.0);
		vec3 p = d * ball_radius;
		VERTEX = d * (ball_radius + lumps(p) * full);
		vec3 a = normalize(cross(d, abs(d.y) < 0.9 ? vec3(0, 1, 0) : vec3(1, 0, 0))), b = cross(d, a);
		const float e = 0.012;
		float h = lumps(p) * full;
		NORMAL = normalize(d - (a * (lumps(normalize(p + a * e) * ball_radius) * full - h) + b * (lumps(normalize(p + b * e) * ball_radius) * full - h)) / e);
		own = p;
	} else {
		own = VERTEX;
		VERTEX = mix(CUSTOM0.xyz, VERTEX, smoothstep(COLOR.r, COLOR.r + 0.5, grown));
		WEB_BONES
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void sun_on(vec3 L_, vec3 C_, vec3 N_, vec3 V_, vec3 A_, float R_, inout vec3 D_, inout vec3 S_) {
	float soft = clamp((dot(N_, L_) + 0.22) / 1.22, 0.0, 1.0);
	D_ += soft * soft * mix(1.0, 1.0 / max(soft, 0.05), 0.75) * C_ / PI;
}

void fragment() {
	vec3 n0 = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 g = vec3(noise(own * 330.0), noise(own * 330.0 + 17.0), noise(own * 330.0 + 41.0)) - 0.5;
	vec3 n = normalize(n0 + g * 0.42);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float low = fine > 0.5 ? 0.0 : smoothstep(0.006, -0.028, lumps(own));
	vec3 c = mix(vec3(0.87, 0.90, 0.94), vec3(0.74, 0.82, 0.93), low);
	float bits = smoothstep(0.70, 0.86, noise(own * 46.0 + 9.0)) * dirt;
	c = mix(c, vec3(0.36, 0.27, 0.20), bits * 0.75);
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.0;
	if (gi_on > 0.5) {
		float shade_ = gi_shade(wp, n0);
		IRRADIANCE = vec4((gi_soft(wp, n) * shade_ + gi_lamp(wp, n) * mix(shade_, 1.0, 0.35)) * mix(1.0, 0.72, low), 1.0);
		RADIANCE = vec4(0.0);
	}
	WEB_LIGHT_OWN
}
