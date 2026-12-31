shader_type canvas_item;
render_mode unshaded;

uniform vec2 peak;
uniform float travel;
uniform bool contact=false;

float glint(vec2 p) {
	p=abs(p);
	float star=exp(-.12*dot(p,p))*.53+exp(-.36*(p.x+p.y)-.54*p.x*p.y)*1.25;
	return star*(1.-smoothstep(4.,8.,length(p)));
}

void fragment(){
	if (contact) {
		COLOR=vec4(1.,.92,.66,COLOR.a*glint((UV-.5)*16.));
	} else {
		// Feather the actual silhouette, no screen copy or hard stroke.
		float coverage=textureLod(TEXTURE,UV,1.7).r;
		float edge=4.*coverage*(1.-coverage);
		float ray=UV.x+.28*UV.y-1.9*travel+.3;
		float sheen=exp(-60.*ray*ray);
		float breath=.87+.13*sin(TIME*2.5);
		float star=glint(UV/TEXTURE_PIXEL_SIZE-peak)*breath;
		float alpha=(.08*coverage+.53*edge)*breath+.24*sheen*coverage;
		vec3 warm=mix(vec3(1.,.52,.055),vec3(1.,.94,.64),smoothstep(.21,.81,coverage));
		COLOR=vec4(mix(warm,vec3(1.,1.,.89),clamp(star,0.,1.)),clamp(alpha+star,0.,1.));
	}
}
