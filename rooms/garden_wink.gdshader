shader_type canvas_item;
uniform float wink = 0.;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	// Close the painted eyelid locally. Clamp the source to the red enamel
	// immediately above and below the eye, away from the rim and spout.
	vec2 p = UV * vec2(1672.,941.);
	vec2 d = p - vec2(350.,437.);
	if (abs(d.x) < 17. && abs(d.y) < 22.) {
		p.y = 437. + clamp(d.y * (1. + 4.5 * wink), -22., 22.);
	}
	COLOR = texture(TEXTURE,p / vec2(1672.,941.)) * tint;
}
