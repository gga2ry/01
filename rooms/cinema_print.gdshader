shader_type canvas_item;
render_mode unshaded;
// Restore warm red, golden and ocean inks directly on the original drawing.
// The tint of untouched paper stays neutral when all three are restored.
uniform vec3 ink = vec3(0.);
uniform int lit = 31;
void fragment(){
	vec3 c=COLOR.rgb;
	float gray=dot(c,vec3(.299,.587,.114));
	float sea=smoothstep(-.05,.16,c.b-c.r);
	float red=1.-smoothstep(.33,.75,c.g/max(.01,c.r));
	float amount=mix(mix(ink.z,ink.y,red),ink.x,sea);
	vec3 mono=vec3(.06,.048,.04)+vec3(.94,.92,.88)*gray;
	c=mix(mono,c,amount);
	if (lit!=31) {
		float x=UV.x*1672.;
		float center[5]={161.,511.,852.,1187.,1490.};
		float spot=0.;
		for (int j=0; j<5; j++) {
			if ((lit & (1<<j))!=0) {
				float r=abs(x-center[j])/(123.+110.*UV.y);
				spot=max(spot,1.-smoothstep(.54,1.12,r));
			}
		}
		c=mix(c*vec3(.23,.28,.42),c,spot);
	}
	COLOR.rgb=c;
}
