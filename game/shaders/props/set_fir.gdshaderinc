// How the fir tree gives way: branches lag behind when it sways, bend under the cat, and are pressed flat where the fallen tree lies on the floor.
// World coordinates (render_mode world_vertex_coords). The script sets the uniforms only while the tree moves, so that lamps need not draw its shadow again while it rests.
uniform vec3 axis_at = vec3(0.0);           // foot of the trunk
uniform vec3 axis_up = vec3(0.0, 1.0, 0.0);
uniform vec3 lag = vec3(0.0);               // metres that a branch of 1 m stays behind
uniform vec4 weight = vec4(0.0);            // xyz: place of the cat on the tree, w: 0..1

float from_trunk(vec3 p) {
	vec3 d = p - axis_at;
	return length(d - axis_up * dot(d, axis_up));
}

vec3 give_way(vec3 p) {
	float r = from_trunk(p);
	p += lag * r * (0.6 + r);
	vec3 d = p - weight.xyz;
	float near = weight.w * exp(-dot(d, d) * 16.0);
	p += (vec3(0.0, -0.10, 0.0) + normalize(d + 1e-4) * 0.035) * near * min(r * 4.0, 1.0);
	// a lying tree: the branches below are pressed flat and go to the sides
	float under = max(0.10 - p.y, 0.0);
	if (under > 0.0) {
		vec3 out_ = p - axis_at - axis_up * dot(p - axis_at, axis_up);
		p.xz += normalize(out_.xz + 1e-4) * under * 0.35 * smoothstep(0.03, 0.2, under);
		p.y = 0.010 + 0.090 * exp(-under / 0.090);
	}
	return p;
}
