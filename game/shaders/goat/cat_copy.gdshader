shader_type canvas_item;
render_mode unshaded;
// A cat on the glass of a copier, seen from below. Parts of the body come sorted, the nearest one last: what touches the glass is sharp and bright, what is higher sinks into the dark.
uniform int count = 0;
uniform vec4 a[32];                  // place on the sheet 0..1, radius in metres, height above the glass
uniform vec4 b[32];
uniform float kinds[32];             // 0 fur, 1 front paw, 2 hind paw, 3 face
uniform float grain = 0.0;
const vec2 FIELD = vec2(0.420, 0.297);

float h2(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float blob(vec2 p, vec2 at, vec2 r, float soft) { return smoothstep(soft, -soft, length((p - at) / r) - 1.0); }
float line(vec2 p, vec2 q, vec2 e, float w) {
	vec2 d = e - q;
	float t = clamp(dot(p - q, d) / dot(d, d), 0.0, 1.0);
	return smoothstep(w, w * 0.35, length(p - q - d * t) + w * 0.6 * t);
}

void fragment() {
	vec2 m = (UV * 1.05 - 0.025);                     // a printer leaves a margin
	vec2 p = m * FIELD;
	float c = 0.045 + 0.035 * n2(p * 60.0) + 0.05 * smoothstep(0.5, 1.1, length(m - 0.5) * 1.5);       // the open lid: a dark room above the glass
	for (int i = 0; i < count; i++) {
		vec2 q = a[i].xy * FIELD, e = b[i].xy * FIELD, d = e - q;
		float ll = max(dot(d, d), 1e-7), len = sqrt(ll);
		vec2 dir = d / len, side = vec2(-dir.y, dir.x);
		float kind = kinds[i];
		if (kind < 0.5) {
			float t = clamp(dot(p - q, d) / ll, 0.0, 1.0);
			vec2 off = p - q - d * t;
			float far = length(off), r = mix(a[i].z, b[i].z, t), h = mix(a[i].w, b[i].w, t);
			vec2 out_ = off / max(far, 1e-5);
			float ang = atan(out_.y, out_.x);
			// tufts along the edge, fine hair across it. Hair lies along the body and away from the middle
			float tuft = (n2(vec2(ang * 9.0 + t * 7.0 + float(i) * 3.1, 1.7)) - 0.5) * 0.010 + (n2(vec2(ang * 34.0 + t * 30.0, float(i))) - 0.5) * 0.007;
			float edge = far - r - tuft * smoothstep(0.004, 0.02, r);
			float soft = 0.0007 + h * 0.13;
			float cover = smoothstep(soft, -soft, edge);
			if (cover <= 0.0) continue;
			vec2 lay = normalize(dir * 0.65 + out_ * (far / r) * 1.3 + 0.35 * vec2(n2(p * 90.0) - 0.5, n2(p.yx * 90.0 + 7.0) - 0.5));
			vec2 g = vec2(dot(p, lay), dot(p, vec2(-lay.y, lay.x)));
			float hair = n2(vec2(g.x * 130.0, g.y * 1500.0)) * 0.6 + n2(vec2(g.x * 60.0, g.y * 620.0) + 9.0) * 0.4;
			float round_ = clamp(far / r, 0.0, 1.0);
			float up = h + r * 0.55 * (1.0 - sqrt(max(1.0 - round_ * round_, 0.0)));       // how far this bit of fur is from the glass
			float light = 0.92 * exp(-up * 21.0) + 0.03;
			float pressed = smoothstep(0.012, 0.0, up);
			float v = light * mix(0.52 + 0.62 * hair, 0.74 + 0.34 * hair, pressed);
			v *= 1.0 - 0.10 * pressed * smoothstep(0.35, 0.65, n2(p * 45.0 + 3.0));
			c = mix(c, v, cover);
		} else if (kind < 2.5) {                      // a paw: fur around it, four beans and one big cushion
			float h = b[i].w, big = (kind < 1.5 ? 1.28 : 1.16) * (1.0 + 0.25 * exp(-h * 60.0));
			if (h > 0.075) continue;
			vec2 x = vec2(dot(p - e, side), dot(p - e, dir)) / big;           // metres, y to the toes
			float soft = 0.05 + h * 9.0, light = exp(-h * 24.0);
			float fur = blob(x, vec2(0.0, -0.001), vec2(0.0165, 0.0175), soft);
			for (int k = 0; k < 4; k++) { float s = float(k) - 1.5; fur = max(fur, blob(x, vec2(s * 0.0098, 0.0148 - 0.0032 * s * s * 0.55), vec2(0.0082, 0.0100), soft)); }
			fur *= 0.86 + 0.14 * n2(x * 2600.0);
			c = mix(c, light * (0.80 + 0.20 * n2(x * 1500.0)), fur);
			float pad = max(blob(x, vec2(0.0, -0.0035), vec2(0.0088, 0.0068), soft), max(blob(x, vec2(-0.0058, -0.0066), vec2(0.0050, 0.0052), soft), blob(x, vec2(0.0058, -0.0066), vec2(0.0050, 0.0052), soft)));
			for (int k = 0; k < 4; k++) { float s = float(k) - 1.5; pad = max(pad, blob(x, vec2(s * 0.0098, 0.0148 - 0.0032 * s * s * 0.55), vec2(0.0043, 0.0060), soft)); }
			c = mix(c, light * (0.16 + 0.10 * n2(x * 900.0)), pad);
			float shine = blob(x, vec2(-0.0015, -0.0020), vec2(0.0045, 0.0026), 0.6);        // where it is pressed hardest it is pale
			for (int k = 0; k < 4; k++) { float s = float(k) - 1.5; shine = max(shine, blob(x, vec2(s * 0.0098 - 0.0008, 0.0160 - 0.0032 * s * s * 0.55), vec2(0.0020, 0.0028), 0.6)); }
			c = mix(c, light * 0.52, shine * 0.75);
		} else {                                      // a nose on the glass
			float h = b[i].w;
			if (h > 0.10) continue;
			vec2 x = vec2(dot(p - e, side), dot(p - e, dir));                 // y towards the nose
			float light = exp(-h * 20.0), soft = 0.06 + h * 7.0;
			for (int k = 0; k < 10; k++) {                                     // whiskers bend along the glass
				float s = k < 5 ? -1.0 : 1.0, f = float(k % 5);
				vec2 w0 = vec2(s * (0.010 + 0.001 * f), 0.004 - 0.003 * f), w1 = w0 + s * vec2(0.034, 0.0) + vec2(0.0, 0.016 - 0.010 * f), w2 = w0 + s * vec2(0.066 + 0.004 * sin(f * 2.0), 0.0) + vec2(0.0, 0.020 - 0.017 * f);
				c = mix(c, 0.95 * light, 0.85 * max(line(x, w0, w1, 0.0011 + 0.03 * h), line(x, w1, w2, 0.0008 + 0.03 * h)));
			}
			float muz = max(blob(x, vec2(-0.0085, 0.002), vec2(0.0125, 0.0115), soft), blob(x, vec2(0.0085, 0.002), vec2(0.0125, 0.0115), soft));
			c = mix(c, light * (0.90 + 0.10 * n2(x * 1300.0)), muz);
			for (int k = 0; k < 8; k++) { float s = k < 4 ? -1.0 : 1.0, f = float(k % 4); c = mix(c, light * 0.35, blob(x, vec2(s * (0.007 + 0.0035 * mod(f, 2.0)), 0.004 - 0.003 * f), vec2(0.0006), 0.5)); }
			c = mix(c, light * 0.12, max(line(x, vec2(0.0, 0.009), vec2(0.0, 0.0), 0.0012), max(line(x, vec2(0.0), vec2(-0.008, -0.004), 0.0012), line(x, vec2(0.0), vec2(0.008, -0.004), 0.0012))));
			c = mix(c, light * 0.30, blob(x, vec2(0.0, 0.0125), vec2(0.0062, 0.0042), soft * 1.5));
			c = mix(c, light * 0.60, blob(x, vec2(0.0, 0.0132), vec2(0.0030, 0.0018), 0.5));
		}
	}
	// and now it goes through a cheap printer
	c = clamp((c - 0.03) * 1.12, 0.0, 1.0);
	c = pow(c, 0.86);
	vec2 px = UV * vec2(592.0, 420.0);
	c += (h2(px + grain) - 0.5) * 0.10 * (0.4 + c);
	c *= 0.965 + 0.035 * sin(px.y * 0.9);                                       // rows of the drum
	c = mix(c, 0.92, 0.35 * smoothstep(1.2, 0.0, abs(px.x - 431.0)) + 0.15 * smoothstep(1.0, 0.0, abs(px.x - 118.0)));       // a scratch on the glass, for years
	if (h2(floor(px / 2.0) + 5.0) > 0.9988) c = 0.85;
	float in_ = step(0.0, m.x) * step(m.x, 1.0) * step(0.0, m.y) * step(m.y, 1.0);
	c = mix(0.955, c * 0.93 + 0.03, in_);
	COLOR = vec4(vec3(clamp(c, 0.0, 1.0)), 1.0);
}
