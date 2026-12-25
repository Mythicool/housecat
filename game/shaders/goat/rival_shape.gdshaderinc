// The fat cat. It is the shape of Smokey (shaders/cat/shape.gdshaderinc) in a bent space, so whatever changes over there changes here, too.
// src/goat/rival/rival_make.gd renames map and paint of that file to slim_map and slim_paint and puts this text behind it.
// Every point of the fat cat knows its place on the slim one (CUSTOM0). So eyes, lids, stripes, bones and all shaders of the cat fit without a change.
// Millimetres, rest pose. Nothing is bent at the paws, round the eyes and at the mouth.

float ramp(float x, float a, float b) { return smoothstep(a, b, x); }

// From a place of the fat cat to the same place of the slim one.
vec3 thin(vec3 p) {
	vec3 q = p;
	// the barrel, widest at the belly
	float along = ramp(p.z, -138.0, -52.0) * ramp(p.z, 196.0, 118.0);
	float belly = ramp(p.z, -70.0, 10.0) * ramp(p.z, 130.0, 52.0);
	float high = ramp(p.y, 58.0, 146.0) * mix(1.0, 0.45, ramp(p.y, 206.0, 246.0));
	float neck = ramp(p.z, -204.0, -160.0) * ramp(p.z, -84.0, -132.0) * ramp(p.y, 130.0, 190.0);
	q.x /= 1.0 + (0.25 + 0.17 * belly) * along * high + 0.17 * neck;
	// it hangs down between the legs. Not at the knees, these belong to the legs
	float sag = ramp(p.z, -62.0, -6.0) * ramp(p.z, 112.0, 44.0) * (1.0 - ramp(abs(p.x), 30.0, 62.0) * ramp(p.z, 22.0, 62.0));
	q.y += 25.0 * sag * ramp(p.y, 188.0, 104.0);
	// a heavy chest and a pad of fat over the shoulders
	q.y -= 5.0 * ramp(p.y, 212.0, 240.0) * ramp(p.z, -128.0, -86.0) * ramp(p.z, 6.0, -48.0);
	// a thick tail
	float root = ramp(p.z, 172.0, 212.0);
	float mid = J_TAIL1.y + (p.z - J_TAIL1.z) * (TAIL_STEP.y / TAIL_STEP.z);
	q.x /= 1.0 + 0.20 * root;
	q.y = mix(q.y, mid + (q.y - mid) / 1.20, root);
	// the cheeks of an old tom
	vec3 h = p - EYES, side = vec3(abs(h.x), h.yz);
	float eye = ramp(length(side - vec3(18.0, 0.0, 0.0)), 13.5, 23.0);
	vec3 c = (side - vec3(31.0, -17.0, 17.0)) / vec3(17.0, 15.0, 18.0);
	q.x -= sign(p.x) * 6.5 * exp(-dot(c, c)) * eye;
	return q;
}

// An old fight: a wedge is missing at the outer edge of the left ear. Below zero in the notch. e: the space of the ear.
float notch(vec3 e) { return max(abs(e.y - 24.0 + 0.10 * (e.x - 8.0)) * 0.87 - (e.x - 8.4) * 0.50, max(9.0 - e.y, abs(e.z) - 20.0)); }

float map(vec3 p) {
	vec3 q = thin(p * 1000.0);
	float d = slim_map(q * 0.001) * 0.84;          // a bent space is stretched, so the steps of the mesher stay on the safe side
	vec3 h = q - EYES;
	if (h.x < 0.0 && h.y > 6.0) d = max(d, -notch(to_ear(vec3(-h.x, h.yz))) * 0.0009);
	return d;
}

void paint(inout Point o) {
	vec3 at = o.p, q = thin(at * 1000.0), h = q - EYES;
	o.p = q * 0.001;
	slim_paint(o);
	o.p = at;
	if (h.x < 0.0 && h.y > 6.0 && h.z > 0.0) o.color.r *= mix(0.25, 1.0, smoothstep(0.3, 5.0, notch(to_ear(vec3(-h.x, h.yz)))));
	// longer hair on cheeks and chest
	float ruff = exp(-dot((h - vec3(sign(h.x) * 30.0, -22.0, 22.0)) / 16.0, (h - vec3(sign(h.x) * 30.0, -22.0, 22.0)) / 16.0));
	o.color.r *= 1.0 + 0.22 * ruff;
}
