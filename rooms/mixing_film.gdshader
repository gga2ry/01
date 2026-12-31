shader_type canvas_item;
render_mode unshaded;
uniform int cut = 0;
uniform float age = 0.;
uniform vec4 area;

float rand_row(float x) { return fract(sin(x*79.41)*414.127); }

void fragment() {
	// Work inside the actual atlas rectangle. Printed characters are
	// stationary throughout, while weather passes in front of the camera.
	vec2 pos = (UV / TEXTURE_PIXEL_SIZE - area.xy)/area.zw;
	vec3 rgb = COLOR.rgb;
	if(cut==2) {
		float light=.38*exp(-17.*abs(age-.17))+.3*exp(-19.*abs(age-.46));
		rgb += vec3(.97,.89,.64)*light;
	}
	if(cut==3) {
		vec2 uv = pos;
		uv.x += pos.y*.238;
		float seed = rand_row(floor(uv.x*117.));
		float motion = fract(1.93*uv.y + 3.71*seed - age*(3.65+1.21*seed));
		float line = 1.-smoothstep(.022,.14,abs(fract(uv.x*117.)-.5));
		float rain = line*(1.-smoothstep(.12,.23,motion))*smoothstep(0.,.02,motion);
		rgb += vec3(.47,.71,.95)*rain*.61;
	}
	if(cut==4) {
		float lit=max(0.,1.-length((pos-vec2(.43,.84))*vec2(1.55,1.15)));
		float flicker=sin(age*13.)*.54 + sin(age*19.)*.36 + sin(age*27.)*.17;
		rgb += vec3(.36,.22,.10)*lit*flicker;
		vec2 sparks = pos;
		sparks.x+=sin(age*4.+pos.y*11.)*.01;
		float seed=rand_row(floor(sparks.x*54.));
		float h=fract(pos.y+seed*4.+age*(.35+.36*seed));
		float dx=abs(fract(sparks.x*54.)-.45)*.0185;
		float dy=abs(h-.52)*.22;
		float ember=1.-smoothstep(.001,.0045,length(vec2(dx,dy)));
		rgb+=vec3(1.,.78,.25)*ember*lit*step(abs(pos.x-.43),.17);
	}
	float edge = dot(pos-.5,pos-.5);
	rgb *= 1.035-.31*edge+.013*sin(floor(age*21.)*4.317);
	COLOR.rgb=rgb;
}
