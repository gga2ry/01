shader_type canvas_item;
render_mode unshaded;
// The reflected prop is a vertical mirror of the actual print. Sample
// only its own rectangle, even under a passing wave.
uniform vec4 region;
uniform float phase;
uniform float splash=0.;
varying float opacity;
void vertex(){ opacity=COLOR.a; }
void fragment(){
	vec2 u=(UV-region.xy)/region.zw;
	float wave=sin(TIME*2.4+u.y*15.+phase);
	u.x+=.012*wave+(.009+.08*splash)*sin(u.y*62.+TIME*4.);
	u.y+=.008*sin(u.x*20.+TIME*1.9+phase);
	vec4 ink=texture(TEXTURE,region.xy+clamp(u,.002,.998)*region.zw);
	vec3 reflected=mix(ink.rgb,vec3(.09,.48,.55),.30);
	reflected+=.14*smoothstep(.87,1.,sin(u.y*57.+wave*2.+TIME*2.));
	COLOR=vec4(reflected,ink.a*opacity*.92*smoothstep(0.,.1,min(u.y,1.-u.y)));
}
