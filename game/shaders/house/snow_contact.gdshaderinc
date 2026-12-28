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

// The two strips share a scale. Skip the path between them entirely.
uniform vec4 shrub_beds[2];
uniform sampler2D shrub_cover : filter_linear, repeat_disable, hint_default_black;

float shrub_shade(vec2 point) {
	bool far_row = point.y > (shrub_beds[0].y + shrub_beds[1].y) * 0.5;
	vec4 bed = far_row ? shrub_beds[1] : shrub_beds[0];
	vec2 d = (point - bed.xy) * bed.zw;
	if (bed.z <= 0.0 || max(abs(d.x), abs(d.y)) >= 0.5) return 0.0;
	return textureLod(shrub_cover, vec2(0.5 + d.x, (far_row ? 0.75 : 0.25) + d.y * 0.5), 0.0).r;
}

// Each square follows one actual tree. A missing garden leaves its scale
// at zero. Only snow inside the nearer square needs a texture lookup.
uniform vec4 fir_beds[2];
uniform sampler2D fir_cover : filter_linear, repeat_disable, hint_default_black;

float fir_shade(vec2 point) {
	vec2 a = point - fir_beds[0].xy;
	vec2 b = point - fir_beds[1].xy;
	vec4 tree = dot(a, a) < dot(b, b) ? fir_beds[0] : fir_beds[1];
	vec2 d = (point - tree.xy) * tree.z;
	if (tree.z <= 0.0 || max(abs(d.x), abs(d.y)) >= 0.5) return 0.0;
	return textureLod(fir_cover, vec2(tree.w + 0.5 * d.x, 0.5 + d.y), 0.0).r;
}
