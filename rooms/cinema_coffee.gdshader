shader_type canvas_item;
render_mode unshaded;
uniform vec3 levels;
uniform int chosen = -1;
void fragment(){
	// Measured on the three inner glass walls. Bow the fill to the curved
	// bases and preserve the printed reflections on the fronts of the jugs.
	vec2 p=UV*vec2(1672.,941.);
	int i=p.x<625.?0:(p.x<1130.?1:2);
	vec3 cx=vec3(318.,839.,1344.);
	vec3 half_width=vec3(155.,153.,149.);
	vec3 top=vec3(247.,358.,508.);
	float dx=(p.x-cx[i])/half_width[i];
	float curve=sqrt(max(0.,1.-dx*dx));
	float bottom=734.+13.*curve;
	float y=734.-(734.-top[i])*levels[i];
	float body=(1.-smoothstep(.979,1.0,abs(dx)))*step(.005,levels[i]);
	body*=smoothstep(y-10.*curve-1.,y-10.*curve+1.,p.y)*(1.-smoothstep(bottom-2.,bottom,p.y));
	vec3 col=COLOR.rgb;
	vec3 brew=mix(vec3(.165,.061,.034),vec3(.51,.204,.056),dx*dx);
	brew=mix(brew,vec3(.79,.40,.12),1.-smoothstep(y+6.*curve,y+11.*curve+1.,p.y));
	brew+=vec3(.31,.25,.2)*smoothstep(.83,1.,col.b);
	col=mix(col,brew,body*.96);
	if(chosen==i){
		vec2 delta=p-vec2(cx[i],(top[i]+734.)*.5);
		vec2 r=delta/vec2(240.,(734.-top[i])*.65+40.);
		col+=max(0.,1.-dot(r,r))*vec3(.60,.39,.05)*(.94+.06*sin(TIME*6.));
	}
	COLOR.rgb=col;
}
