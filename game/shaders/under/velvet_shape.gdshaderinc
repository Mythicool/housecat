// The form of the tufted cushion where the cat arrives, for its mesh, for every pixel of it and for what lies on it. Metres. at: x and z of the world.
// Folds run from button to button and make pillows of 0.85 m. The cat walks on a flat body at the height 0, and the middle of a pillow stands a little higher: so paws sink in, and nobody sees that a fold has no body.
// welcome/velvet.gd knows the same numbers.
const vec2 VELVET_MID = vec2(21.775, 0.0);
const vec2 VELVET_HALF = vec2(3.725, 3.5);
const vec2 VELVET_CELL = vec2(1.24, 1.16);
const float VELVET_FOLD = 0.066;
const float VELVET_CROWN = 0.016;
const int VELVET_DENTS = 12;
uniform vec4 dents[12];                 // x, z, radius, height of whatever presses there now
uniform vec3 pressed_near;              // x, z, radius: outside of it nobody has to ask for dents
uniform vec4 weights[6];                // x, z, radius, how deep: things that have always stood there

vec2 velvet_bend(vec2 p) {              // nobody has sewn it along a ruler
	return 0.020 * vec2(sin(p.y * 4.1 + 0.7) + 0.6 * sin(p.x * 7.3 + 2.0), sin(p.x * 3.7 + 1.9) + 0.6 * sin(p.y * 6.7 + 0.4));
}

// x: height, y: metres to the next fold, z: metres to the next button, w: 0 in a fold .. 1 in the middle of a pillow
// blunt: for a mesh, whose points are too far apart for a sharp fold. Without it the fold gets teeth
vec4 velvet_cut(vec2 at, float blunt) {
	vec2 p = at - VELVET_MID;
	float rim = min(VELVET_HALF.x - abs(p.x), VELVET_HALF.y - abs(p.y));
	vec2 q = p + velvet_bend(p);
	vec2 g = vec2(q.x / VELVET_CELL.x + q.y / VELVET_CELL.y, q.x / VELVET_CELL.x - q.y / VELVET_CELL.y);
	vec2 n = round(g);
	vec2 d = abs(g - n) * 0.8475;
	vec2 a = min(d / 0.4237, vec2(1.0));
	a = sqrt(a * (2.0 - a) + 0.0016 + blunt);
	float pillow = a.x * a.y;
	vec2 b = q - vec2(n.x + n.y, n.x - n.y) * 0.5 * VELVET_CELL;
	float r = length(b);
	float inner = smoothstep(0.02, 0.40, rim);
	float sewn = smoothstep(0.10, 0.34, rim);
	float y = VELVET_CROWN + (pillow - 1.0) * VELVET_FOLD * inner;
	y -= 0.042 * exp(-r * r * 150.0) * sewn;
	// the cloth is gathered at each button, and pulled tight across the folds. A mesh cannot show that
	float fold = min(d.x, d.y);
	if (blunt == 0.0) {
		float some = fract(sin(dot(n, vec2(127.1, 311.7))) * 43758.5453);
		float along = d.x < d.y ? g.y : g.x;
		y += 0.0042 * sin(atan(b.y, b.x) * 9.0 + some * 40.0) * exp(-r * 8.5) * smoothstep(0.045, 0.10, r) * sewn;
		y += 0.0026 * sin(along * 47.0 + 5.0 * sin(along * 9.0 + n.x)) * exp(-fold * 26.0) * sewn;
	}
	y += 0.011 * sin(p.x * 1.7 + 0.5) * sin(p.y * 1.9 + 1.1) * pillow * inner;
	y -= 0.42 * pow(1.0 - clamp(rim / 0.42, 0.0, 1.0), 2.4);
	for (int i = 0; i < 6; i++) {
		if (weights[i].w <= 0.0) continue;
		float out_ = max(length(at - weights[i].xy) - weights[i].z, 0.0);
		y -= weights[i].w * exp(-out_ * out_ * 26.0 - out_ * 3.0);
	}
	if (distance(at, pressed_near.xy) < pressed_near.z) {
		for (int i = 0; i < VELVET_DENTS; i++) {
			if (dents[i].z <= 0.0) continue;
			float bowl = dents[i].w + max(length(at - dents[i].xy) - dents[i].z, 0.0) * 0.62;
			float h = max(0.014 - abs(y - bowl), 0.0) / 0.014;
			y = min(y, bowl) - h * h * 0.0035;
		}
	}
	return vec4(y, fold, r, pillow);
}

vec4 velvet_form(vec2 at) { return velvet_cut(at, 0.0); }
