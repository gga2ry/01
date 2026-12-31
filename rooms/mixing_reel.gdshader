shader_type canvas_item;
render_mode unshaded;
uniform float roll = 0.;
uniform float level = 0.;

void fragment() {
	vec2 sz = vec2(1586.,992.);
	vec2 p = UV * sz;
	vec2 hub = p.x<243. ? vec2(134.,254.) : vec2(357.,254.);
	vec2 d = p-hub;
	float r = length(d);
	// Transport the two printed spools inside the fixed rim.
	if (r<89.) {
		float angle = roll * (p.x<243. ? 2.4 : 2.1);
		float c = cos(angle);
		float s = sin(angle);
		vec2 q = hub + mat2(vec2(c,s),vec2(-s,c))*d;
		COLOR.rgb=mix(textureLod(TEXTURE,q/sz,0.).rgb,COLOR.rgb,smoothstep(83.,89.,r));
	}
	vec2 lamp = (p-vec2(246.,401.))/vec2(27.);
	COLOR.rgb+=vec3(1.,.47,.09)*max(0.,1.-dot(lamp,lamp))*level;
}
