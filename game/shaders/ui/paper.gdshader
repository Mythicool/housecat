shader_type canvas_item;
// All paper of the screen: notes with torn edges, tape, stickers, key caps, round scraps. One rectangle, a little bigger than the paper because of its shadow.
instance uniform vec2 box = vec2(200.0, 100.0);   // size of the paper
instance uniform vec4 look = vec4(0.0);           // kind, seed, torn sides (1 top, 2 bottom, 4 left, 8 right), distance of ruled lines
instance uniform vec4 fold = vec4(0.0, 0.0, 100000.0, 0.0);     // a corner that peels off, see ink.gdshader. w = 1: draws the corner that is folded over
instance uniform vec4 extra = vec4(1.0, 0.0, 0.0, 0.0);         // shadow, share of a ring, height of the first line, -
varying vec2 at;

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cloud(vec2 p) { return noise(p) * 0.53 + noise(p * 2.1 + 7.0) * 0.27 + noise(p * 4.3 + 3.0) * 0.20; }
float rounded(vec2 p, vec2 b, float r) { vec2 q = abs(p - b * 0.5) - b * 0.5 + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }

// How far a point lies inside of the paper, in pixels. deep: how far the upper layer of a torn edge has come off
float inside(vec2 p, float deep) {
	float s = look.y;
	int kind = int(look.x + 0.5), torn = int(look.z + 0.5);
	if (kind == 2) return -rounded(p, box, min(box.y * 0.5, 26.0)) + (noise(p * 0.05 + s) - 0.5) * 7.0;
	if (kind == 3) return -rounded(p, box, 9.0) + (noise(p * 0.09 + s) - 0.5) * 1.6;
	if (kind == 4 || kind == 5) {
		vec2 c = p - box * 0.5;
		return box.y * 0.5 - length(c) - (cloud(normalize(c) * 3.2 + s + deep) - 0.2) * (kind == 4 ? 7.0 : 0.5) - deep * 2.0;
	}
	if (kind == 6) {                                    // a star with many points
		vec2 c = (p - box * 0.5) / (box * 0.5);
		float turn = atan(c.y, c.x) + s;
		float ray = abs(fract(turn * 14.0 / 6.2832) - 0.5) * 2.0;
		return (0.80 + 0.19 * ray + 0.04 * noise(vec2(turn * 3.0, s)) - length(c)) * min(box.x, box.y) * 0.5;
	}
	float t = p.y, b = box.y - p.y, l = p.x, r = box.x - p.x;
	float rough = kind == 1 ? 5.0 : 13.0;
	vec2 u = vec2(p.x, p.y) * 0.035;
	t -= (torn & 1) != 0 ? (cloud(vec2(u.x + s, deep * 0.7)) * rough + noise(vec2(p.x * 0.45, s)) * 2.0 + deep * 3.0) : noise(vec2(u.x, s)) * 1.6;
	b -= (torn & 2) != 0 ? (cloud(vec2(u.x + s + 9.0, deep * 0.7)) * rough + noise(vec2(p.x * 0.45, s + 5.0)) * 2.0 + deep * 3.0) : noise(vec2(u.x, s + 3.0)) * 1.6;
	l -= (torn & 4) != 0 ? (cloud(vec2(u.y + s + 21.0, deep * 0.7)) * rough + noise(vec2(p.y * 0.45, s + 7.0)) * 2.0 + deep * 3.0) : noise(vec2(u.y, s + 6.0)) * 1.6;
	r -= (torn & 8) != 0 ? (cloud(vec2(u.y + s + 33.0, deep * 0.7)) * rough + noise(vec2(p.y * 0.45, s + 9.0)) * 2.0 + deep * 3.0) : noise(vec2(u.y, s + 8.0)) * 1.6;
	return min(min(t, b), min(l, r));
}

void vertex() { at = VERTEX; }

