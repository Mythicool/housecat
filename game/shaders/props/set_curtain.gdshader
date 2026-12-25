shader_type spatial;
// One half of a pair of curtains. UV: u across, v from the rod (0) to the hem (1). The mesh is only a grid of UVs, the cloth is made here.
// The script moves eight columns like pendulums, tells where the claws hold, which rings are off, and where bodies press against the cloth.
render_mode unshaded, cull_disabled;
#include "res://shaders/house/gi.gdshaderinc"
uniform sampler2D tex_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 tile = vec2(1.0);
uniform float gain = 1.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float wide = 0.45;          // gathered
uniform float cloth = 1.25;         // laid flat
uniform float high = 2.2;
uniform float folds = 6.0;
uniform float seed = 0.0;
uniform vec4 col[8];                // x, z: how far the hem is away from its place. y: how far the top has slipped down. w: unused
uniform vec4 claw = vec4(0.0);      // u, v, strength: here a cat hangs
uniform vec4 body[2];               // space of the curtain: middle and radius of what presses against it
uniform float down = 0.0;           // 0 hangs .. 1 lies on the floor
uniform vec4 mark[14];              // u, v, length, strength: threads that the claws have pulled out
uniform int marks = 0;
varying vec2 at;
varying float valley;

float hash(float p) { return fract(sin(p * 127.1 + 3.7) * 43758.5453); }
float wave(float x) { float i = floor(x), f = fract(x); return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f)); }

vec4 column(float u) {
	float c = clamp(u, 0.0, 0.9999) * 7.0;
	int i = int(c);
	float f = fract(c);
	return mix(col[i], col[min(i + 1, 7)], f * f * (3.0 - 2.0 * f));
}

float ripple(float u, float v) {
	float phase = u * folds + 0.10 * sin(v * 2.6 + u * 5.0 + seed) + 0.16 * sin(u * 11.0 + seed);
	return sin(phase * TAU + 0.7 * sin(phase * TAU));
}

vec3 place(float u, float v) {
	vec4 c = column(u);
	float loose = smoothstep(0.0, 0.10, v);
	float a = mix(0.017, 0.034 + 0.014 * wave(u * folds + seed * 3.0), loose) * (1.0 + 0.25 * v);
	float r = ripple(u, v);
	// between the claws and the rod the cloth is tight
	float du = (u - claw.x) * 3.2;
	float tight = claw.z * exp(-du * du * 1.6) * smoothstep(claw.y + 0.10, claw.y - 0.05, v);
	a *= 1.0 - 0.72 * tight;
	float s = pow(v, 1.25);
	vec3 p = vec3((u - 0.5) * wide * (1.0 + 0.10 * v) + 0.010 * sin(u * folds * TAU * 2.0 + v), -v * high, r * a);
	float gather = claw.z * exp(-du * du * 1.2) * exp(-(v - claw.y) * (v - claw.y) * 9.0);
	p.x += (claw.x - u) * wide * 0.42 * gather;
	p.z += 0.035 * gather;
	p.x += c.x * s;
	p.z += c.z * s;
	p.y -= c.y * (1.0 - v * 0.85);
	p.y += (c.x * c.x + c.z * c.z) * s * 0.5 / high;
	for (int i = 0; i < 2; i++) {
		if (body[i].w <= 0.0 || down > 0.5) continue;
		vec3 d = p - body[i].xyz;
		float R = body[i].w;
		float flat2 = dot(d.xy, d.xy);
		if (flat2 < R * R * 2.2) {
			float bulge = R * sqrt(max(1.0 - flat2 / (R * R * 2.2), 0.0));
			float side = body[i].z < 0.0 ? 1.0 : -1.0;
			float want = body[i].z + side * bulge;
			p.z = side > 0.0 ? max(p.z, mix(want, p.z, 0.15)) : min(p.z, mix(want, p.z, 0.15));
		}
	}
	if (down > 0.0) {
		float t = clamp(down * 1.8 - v * 0.8 + 0.0, 0.0, 1.0);
		float fall = t * t;
		float n1 = wave(u * 5.0 + v * 7.0 + seed), n2 = wave(u * 9.0 - v * 5.0 + 11.0), n3 = wave(v * 13.0 + 31.0);
		vec3 heap = vec3((u - 0.5) * wide * 1.9 + (n2 - 0.5) * 0.30, -high + 0.012 + 0.10 * n1 * n2 + 0.05 * (0.5 + 0.5 * r) * n3, 0.10 + (v - 0.5) * 0.52 + (n1 - 0.5) * 0.30 + r * 0.02);
		// whoever is below it is a ghost now
		for (int i = 0; i < 2; i++) {
			if (body[i].w <= 0.0) continue;
			vec2 d = heap.xz - body[i].xz;
			float R = body[i].w;
			float top = body[i].y + R - 0.9 * dot(d, d) / R;
			heap.y = max(heap.y, top + 0.010 * r);
		}
		p = mix(p, heap, fall);
	}
	return p;
}

