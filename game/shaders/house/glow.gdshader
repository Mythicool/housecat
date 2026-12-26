shader_type spatial;
// Bulbs, white glass and lamp shades. `on` is set by the light module (0 off .. 1 on).
render_mode cull_disabled, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
instance uniform float on : instance_index(2) = 0.0;
uniform vec4 light : source_color = vec4(1.0, 0.8, 0.56, 1.0);
uniform vec4 body : source_color = vec4(0.93, 0.92, 0.9, 1.0);
uniform float strength = 1.0;
uniform float weave = 0.0;          // 1 for cloth and paper
uniform float power = 9.0;          // how bright the surface is, in the units of the lamps
uniform float lit_diffuse = 1.0;    // limit direct light on a lining very close to its own bulb
uniform float reflector_radius = 0.0;
uniform float rib_shadow = 0.0;    // wire hoops inside the folded paper lantern
uniform vec2 linen_bounds = vec2(0.0);  // bottom and top of a tapered linen shade, in local metres
varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

// The inner and outer cloth wind in opposite directions. Follow the
// actual shade instead of the offset UVs so light passes through one weave.
float linen(vec3 p, float t) {
	float theta = atan(p.z, p.x);
	float radius = length(p.xz);
	float warp = theta * (linen_bounds.x > 1.0 ? 828.0 : 540.0);
	float weft = p.y * 3720.0;
	float across = 1.0 - smoothstep(0.9, 3.2, fwidth(warp));
	float along = 1.0 - smoothstep(0.9, 3.2, fwidth(weft));
	float thread = sin(warp + 0.45 * sin(weft * 0.035)) * across;
	float yarn = sin(weft + 0.32 * sin(theta * 17.0)) * along;
	float grain = 1.0 + 0.11 * (thread + yarn) + 0.072 * thread * yarn;
	// Six radial stays at 30, 90, ... degrees, and the doubled fabric at the hems.
	float rib = 1.0 - smoothstep(0.0, 0.010, abs(cos(theta * 3.0)) * radius / 3.0);
	float hem = 1.0 - smoothstep(0.018, 0.075, min(t, 1.0 - t));
	return grain * (1.0 - 0.17 * rib - 0.27 * hem);
}

void fragment() {
	float e = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float w = 1.0;
	float diffuse = 1.0;
	float through = 1.0;
	if (linen_bounds.y > linen_bounds.x) {
		float t = clamp((local_pos.y - linen_bounds.x) / (linen_bounds.y - linen_bounds.x), 0.0, 1.0);
		w = linen(local_pos, t);
		// Let the warm centre show without washing out the edge of the shade.
		float d = (t - 0.56) * 1.85;
		through = (0.25 + 0.18 * e) / (1.0 + 1.8 * d * d);
		diffuse = mix(1.0, 0.065, clamp(on, 0.0, 1.0));
	} else if (reflector_radius > 0.0) {
		// A small enamel shade sees the whole frosted bulb at once.
		// Round off the falloff towards its lip, even close to the socket.
		vec2 r = local_pos.xz / reflector_radius;
		through = 1.0 / (1.0 + 1.65 * dot(r, r));
	} else if (weave > 0.0) {
		float s = clamp(0.0012 / max(fwidth(UV.x), 1e-6), 0.0, 1.0);
		float fold = sin(UV.y * 4200.0);
		w = 1.0 + s * (0.10 * sin(UV.x * 4200.0) + 0.10 * fold);
		if (rib_shadow > 0.0) {
			float hoop = 1.0 - smoothstep(-1.0, -0.58, fold);
			w *= 1.0 - s * rib_shadow * hoop * clamp(on, 0.0, 1.0);
		}
	}
	// The paper lantern runs at 80 percent even at its brightest.
	float response = mix(1.0, lit_diffuse, clamp(on * 1.25, 0.0, 1.0));
	diffuse *= response;
	ALBEDO = body.rgb * w * diffuse;
	ROUGHNESS = mix(0.12, 0.9, weave);
	SPECULAR = 0.4 * response;
	BACKLIGHT = body.rgb * 0.4 * weave * diffuse;
	EMISSION = light.rgb * on * strength * power * mix(0.55 + 0.45 * e, 1.0, weave) * w * through;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec4 irr, rad;
		gi_all(wp, wn, wn, normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), ROUGHNESS, irr, rad);
		IRRADIANCE = irr;
		RADIANCE = rad;
	}
}
