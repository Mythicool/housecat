#ifndef WEB_COLOR
#define WEB_COLOR
// BROWSER VERSION. This renderer hands colours and pictures with `source_color` to a shader as they are written (sRGB), and wants ALBEDO back like that. All shaders of the game think in linear light.
// So every colour is taken with web_lin3 or web_lin4, and the last line is WEB_OUT (WEB_LIGHT does it, too). Values above 1 are allowed.
vec3 web_lin3(vec3 c) { return mix(c / 12.92, pow((max(c, vec3(0.0)) + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec4 web_lin4(vec4 c) { return vec4(web_lin3(c.rgb), c.a); }
vec3 web_srgb(vec3 c) { return mix(c * 12.92, 1.055 * pow(max(c, vec3(1e-6)), vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c)); }
#define WEB_OUT ALBEDO = web_srgb(ALBEDO);
#endif
