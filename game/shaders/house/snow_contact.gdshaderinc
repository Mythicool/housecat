// BackGarden supplies the body centre and axis in XZ, then the position
// and weight of each planted sole. A zero axis switches the whole pass off.
uniform vec4 snow_contact[5];

float paw_shade(vec3 point) {
	vec4 body = snow_contact[0];
	vec2 d = point.xz - body.xy;
	if (dot(body.zw, body.zw) < 0.5 || dot(d, d) > 0.25) return 0.0;

	// Diffuse shade from the belly, much tighter where a paw blocks the sky.
	vec2 side = vec2(body.w, -body.z);
	vec2 q = vec2(dot(d, side), dot(d, body.zw)) * vec2(5.8, 2.9);
	float belly = max(0.0, 1.0 - dot(q, q));
	float pad = 0.0;
	for (int i = 1; i < 5; i++) {
		vec4 sole = snow_contact[i];
		vec3 gap = point - sole.xyz;
		// The extra height term clears the lawn below a foot on the ramp.
		vec3 r = vec3(dot(gap.xz, side), dot(gap.xz, body.zw), gap.y) * vec3(18.5, 15.0, 38.0);
		float contact = max(0.0, 1.0 - dot(r, r));
		pad = max(pad, sole.w * contact * contact * contact);
	}
	return 0.17 * belly * belly + 0.52 * pad;
}
