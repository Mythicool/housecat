// Shared by the visible sky, probe rays and room reflections (Godot and GLSL).
// The two noises shear past one another. WinterClouds uses mip 2 of this field
// for the light reaching the house. Resolve smaller wisps only for the eye.
float cloud_density(vec2 p, float lod) {
	float a = textureLod(cloud_map, p + drift.xy, lod).r;
	float b = textureLod(cloud_map, p * cloud_geometry.w + drift.zw, lod).r;
	return mix(a, b, cloud_band.z);
}

vec3 cloud_light(vec3 clear_sky, vec3 d, vec3 source, float lod, out float through) {
	through = 1.0;
	if (d.y <= 0.01) return clear_sky;
	float haze = smoothstep(0.01, 0.16, d.y);
	vec2 p = d.xz * cloud_geometry.xy / (d.y + cloud_geometry.z);
	float n = cloud_density(p, max(lod, (1.0 - haze) * 1.5));
	// Break up the edges with wind-stretched filaments. Anchor them to
	// the upper layer so the pattern travels continuously across tile seams.
	if (lod < 1.0) {
		vec2 upper = p * cloud_geometry.w + drift.zw;
		float wisp = textureLod(cloud_map, upper * vec2(3.0, 6.0), 0.0).r;
		n += (wisp - 0.5) * 0.21 * haze;
	}
	float bank = smoothstep(cloud_band.x, cloud_band.y, n);
	float overcast = cloud_band.w;
	float cl = mix(bank, 1.0, overcast) * haze;
	through = 1.0 - cl;
	// Look towards the light through the bank. Its thinning edge catches
	// the sun while the thick underside stays blue in its own shadow.
	vec2 path = ((d.y + cloud_geometry.z) * source.xz - (source.y + cloud_geometry.z) * d.xz) * cloud_geometry.xy * 0.22;
	float ahead = cloud_density(p + path, max(lod, 1.5));
	float relief = clamp((n - ahead) * 3.5, -0.55, 0.65);
	float lip = (1.0 - bank) * (1.0 - overcast);
	vec3 ambient = mix(sky_side, sky_up, 0.22 + 0.65 * d.y);
	vec3 lit = ambient * (1.18 - 0.37 * n + 0.26 * relief);
	float toward = clamp(dot(d, source), 0.0, 1.0);
	lit += sun_light * (0.055 + 0.14 * pow(toward, 6.0)) * (0.78 + relief + 0.9 * lip);
	lit += vec3(0.085, 0.12, 0.20) * dark * pow(toward, 14.0) * (0.45 + lip) * (1.0 - overcast);
	return mix(clear_sky, lit, cl);
}
