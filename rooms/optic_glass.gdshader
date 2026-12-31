shader_type canvas_item;
render_mode unshaded;
// A trichrome plate. Each object's density is carried by one colour
// channel; filtering the separations uncovers that channel's drawing.
uniform sampler2D prints: source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 regions[3];
uniform vec4 locations[3];
uniform vec3 filter_ink;
uniform vec3 filled;
uniform float pulse;
void fragment(){
	vec3 density=vec3(0.);
	vec3 paper=COLOR.rgb;
	for(int i=0; i<3; i++){
		vec2 u=(UV-locations[i].xy)/locations[i].zw;
		if(u.x>0. && u.x<1. && u.y>0. && u.y<1.){
			vec4 ink=texture(prints,regions[i].xy+u*regions[i].zw);
			density[i]=ink.a*(1.-filled[i])*(.91-.46*ink.g);
		}
	}
	vec3 sep=paper*(1.-.19*density);
	float contrast=dot(filter_ink,density);
	float strength=dot(filter_ink,vec3(1.));
	float grey=dot(sep,filter_ink);
	vec3 night=mix(sep*vec3(.67,.64,.85),vec3(.04,.05,.11)+grey*(.21+filter_ink*.30),strength);
	vec3 print_colour=mix(vec3(1.,.99,.58),vec3(.66,.24,.07),smoothstep(.56,.93,contrast));
	COLOR.rgb=mix(night,print_colour*(.92+.13*sin(5.*TIME)+pulse),smoothstep(.04,.34,contrast));
}
