shader_type canvas_item;
render_mode unshaded;
uniform float bend = 0.0;
void fragment(){
	vec2 local=(UV*vec2(1254.)-vec2(944.,363.))/vec2(303.,225.);
	local.y=.5+(local.y-.5)*1.17+sin(local.x*7.9)*.079*bend;
	COLOR=texture(TEXTURE,(local*vec2(303.,225.)+vec2(944.,363.))/1254.);
	if(local.y<0.||local.y>1.) COLOR.a=0.;
}
