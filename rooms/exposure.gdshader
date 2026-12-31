shader_type canvas_item;
render_mode unshaded, blend_mul;

// On the artwork plane, before the HUD. These coordinates are in illustration
// pixels and therefore travel with the painting during a camera move.
uniform vec3 ambient;
uniform vec3 key_color;
uniform vec2 lamp;
uniform float radius;

void fragment() {
	vec2 d = (UV * vec2(1664.0,936.0) - lamp) / max(radius,1.0);
	float falloff = 1.0 - smoothstep(0.10,1.0,length(d));
	COLOR = vec4(mix(ambient,key_color,falloff),1.0);
}
