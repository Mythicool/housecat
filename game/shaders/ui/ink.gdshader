shader_type canvas_item;
// Lines of Pen: pen, pencil, crayon or chalk. UV.x = way of the pen until here, UV.y = across the line, the ink ends at 1.
instance uniform float drawn = 1000000.0;      // the pen has come this far
instance uniform vec4 fold = vec4(0.0, 0.0, 100000.0, 0.0);     // a corner that peels off: everything behind the line x * p.x + y * p.y = z is gone
instance uniform float style = 0.0;            // 0 pen, 1 pencil, 2 crayon
instance uniform float edge = 1.0;             // above 1 the line is fatter (for the dark rim around light words)
varying vec2 at;

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() { at = VERTEX; }

void fragment() {
	float soft = clamp(fwidth(UV.y), 0.02, 0.9);
	float press = 0.88 + 0.24 * noise(vec2(UV.x * 0.16, 3.0));       // the hand presses a little more and less
	float wide = press * edge;
	float a = 1.0 - smoothstep(wide - soft * 0.6, wide + soft * 0.6, abs(UV.y));
	if (style > 1.5) {                                                 // wax on rough paper leaves gaps
		float grain = noise(at * 0.55) * 0.6 + noise(at * 1.3) * 0.4;
		a *= smoothstep(0.14, 0.42, grain + 0.30 * (1.0 - abs(UV.y)));
	} else if (style > 0.5) a *= 0.72 + 0.28 * noise(at * 1.1);
	a *= 1.0 - smoothstep(drawn - 0.6, drawn, UV.x);
	a *= step(dot(at, fold.xy), fold.z);
	COLOR.a *= a;
}
