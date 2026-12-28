shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never;
// Only shade the point where the sweeping plane meets the nearest solid surface.
// A depth sample avoids editing fur, cardboard and conveyor materials.
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 origin;
uniform float sweep = 0.0;
void fragment() {
	float z = textureLod(depth_map, SCREEN_UV, 0.0).r;
	vec4 view = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,z,1.0);
	vec3 p = (INV_VIEW_MATRIX*vec4(view.xyz/view.w,1.0)).xyz-origin;
	float d=abs(p.z-sweep);
	float edge=1.0-smoothstep(.58,.65,abs(p.x));
	float stripe=(1.0-smoothstep(.004,.014,d))+.19*exp(-d*28.);
	float hit=stripe*edge*step(-.055,p.y)*step(p.y,1.2);
	vec3 surface=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz-origin;
	float mist=.044*exp(-abs(surface.z-sweep)*15.);
	ALBEDO=vec3(2.15,.026,.005);
	ALPHA=min(1.0,hit+mist);
}
