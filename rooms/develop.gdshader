shader_type canvas_item;
render_mode unshaded;

uniform sampler2D emulsion : filter_linear, repeat_disable;
uniform sampler2D prior : filter_linear, repeat_disable;
uniform float dye = 1.0;
uniform vec2 finger = vec2(-1.0);
uniform float wave = 1.0;
uniform float finish = 0.0;

void fragment() {
	vec2 aspect = vec2(1.7777778,1.0);
	vec2 delta = (UV - finger) * aspect;
	float distance_to_touch = length(delta);
	float front = distance_to_touch - 0.39 * wave;
	float wet = (1.0 - wave) * (1.0 - smoothstep(0.0, 0.18, abs(front)));
	float ripple = wet * sin(58.0 * front);
	vec2 uv = UV + 0.004 * delta / max(0.001, distance_to_touch) * ripple / aspect;
	vec3 print_ink = texture(TEXTURE,clamp(uv,vec2(0.001),vec2(0.999))).rgb;
	float negative = 1.0 - dot(print_ink, vec3(0.30, 0.59, 0.11));
	vec3 silver = mix(vec3(0.075,0.075,0.09),vec3(0.91,0.9,0.86),negative);
	// Fine silver grain and a warm, feathered boundary of developing dye.
	float grain = fract(52.982 * fract(dot(floor(UV * vec2(1672.,941.)), vec2(.0671,.00584)))) - .5;
	silver += grain * .055;
	float spread = smoothstep(0., .52, dye - min(.44, distance_to_touch * 1.55));
	float amount = mix(texture(prior,UV).r, texture(emulsion,UV).r, spread);
	float wash = smoothstep(0., 1., finish * 1.35 - 0.35 * UV.x);
	float reveal = mix(amount,1.,wash);
	vec3 develop = mix(silver,print_ink,reveal);
	float line = (1.0 - smoothstep(0.0, .45, abs(reveal - .49))) * .11;
	float shine = (1.0 - smoothstep(0.,.036,abs(front))) * wet;
	float sweep = 1.0 - smoothstep(0.,.19,abs(UV.x + UV.y*.16 - 1.58*finish + .21));
	develop += vec3(1.,.88,.64) * (line + .25*shine + .11*sweep);
	develop += vec3(.50,.84,1.) * (.07*ripple + .05*wet);
	COLOR.rgb = develop;
}
