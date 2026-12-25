shader_type spatial;
// The body of the snowman: pressed snow, and holes in the shape of a cat that go right through him. A hole is not a mesh: where the eye looks into one, the ray walks on
// along the cat's outline until it meets the wall of the tunnel, or comes out behind him. In the shadow pass the hole is simply open, so a cat of light lies in his shadow.
render_mode specular_disabled;
#include "res://shaders/house/gi.gdshaderinc"
uniform int hole_count = 0;
uniform mat4 hole[3];           // from the space of the body into that of the hole: x right, y up, z along the way of the cat
uniform vec4 balls[2];          // middle and radius of his two lower balls
uniform vec3 own_seed = vec3(0.0);
varying vec3 own;
varying vec3 own_n;

float hash(vec3 p) { uvec3 q = uvec3(ivec3(p) + 65536); uint n = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u; n = n * 1664525u + 1013904223u; n ^= n >> 16u; n *= 1664525u; return float(n ^ (n >> 15u)) / 4294967295.0; }
float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float stick(vec2 p, vec2 a, vec2 b, float ra, float rb) { vec2 d = b - a; float h = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0); return length(p - a - d * h) - mix(ra, rb, h); }
float soft(float a, float b, float k) { float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0); return mix(b, a, h) - k * h * (1.0 - h); }

// A cat that has jumped and regrets it: ears, four paws stretched out, a tail. Metres, below 0 inside.
float cat_shape(vec2 p) {
	vec2 q = vec2(abs(p.x), p.y);
	float d = length((p - vec2(0.0, 0.112)) * vec2(0.90, 1.08)) - 0.060;
	d = soft(d, stick(q, vec2(0.036, 0.142), vec2(0.057, 0.202), 0.022, 0.003), 0.006);
	d = soft(d, stick(p, vec2(0.0, 0.050), vec2(0.0, -0.075), 0.040, 0.052), 0.012);
	d = soft(d, stick(q, vec2(0.030, 0.030), vec2(0.118, 0.066), 0.019, 0.019), 0.010);
	d = soft(d, stick(q, vec2(0.034, -0.095), vec2(0.086, -0.158), 0.024, 0.020), 0.010);
	d = soft(d, stick(p, vec2(0.040, -0.085), vec2(0.118, -0.066), 0.013, 0.012), 0.008);
	d = min(d, stick(p, vec2(0.118, -0.066), vec2(0.146, -0.020), 0.012, 0.011));
	return min(d, stick(p, vec2(0.146, -0.020), vec2(0.150, 0.022), 0.011, 0.008));
}

// The wall of a tunnel is not smooth: fur has gone through here.
float edge(vec3 q) { return cat_shape(q.xy) + 0.0035 * (noise(q * vec3(95.0, 95.0, 30.0)) - 0.5); }
float body(vec3 p) { return soft(length(p - balls[0].xyz) - balls[0].w, length(p - balls[1].xyz) - balls[1].w, 0.05); }

void vertex() {
	own = VERTEX;
	own_n = NORMAL;
}

void fragment() {
	vec3 p = own;
	vec3 n0 = normalize(own_n);
	float deep = 0.0;
	DEPTH = FRAGCOORD.z;
	mat4 to_own = inverse(MODEL_MATRIX);
	for (int i = 0; i < hole_count; i++) {
		vec3 q = (hole[i] * vec4(p, 1.0)).xyz;
		if (edge(q) > 0.0) continue;
		if (PROJECTION_MATRIX[3][3] > 0.5) discard;                    // the sun looks: the hole is simply open
		vec3 way = normalize((to_own * vec4((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD, 0.0)).xyz);
		vec3 d = mat3(hole[i]) * way;
		float across = max(length(d.xy), 0.02);
		float t = 0.0, s = 0.0;
		bool out_of_it = true;
		for (int k = 0; k < 40; k++) {
			s = edge(q + d * t);
			if (s > -0.0012) { out_of_it = false; break; }
			t += clamp(-s / across * 0.9, 0.002, 0.05);
			if (t > 0.012 && body(p + way * t) > 0.004) break;
		}
		if (out_of_it) discard;
		p += way * t;
		q += d * t;
		const vec2 e = vec2(0.003, 0.0);
		vec2 g = vec2(cat_shape(q.xy + e.xy) - cat_shape(q.xy - e.xy), cat_shape(q.xy + e.yx) - cat_shape(q.xy - e.yx));
		n0 = normalize(transpose(mat3(hole[i])) * vec3(-normalize(g + vec2(1e-5)), 0.0));
		deep = clamp(-body(p) / 0.16, 0.0, 1.0);
		vec4 c = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(p, 1.0);
		DEPTH = c.z / c.w;
		break;
	}
	vec3 n = normalize(mat3(MODEL_MATRIX) * n0);
	vec3 at = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	vec3 k = p + own_seed;
	vec3 g3 = vec3(noise(k * 330.0), noise(k * 330.0 + 17.0), noise(k * 330.0 + 41.0)) - 0.5;
	vec3 n2 = normalize(n + g3 * 0.38);
	NORMAL = normalize((VIEW_MATRIX * vec4(n2, 0.0)).xyz);
	float hand = smoothstep(0.35, 0.75, noise(k * 21.0));                 // patted by mittens
	vec3 c = mix(vec3(0.87, 0.90, 0.94), vec3(0.78, 0.85, 0.94), hand * 0.5);
	c = mix(c, vec3(0.52, 0.70, 0.90), deep * 0.8);                       // in the tunnel the snow is blue
	ALBEDO = c;
	ROUGHNESS = 0.9;
	if (gi_on > 0.5) {
		vec4 irr, rad;
		gi_all(at, n2, n, normalize(at - CAMERA_POSITION_WORLD), 0.9, irr, rad);
		IRRADIANCE = vec4(irr.rgb * (1.0 - 0.45 * deep), irr.a);
		RADIANCE = vec4(0.0);
	}
}

void light() {
	float s = clamp((dot(NORMAL, LIGHT) + 0.22) / 1.22, 0.0, 1.0);
	DIFFUSE_LIGHT += s * s * mix(1.0, 1.0 / max(s, 0.05), 0.75) * ATTENUATION * LIGHT_COLOR / PI;
}
