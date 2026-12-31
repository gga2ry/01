shader_type canvas_item;
render_mode unshaded;
void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	COLOR.rgb*=1.-.28*smoothstep(.46,.97,r);
	COLOR.a*=1.-smoothstep(.88,.97,r);
}
