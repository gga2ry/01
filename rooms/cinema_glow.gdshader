shader_type canvas_item;
render_mode unshaded;

uniform float travel;
uniform bool contact=false;

void fragment(){
	if (contact) {
		COLOR=vec4(1.,.92,.66,COLOR.a*pow(1.-smoothstep(0.,.5,length(UV-.5)),2.));
	} else {
		// Feather the actual silhouette, no screen copy or hard stroke.
		float coverage=textureLod(TEXTURE,UV,1.7).r;
		float edge=4.*coverage*(1.-coverage);
		float ray=UV.x+.28*UV.y-1.9*travel+.3;
		float sheen=exp(-60.*ray*ray);
		float breath=.87+.13*sin(TIME*2.5);
		float alpha=(.08*coverage+.53*edge)*breath+.24*sheen*coverage;
		vec3 warm=mix(vec3(1.,.52,.055),vec3(1.,.94,.64),smoothstep(.21,.81,coverage));
		COLOR=vec4(warm,clamp(alpha,0.,1.));
	}
}
