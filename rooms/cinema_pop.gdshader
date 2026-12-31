shader_type canvas_item;
render_mode unshaded;
uniform float angle;
uniform float press;

void fragment() {
	vec2 point=UV/TEXTURE_PIXEL_SIZE;
	vec2 knob=point-vec2(press<0.?886.:356.,894.);
	float pushed=abs(press)*(1.-smoothstep(166.,180.,length(knob)));
	vec4 art=texture(TEXTURE,UV+knob*TEXTURE_PIXEL_SIZE*.08*pushed);
	art.rgb*=1.-.24*pushed;
	// A tapered pointer pivots behind the painted brass boss.
	vec2 pos=point-vec2(621.,602.);
	float along=dot(pos,vec2(sin(angle),-cos(angle)));
	float across=dot(pos,vec2(cos(angle),sin(angle)));
	float width=mix(24.,3.,along/427.);
	float edge=max(abs(across)-width,max(along-427.,51.-length(pos)));
	float needle=(1.-smoothstep(-1.,2.,edge))*step(0.,along);
	vec3 enamel=mix(vec3(.14,.02,.01),vec3(.91,.19,.055),smoothstep(-8.,-4.,edge));
	art.rgb=mix(art.rgb,enamel,needle);
	COLOR=art;
}