void fragment() {
	vec2 p = at;
	int kind = int(look.x + 0.5);
	vec4 tint = COLOR;
	float px = fwidth(at.x);
	float past = dot(p, fold.xy) - fold.z;
	bool back = fold.w > 0.5;                          // the back of the peeled corner, seen from above
	float d = inside(back ? p - 2.0 * past * fold.xy : p, 0.0);      // browser version: asked twice at most, Direct3D needs seconds for every call of it
	if (back) {
		float a = clamp(d / px + 0.5, 0.0, 1.0) * step(past, 0.0);
		float roll = exp(past * 0.09);                  // bright where it bends, darker behind
		COLOR = vec4(vec3(0.90, 0.885, 0.85) * (0.80 + 0.22 * roll), a * tint.a);
	} else {
		float a = clamp(d / px + 0.5, 0.0, 1.0);
		vec3 c = tint.rgb;
		float grain = cloud(p * 0.018 + look.y * 3.0), fine = noise(p * 0.9), fibre = noise(vec2(p.x * 0.07 + grain * 3.0, p.y * 0.8));
		if (kind == 0 || kind == 4) {
			c *= 0.955 + 0.05 * grain + 0.022 * fine + 0.02 * fibre;
			c *= 1.0 - 0.05 * smoothstep(0.0, 1.0, p.y / box.y) * smoothstep(0.2, 1.0, p.x / box.x);
			c *= 1.0 - 0.05 * exp(-max(d, 0.0) * 0.06);
			if (look.w > 1.0 && p.y > extra.z) {
				float row = abs(mod(p.y - extra.z, look.w) - look.w * 0.5);
				c = mix(c, vec3(0.55, 0.68, 0.80), 0.42 * (1.0 - smoothstep(0.5, 0.5 + px, abs(row - look.w * 0.5))));
			}
			if (look.z > 0.5 || kind == 4) {               // the white inner layer of torn paper
				float in2 = inside(p, 1.0);
				float layer = 1.0 - clamp(in2 / px + 0.5, 0.0, 1.0);
				c = mix(c, vec3(0.985, 0.975, 0.95) * (0.93 + 0.09 * noise(p * 0.5)), layer);
				c *= 1.0 - 0.10 * exp(-abs(in2 - 1.0) * 0.8) * (1.0 - layer);
			}
		} else if (kind == 1) {                             // tape
			c = mix(c, vec3(1.0), 0.25 * noise(vec2(p.x * 0.05, look.y))) * (0.94 + 0.08 * noise(vec2(p.x * 0.6, p.y * 0.05)));
			a *= 0.58 + 0.10 * noise(p * 0.12);
		} else if (kind == 2 || kind == 6) {                // sticker with a white rim
			float rim = 5.0;
			vec3 wax = c * (0.93 + 0.12 * cloud(p * 0.05 + look.y));
			c = mix(vec3(0.985, 0.98, 0.965), wax, clamp((d - rim) / px + 0.5, 0.0, 1.0));
			c += 0.05 * smoothstep(0.65, 0.2, abs(p.y / box.y - 0.22 + 0.1 * p.x / box.x));
		} else if (kind == 3) {                             // key of a keyboard
			float top = clamp((-rounded(p - vec2(4.0, 2.5), box - vec2(8.0, 9.5), 6.0)) / px + 0.5, 0.0, 1.0);
			c = mix(c * 0.70, c * (0.95 + 0.05 * grain), top);
		} else if (kind == 5) {                             // ring: how full
			vec2 q = p - box * 0.5;
			float turn = fract(atan(q.x, -q.y) / 6.2832 + 1.0);
			float band = clamp(d / px, 0.0, 1.0) * clamp((box.y * 0.17 - d) / px, 0.0, 1.0);
			float full = 1.0 - smoothstep(extra.y - 0.004, extra.y + 0.004, turn);
			a = band * mix(0.22, 1.0, full);
			c = mix(vec3(0.1, 0.09, 0.09), c * (0.9 + 0.2 * noise(p * 0.6)), full);
		}
		a *= tint.a * step(past, 0.0);
		vec2 low = p - vec2(3.0, 7.0);                  // the shadow does not need the torn edge
		float far = kind >= 4 ? length(low - box * 0.5) - box.y * 0.5 : rounded(low, box, kind == 0 ? 0.0 : 9.0) + (kind == 0 && look.z > 0.5 ? 6.0 : 0.0);
		float dark = extra.x * 0.40 * exp(-pow(max(far + 7.0, 0.0) / 11.0, 1.5)) * tint.a * step(past, 0.0);
		if (kind == 1 || kind == 5) dark = 0.0;
		float all = a + dark * (1.0 - a);
		COLOR = vec4(mix(vec3(0.05, 0.03, 0.03), c, a / max(all, 0.0001)), all);
	}
}
