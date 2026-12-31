shader_type canvas_item;
render_mode unshaded;

// Wisps rise from the hot biscuit, then dissipate as the hat fans them.
uniform float breeze = 0.0;

void fragment() {
	float vapor = 0.0;
	float height = 1.0 - UV.y;
	for (int i = 0; i < 3; i++) {
		float phase = float(i) * 2.094;
		float rise = fract(TIME * 0.55 + float(i) / 3.0);
		float x = UV.x - 0.35 - float(i) * 0.12 - 0.3 * height * breeze;
		x += (0.016 + height * 0.025) * sin(height * 10.0 - TIME * 3.3 + phase);
		float r = 1.0 - smoothstep(0.09, 0.43, abs(height - rise));
		vapor += r * (1.0 - smoothstep(0.011, 0.038, abs(x)));
	}
	float fade = smoothstep(0.0, 0.16, height) * (1.0 - smoothstep(0.6,1.0,height));
	vec3 warmth = mix(vec3(0.97, 0.37, 0.12), vec3(1.0, 0.98, 0.87), smoothstep(0.0, 0.65, height));
	COLOR *= vec4(warmth, min(1.0, vapor * 1.25) * fade);
}
