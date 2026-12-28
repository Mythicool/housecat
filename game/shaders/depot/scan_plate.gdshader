shader_type spatial;
render_mode unshaded;
// The bones run from tail to nose, in the cat's own metres. The gold dot is the actual bell.
uniform vec4 bones[32];
uniform vec2 skull;
uniform vec2 bell;
uniform float lit = 1.0;
uniform int item = 0;
float capsule(vec2 p,vec2 a,vec2 b) {
	vec2 v=b-a;
	return length(p-a-v*clamp(dot(p-a,v)/max(.000001,dot(v,v)),0.0,1.0));
}
void fragment() {
	vec2 p=(UV-.5)*vec2(.92,.57);
	float aa=clamp(length(fwidth(p)),.0006,.02);
	vec2 grid=abs(fract(p*20.0-.5)-.5);
	float g=1.0-smoothstep(.01,.01+aa*10.0,min(grid.x,grid.y));
	vec3 screen=vec3(.005,.026,.049)+g*vec3(.002,.017,.026);
	float d=1.0;
	float glow=1.0;
	float spot=1.0;
	if(item==1) {
		for(int i=0;i<32;i++) {
			vec4 bone=bones[i];
			float b=capsule(p,bone.xy,bone.zw);
			float radius = i<6 ? .006 : (i>=19 ? .003 : .004);
			d=min(d,min(b-radius,length(p-bone.xy)-radius*1.27));
			glow=min(glow,b-(i<6 ? .028 : .009));
		}
		vec2 face=p-skull;
		float head=length(face*vec2(1.0,1.10));
		float lid=length(face-vec2(.021,-.012));
		d=min(d,max(abs(head-.055)-.011,.016-lid));
		d=min(d,abs(lid-.014)-.004);
		glow=min(glow,head-.06);
		spot=length(p-bell);
	} else if (item==2) {
		vec2 r=abs(p);
		d=abs(max(r.x-.21,r.y-.14))-.005;
		d=min(d,abs(max(r.x-.04,r.y-.14))-.004);
		d=min(d,capsule(p,vec2(-.21,-.14),vec2(-.27,-.22))-.005);
		d=min(d,capsule(p,vec2(.21,-.14),vec2(.27,-.22))-.005);
		glow=d;
	} else {
		vec2 r=abs(p);
		d=max(abs(r.x-.28)-.003,abs(r.y-.12)-.038);
		d=min(d,max(abs(r.x-.245)-.038,abs(r.y-.158)-.003));
		d=min(d,max(abs(r.y-.065*sin(TIME*3.2))-.002,r.x-.25));
		glow=d;
	}
	float trace=1.0-smoothstep(-aa*.35,aa*.6,d);
	screen+=vec3(.02,.23,.35)*exp(-45.0*max(0.0,glow));
	screen+=vec3(.51,1.29,1.51)*trace;
	screen+=vec3(2.4,.78,.04)*(1.0-smoothstep(.008,.011+aa,spot));
	screen*=1.0-.12*sin(842.0*UV.y)*clamp(1.0-fwidth(UV.y)*160.0,0.0,1.0);
	ALBEDO=screen*lit;
}