void vertex() {
	float u = UV.x, v = UV.y, e = 0.004;
	vec3 p = place(u, v);
	vec3 du = place(u + e, v) - place(u - e, v);
	vec3 dv = place(u, min(v + e, 1.0)) - place(u, max(v - e, 0.0));
	VERTEX = p;
	NORMAL = normalize(cross(dv, du));
	TANGENT = normalize(du);
	BINORMAL = normalize(cross(NORMAL, TANGENT));
	at = vec2(u * cloth, v * high);
	valley = 0.5 + 0.5 * ripple(u, v) * smoothstep(0.0, 0.1, v);
}

void fragment() {
	vec2 uv = at / tile;
	vec3 c = web_lin4(texture(tex_col, uv)).rgb;
	vec4 r = texture(tex_relief, uv);
	vec2 s = (r.xy * 2.0 - 1.0) / max(gain, 0.001);
	vec3 n = normalize(NORMAL + TANGENT * s.x + BINORMAL * s.y);
	vec3 a = c * web_lin4(tint).rgb;
	float thin = 1.0;
	// hem and heading are double
	if (at.y > high - 0.055 || at.y < 0.045) { a *= 0.93; thin = 0.45; }
	float seam = abs(at.y - (high - 0.055));
	a *= 1.0 - 0.25 * smoothstep(0.0015, 0.0005, seam) * step(0.4, fract(at.x * 160.0));
	for (int i = 0; i < marks; i++) {
		vec2 d = at - mark[i].xy * vec2(cloth, high);
		if (abs(d.x) > 0.035 || d.y < -0.012 || d.y > mark[i].z + 0.012) continue;
		for (int k = 0; k < 4; k++) {
			float x = d.x - (float(k) - 1.5) * 0.0085 - 0.0022 * sin(d.y * 60.0 + float(k + i) * 2.0);
			float long_ = mark[i].z * (0.65 + 0.35 * hash(float(i * 5 + k)));
			float slit = smoothstep(0.0021, 0.0011, abs(x)) * smoothstep(0.0, 0.01, d.y) * smoothstep(long_, long_ - 0.02, d.y);
			if (slit * mark[i].w > 0.75 && fract(d.y * 300.0) > 0.22) discard;
			float edge = smoothstep(0.0040, 0.0018, abs(x)) * step(0.0, d.y) * step(d.y, long_);
			a = mix(a, min(a * 1.25 + 0.05, vec3(1.0)), edge * mark[i].w);
		}
	}
	ALBEDO = a;
	NORMAL = n;
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
	AO = r.w * mix(0.55, 1.0, valley);
	AO_LIGHT_AFFECT = 0.35;
	BACKLIGHT = a * 0.55 * thin;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		vec3 l = (gi_light(wp, wn) * 0.72 + gi_light(wp, -wn) * 0.40 * thin) * mix(0.6, 1.0, valley);
		IRRADIANCE = vec4(l, 1.0);
		RADIANCE = IRRADIANCE;
	}
	WEB_LIGHT_THIN
}
