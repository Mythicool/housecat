shader_type spatial;
// Toilet paper: the strip from the roll to the floor and the heap below. The heap is one long way that is known from the start, only the part up to `laid` is drawn.
// UV.x: -1..1 across. UV.y: metres from the free end. COLOR.r: 1 = the strip that hangs, UV2.x: 0 at the roll .. 1 at the floor.
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/house/gi.gdshaderinc"
uniform float laid = 0.0;           // metres that lie on the floor
uniform float swept = 0.0;          // metres that somebody has taken away again
uniform vec3 roll_at = vec3(0.0);   // where the strip leaves the roll
uniform vec3 end_at = vec3(0.0);    // where it reaches the heap
uniform float swing = 0.0;
uniform float fresh = 0.0;          // speed of the unrolling, metres per second
global uniform vec4 cat_pos;
varying float along;
varying float hangs;

void vertex() {
	hangs = COLOR.r;
	along = UV.y;
	if (hangs > 0.5) {
		float t = UV2.x;
		vec3 a = roll_at, b = end_at;
		vec3 p = mix(a, b, vec3(t * t, t, t * t));
		// The first few millimetres leave the roll tangentially.
		float phase = t * 9.0 + along * 3.0;
		float wave = t * (1.0 - exp(-14.0 * t));
		p.z += sin(phase) * 0.012 * wave * (1.0 + fresh);
		p.z += (swing * 0.10 + fresh * 0.030) * sin(t * 3.14159) ;
		p.x += UV.x * 0.050 + swing * 0.03 * t * t;
		VERTEX = p;
		// Differentiate the curl and swing so the highlight follows the hanging sheet.
		float slope = 1.0 + (14.0 * t - 1.0) * exp(-14.0 * t);
		float dz = 2.0 * t * (b.z - a.z) + 0.012 * (1.0 + fresh) * (slope * sin(phase) + 9.0 * wave * cos(phase));
		dz += (swing * 0.10 + fresh * 0.030) * 3.14159 * cos(t * 3.14159);
		NORMAL = normalize(vec3(0.0, dz, max(a.y - b.y, 0.0001)));
		along = laid + (1.0 - t) * abs(a.y - b.y);
	} else {
		// whoever walks through it presses it flat
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec2 d = w.xz - cat_pos.xz;
		float near = exp(-dot(d, d) * 55.0) * step(abs(cat_pos.y), 0.2);
		VERTEX.y = mix(VERTEX.y, 0.004 + VERTEX.y * 0.25, near);
		VERTEX.xz += normalize(d + 1e-4) * near * 0.04;
		if (UV.y > laid || UV.y < swept) VERTEX = vec3(0.0, -5.0, 0.0);
	}
}

void fragment() {
	// Both sides are paper. Even a fold that reverses winding should take
	// its light from the side visible to the camera.
	vec3 n = normalize(dot(NORMAL, VIEW) < 0.0 ? -NORMAL : NORMAL);
	vec2 q = vec2(UV.x * 0.05, along);
	// pressed little diamonds, and a row of holes every 12 cm
	vec2 g = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * q * 95.0;
	vec2 f = abs(fract(g) - 0.5);
	float fine = 1.0 - smoothstep(0.09, 0.42, max(fwidth(g.x), fwidth(g.y)));
	float dent = mix(0.20, smoothstep(0.40, 0.49, max(f.x, f.y)), fine);
	float tear = abs(fract(along / 0.12) - 0.5) * 0.12;
	float holes = (1.0 - smoothstep(0.0004, 0.0012, tear)) * step(0.35, fract(UV.x * 14.0)) * fine;
	float attached = hangs * (1.0 - smoothstep(0.0, 0.13, UV2.x));
	ALBEDO = vec3(0.87, 0.85, 0.80) * (1.0 - 0.085 * dent - 0.25 * holes);
	NORMAL = n;
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
	BACKLIGHT = vec3(0.45, 0.44, 0.42) * (1.0 - attached);
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		vec3 l = mix(gi_light(wp, wn), gi_light(wp, -wn), 0.25 * (1.0 - attached)) * gi_shade(wp, wn);
		IRRADIANCE = vec4(l, 1.0);
		RADIANCE = IRRADIANCE;
	}
}
