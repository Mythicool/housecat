#version 450
#extension GL_EXT_control_flow_attributes : enable
// Shared by all sound programs. They run on a graphics device of their own (src/audio/synth.gd), 44100 samples per second.
// d: all numbers that the recipes wrote (src/audio/score.gd). w: the sound while it is worked on. info: measured loudness. pcm: finished samples, two in one number.
#define SR 44100.0
#define PI 3.14159265359
#define TAU 6.28318530718
#define BLOCK 32
layout(push_constant, std430) uniform Push { int jobs; int count; int more; int spare; } pc;
layout(set = 0, binding = 0, std430) readonly buffer B0 { float d[]; };
layout(set = 0, binding = 1, std430) buffer B1 { float w[]; };

uint seed_;
// 0..1, a new number at every call
float rnd() {
	seed_ = seed_ * 747796405u + 2891336453u;
	uint x = ((seed_ >> ((seed_ >> 28u) + 4u)) ^ seed_) * 277803737u;
	return float(((x >> 22u) ^ x) >> 8u) * (1.0 / 16777216.0);
}
float hash(float n, float s) {
	uint x = uint(int(n) + 40000) * 1597334677u ^ uint(int(s)) * 3812015801u;
	x = (x ^ (x >> 15u)) * 2654435769u;
	return float((x ^ (x >> 13u)) >> 8u) * (1.0 / 16777216.0);
}
// smooth random line, -1..1, one new value per unit of t
float wander(float t, float s) {
	float i = floor(t), f = t - i;
	return mix(hash(i, s), hash(i + 1.0, s), f * f * (3.0 - 2.0 * f)) * 2.0 - 1.0;
}
