shader_type canvas_item;
render_mode unshaded;
// Sweep the fan's three red blades behind its fixed metal grill.
uniform float phase=0.;
uniform float speed=0.;
void fragment(){
	vec2 p=UV*1254.-vec2(998.,553.);
	vec2 q=vec2((p.x+.34*p.y)/88.,p.y/113.);
	float r=length(q);
	vec3 ink=COLOR.rgb;
	if (r<1.08 && r>.22){
		float a=atan(q.y,q.x);
		float edge=smoothstep(.22,.31,r)*(1.-smoothstep(.89,1.08,r));
		float lobe=smoothstep(-.27,.24,cos(3.*(a-phase-.62*r)));
		vec3 fan=mix(vec3(.03,.24,.25),vec3(.97,.19,.09)+.08*cos(phase+a),lobe);
		// Retain the original black wires, bright hub and outer rim.
		float spokes=smoothstep(.04,.15,max(max(ink.r,ink.g),ink.b));
		COLOR.rgb=mix(ink,fan,edge*speed*spokes);
	}
}
