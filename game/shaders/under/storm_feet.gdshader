shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;

// Contact on bare boards. Dust drifts naturally cover this plane.
uniform float rain;
varying vec2 p;
varying flat float opacity;
varying flat float kind;

void vertex() {
	p = VERTEX.xz * 1.32;
	kind = INSTANCE_CUSTOM.y;
	float far = distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz);
	opacity = smoothstep(0.84, 1.72, rain - INSTANCE_CUSTOM.x) * (1.0 - smoothstep(3.0, 6.0, far));
	VERTEX *= step(0.001, opacity);
}

void fragment() {
	float d = length(p);
	float shade = 0.20 * (1.0 - smoothstep(0.75, 1.31, d))
		+ 0.47 * (1.0 - smoothstep(0.85, 1.085, d));
	if (kind > 1.5) {
		// An open clip casts a narrow shadow along the double wire.
		vec2 q = abs(p - vec2(0.01, 0.01));
		vec2 arc = vec2(q.x, max(q.y - 0.64, 0.0));
		float wire = min(abs(length(arc) - 0.30), abs(length(arc) - 0.19));
		shade = 0.45 * (1.0 - smoothstep(0.01, 0.14, wire));
	}
	ALBEDO = vec3(0.012, 0.006, 0.003);
	ALPHA = shade * opacity;
}
