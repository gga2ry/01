shader_type canvas_item;
render_mode unshaded;
uniform float fill;

void fragment() {
	// Keep the striped cup still. Slide only the original corn up behind its scalloped rim.
	vec2 local=UV/TEXTURE_PIXEL_SIZE-vec2(581.,530.);
	float x=(local.x-182.)/175.;
	float edge=abs(fract((local.x-181.)/56.+.5)-.5)*2.;
	float rim=154.-24.*x*x+19.*(1.-sqrt(1.-edge*edge));
	float back=139.-40.*sqrt(max(0.,1.-x*x));
	vec4 inside=vec4(.32,.09,.03,smoothstep(back-2.,back,local.y));
	inside.a*=1.-smoothstep(.93,.98,abs(x));
	inside.rgb*=.3+.7*smoothstep(0.,6.,local.y-back);
	vec4 popcorn=texture(TEXTURE,UV-vec2(0.,165.*(1.-fill))*TEXTURE_PIXEL_SIZE);
	popcorn.a*=step(165.*(1.-fill),local.y);
	vec4 kernels=mix(inside,popcorn,popcorn.a);
	vec4 cup=COLOR;
	float lip=smoothstep(rim-1.,rim+2.,local.y);
	cup.rgb*=.18+.82*smoothstep(rim+1.,rim+6.,local.y);
	COLOR=mix(kernels,cup,lip);
}
