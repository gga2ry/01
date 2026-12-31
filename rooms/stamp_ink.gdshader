shader_type canvas_item;
render_mode unshaded;
// The uncollected portraits are pale ink on the same printed card.
uniform vec3 collected;
void fragment() {
	vec2 p=UV*vec2(1672.0,941.0);
	int n=p.x<617.?0:(p.x<1047.?1:2);
	if (p.x>206. && p.x<1474. && p.y>220. && p.y<624. && collected[n]<.5) {
		float ink=dot(COLOR.rgb,vec3(.299,.587,.114));
		COLOR.rgb=mix(vec3(.46,.38,.30),vec3(1.,.954,.847),ink);
	}
}
