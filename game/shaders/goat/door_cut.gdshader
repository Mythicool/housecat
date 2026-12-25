shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Closes what the lens cuts open while the cat is under a door (src/goat/doors/door_view.gd): raw wood where the leaf is, boards, a gap with dust and joists below the floor, nothing elsewhere.
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "res://shaders/house/gi.gdshaderinc"
uniform mat4 to_door = mat4(1.0);        // from the world to the shut leaf: x along it from the hinge, y up, z through it
uniform vec4 leaf = vec4(0.85, 2.05, 0.0, 0.02);       // wide, high, its middle in z, half of its thickness
uniform vec4 sill = vec4(0.0, 0.0, 0.08, 0.022);        // the board on the floor: how high, its middle in z, half of its width.   w: so high the cut leaf begins, a little more than it really is, or one would not see the cat below it
varying vec3 at;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 d = (to_door * vec4(at, 1.0)).xyz;
	bool wood = d.y > sill.w && d.y < leaf.y && d.x > 0.0 && d.x < leaf.x && abs(d.z - leaf.z) < leaf.w;
	float top = sill.x * smoothstep(sill.z, sill.z * 0.68, abs(d.z - sill.y)) + 0.0012;
	if (!wood && d.y > top) discard;
	vec3 c;
	if (wood) {                              // softwood, sawn along: two skins of paint and the grain between them
		float z = (d.z - leaf.z) / leaf.w, wave = noise(vec3(d.y * 9.0, d.z * 60.0, 3.0)) * 1.6;
		float ring = 0.5 + 0.5 * sin(d.z * 1500.0 + wave * 3.0 + d.y * 14.0);
		c = mix(vec3(0.62, 0.43, 0.24), vec3(0.42, 0.25, 0.12), ring * 0.75) * (0.88 + 0.24 * noise(vec3(d.y * 240.0, d.z * 900.0, 1.0)));
		c = mix(c, vec3(0.86, 0.85, 0.82), step(0.955, abs(z)));
	} else {
		float y = -d.y, along = d.z;
		if (y < 0.021) c = mix(vec3(0.34, 0.20, 0.10), vec3(0.20, 0.11, 0.05), noise(vec3(along * 420.0, y * 900.0, 5.0))) * (abs(fract(along / 0.071) - 0.5) > 0.485 ? 0.25 : 1.0);
		else if (y < 0.039) c = vec3(0.23, 0.17, 0.11) * (0.7 + 0.6 * noise(vec3(along * 300.0, y * 800.0, 8.0)));
		else {
			float joist = step(abs(fract(along / 0.40 + 0.5) - 0.5), 0.056);
			float rings = length(vec2((fract(along / 0.40 + 0.5) - 0.5) * 0.40, y - 0.20));
			c = mix(vec3(0.018, 0.014, 0.012), mix(vec3(0.24, 0.16, 0.09), vec3(0.15, 0.09, 0.05), 0.5 + 0.5 * sin(rings * 900.0)), joist) * smoothstep(0.42, 0.05, y);
		}
	}
	// the light of the room on this side of the wall
	float to = sign(d.z - leaf.z);
	vec3 z_ = normalize(transpose(mat3(to_door)) * vec3(0.0, 0.0, 1.0)), eye = normalize(CAMERA_POSITION_WORLD - at);
	vec3 p = vec3(at.x, max(at.y, 0.10), at.z);
	vec3 a = gi_light(p + z_ * 0.12, z_), b = gi_light(p - z_ * 0.12, -z_);
	ALBEDO = c * (gi_on < 0.5 ? vec3(0.3) : mix(b, a, wood ? 0.5 : smoothstep(-0.10, 0.10, d.z - leaf.z))) * (wood ? 0.8 : 0.55);
}
