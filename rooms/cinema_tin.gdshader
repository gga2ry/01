shader_type canvas_item;
render_mode unshaded;
uniform vec2 center;
uniform vec3 radii;
uniform vec3 angles;
uniform int focus_ring = -1;

// Keep the same lighting on every metal lip as the enamel rotates.
void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE - center;
	float r = length(p);
	float a = 0.0;
	int ring = -2;
	if (r <= radii.x) { ring = 0; a = angles.x; }
	else if (r <= radii.y) { ring = 1; a = angles.y; }
	else if (r <= radii.z) { ring = 2; a = angles.z; }
	vec2 source = center + mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * p;
	vec4 ink = textureLod(TEXTURE, source * TEXTURE_PIXEL_SIZE, 0.0);
	vec3 d = abs(radii - vec3(r));
	float seam = min(min(d.x,d.y),d.z);
	float facing = clamp(.5 - dot(p,vec2(.25,.42)) / max(r,1.),0.,1.);
	vec3 brass = mix(vec3(.52,.22,.03),vec3(1.,.94,.65),facing);
	if (ring == focus_ring) {
		ink.rgb = mix(ink.rgb,vec3(1.,.90,.63),.12);
		brass = vec3(1.,.95,.69);
	}
	ink.rgb = mix(ink.rgb,vec3(.14,.07,.02),1.-smoothstep(3.,4.6,seam));
	ink.rgb = mix(ink.rgb,brass,1.-smoothstep(1.,2.3,seam));
	COLOR = vec4(ink.rgb, COLOR.a * (1.-smoothstep(443.,450.,r)));
}
