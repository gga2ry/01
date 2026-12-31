shader_type canvas_item;
render_mode unshaded;
uniform float flash=0.;
uniform float reply=0.;
uniform float ghost=0.;
void fragment(){
	vec2 p=UV*vec2(1672.,941.);
	vec3 col=COLOR.rgb;
	if(ghost>0.){
		// A doubled beacon below the roof. Leave the bird and patch clear.
		vec3 reflection=texture(TEXTURE,UV+vec2(.046,-.006)*ghost).rgb;
		float w=smoothstep(355.,492.,p.y)*(1.-smoothstep(660.,835.,p.y));
		col=mix(col,reflection*vec3(.83,.97,1.),w*.48);
	}
	vec2 lamp=p-vec2(784.,483.);
	float light=exp(-dot(lamp,lamp)/9800.);
	float beam=exp(-abs(lamp.y)/22.-abs(lamp.x)/305.);
	vec2 lens=p-vec2(1035.,165.);
	float glint=exp(-dot(lens,lens)/1870.);
	col+=flash*(light+beam)*vec3(1.2,.86,.33);
	col+=reply*glint*vec3(1.1,1.,.55);
	COLOR.rgb=col;
}
