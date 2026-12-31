shader_type canvas_item;
render_mode unshaded;

uniform float span = 0.0;
uniform bool ink = false;
uniform bool beacon = false;
uniform vec4 hue : source_color = vec4(1.0);

void fragment() {
	// Each ribbon is 28 pixels wide, irrespective of its length.
	if (span > 0.0) {
		float d = abs(UV.y - 0.5) * 28.;
		if (ink) {
			float core = 1.0 - smoothstep(1.7, 3.1, d);
			float light = exp(-0.18 * d);
			COLOR = vec4(mix(vec3(1., .55, .08), vec3(1., .97, .71), core), max(core, .85 * light));
		} else {
			float x = (UV.x - .5) * span;
			float dash = 1.0 - smoothstep(4.5, 6., abs(mod(x + 9., 18.) - 9.));
			float core = 1.0 - smoothstep(1.1, 2.4, d);
			COLOR = vec4(.69, .89, 1., .92 * core * dash + .08 * exp(-.18 * d));
		}
	} else {
		float r = length(UV - .5) * 2.;
		float pulse = .5 + .5 * sin(TIME * 3.);
		float alpha = .87 * pow(max(1. - r, 0.), 2.);
		if (beacon) {
			float ring = abs(r - .55 - .08 * pulse);
			alpha += (.74 - .49 * pulse) * (1. - smoothstep(.009, .04, ring));
		}
		COLOR = vec4(hue.rgb, alpha * hue.a);
	}
}
