shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform;

// The nine vertices span the four floor cells around the nearest grid
// point. Sample the actual boards once per vertex. No rays or extra
// movement calculations are needed when a bunny squashes or rolls.
uniform sampler2D heights : filter_nearest, repeat_disable;
uniform vec2 corner;
uniform float cell;
uniform vec3 beds[14];
uniform vec2 slopes[14];
varying vec2 local;
varying float clearance;
varying flat float density;

void vertex() {
	vec3 centre = (MODEL_MATRIX * vec4(0.0, 0.80, 0.0, 1.0)).xyz;
	float radius = max(length(MODEL_MATRIX[0].xyz), 0.001);
	float up = length(MODEL_MATRIX[1].xyz) * 0.80;
	vec3 bed = beds[INSTANCE_ID];
	vec2 xz;
	float y;
	if (bed.y > 0.0 && distance(bed.xz, centre.xz) < 0.045 && centre.y - up >= bed.y - 0.012) {
		xz = centre.xz + VERTEX.xz * radius * 1.8;
		y = bed.y + dot(xz - bed.xz, slopes[INSTANCE_ID]) + 0.001;
	} else {
		vec2 ij = round((centre.xz - corner) / cell) + VERTEX.xz;
		ij = clamp(ij, vec2(0.0), vec2(textureSize(heights, 0) - ivec2(1)));
		xz = corner + ij * cell;
		y = texelFetch(heights, ivec2(ij), 0).r;
	}
	local = (xz - centre.xz) / radius;
	clearance = (centre.y - up - y) / radius;
	density = smoothstep(0.54, 0.98, INSTANCE_CUSTOM.w);
	vec3 p = vec3(xz.x, y + 0.0012, xz.y);
	if (density == 0.0 || centre.y - up > 1.05) p = centre;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
}

void fragment() {
	float lift = max(clearance, 0.0);
	float d = dot(local, local);
	float contact = 0.69 * exp(-1.75 * d);
	float shadow = contact * (1.0 - smoothstep(0.04, 1.75, lift));
	ALBEDO = vec3(0.010, 0.007, 0.004);
	ALPHA = shadow * density;
}
