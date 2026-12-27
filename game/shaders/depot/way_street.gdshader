shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// What one sees through the hand holes on the way: a street at night in the snow, blurred, with orange lamps that go by (src/depot/way_in.gd). On the inside of a ball around the box.
uniform float gone = 0.0;                 // so many lamps have gone by
uniform float strong = 1.0;
varying vec3 way;

void vertex() { way = VERTEX; }

void fragment() {
	vec3 d = normalize(way);
	vec3 c = mix(vec3(0.020, 0.030, 0.060), vec3(0.007, 0.010, 0.022), smoothstep(0.0, 0.7, d.y));
	c = mix(c, vec3(0.050, 0.046, 0.048), smoothstep(0.03, -0.12, d.y));          // the snow on the ground
	c *= 0.72 + 0.28 * sin(d.z * 9.0 + d.x * 5.0 + gone * 6.28);                   // hedges and cars
	for (int i = 0; i < 3; i++) {
		float k = fract(gone + float(i) / 3.0) * 2.0 - 1.0;
		for (int s = 0; s < 2; s++) {
			vec3 lamp = normalize(vec3(s == 0 ? 0.9 : -0.9, 0.42, k * 2.4 + (s == 0 ? 0.0 : 0.6)));
			float off = 1.0 - dot(d, lamp);
			c += vec3(1.0, 0.50, 0.16) * (0.9 * exp(-off * 160.0) + 0.10 * exp(-off * 14.0)) * smoothstep(1.0, 0.7, abs(k));
		}
	}
	ALBEDO = c * strong;
}
