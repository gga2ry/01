shader_type canvas_item;
render_mode unshaded;

uniform vec3 painted = vec3(0.0);
uniform vec3 picked = vec3(0.0);
uniform vec4 pigment = vec4(1.0);
uniform vec3 hint = vec3(0.0);
uniform vec3 trial = vec3(0.0);
uniform float strength = 0.0;

// Keep a swatch of the original ink on the left of each unfinished shape.
// The brush edge moves across the existing art, including all printed shading.
vec3 sketch(vec3 ink, vec2 p, vec2 sweep, float done, float test, float key) {
	float edge = mix(sweep.x, sweep.y, done) + 0.08 * p.y +
		4.0 * sin(p.y * 0.11) + 1.7 * sin(p.y * 0.29);
	float unpainted = smoothstep(-1.0, 1.0, p.x - edge) * smoothstep(0.045, 0.16, key);
	float shade = dot(ink, vec3(0.26, 0.61, 0.13));
	vec3 paper = mix(vec3(0.38, 0.35, 0.34), vec3(1.0, 0.99, 0.96), sqrt(shade));
	float smear = 1.0 - smoothstep(65.0, 80.0, p.x - edge);
	vec3 sample_ink = pigment.rgb * (0.7 + 0.5 * shade);
	paper = mix(paper, sample_ink, test * strength * smear);
	return mix(ink, paper, unpainted * smoothstep(0.02, 0.09, shade));
}

// The white paint and the bristles are part of the illustration. Dye their
// midtones without covering the contour ink, raised ridges, or shiny flecks.
vec3 dye(vec3 ink, float amount) {
	float light = dot(ink, vec3(0.3, 0.6, 0.1));
	float gleam = smoothstep(0.975, 1.0, light);
	vec3 wet = mix(pigment.rgb * light, vec3(1.0), 0.48 * gleam);
	return mix(ink, wet, amount * smoothstep(0.22, 0.63, light));
}

void fragment() {
	vec2 p = UV * vec2(1672.0, 941.0);
	vec3 c = COLOR.rgb;
	if (p.x > 852.0 && p.x < 1076.0 && p.y > 235.0 && p.y < 490.0 &&
			(p.y > 266.0 || p.x < 1004.0 + 0.65 * (p.y - 235.0))) {
		c = sketch(c, p, vec2(896.0, 1076.0), painted.x, trial.x, min(c.g - c.b, c.g - c.r + 0.13));
	} else if (p.x > 1164.0 && p.x < 1466.0 && p.y > 260.0 && p.y < 519.0 &&
			p.y < 406.0 + 0.94 * (p.x - 1164.0)) {
		c = sketch(c, p, vec2(1234.0, 1466.0), painted.y, trial.y, min(c.r, c.b) - c.g);
	} else if (p.x > 907.0 && p.x < 1296.0 && p.y > 460.0 && p.y < 751.0) {
		c = sketch(c, p, vec2(968.0, 1296.0), painted.z, trial.z, min(c.r - c.g + 0.07, c.r - c.b - 0.08));
	}
	float loaded = max(max(picked.r, picked.g), picked.b);
	if (p.x > 260.0 && p.x < 720.0 && p.y > 530.0 && p.y < 800.0) {
		vec2 well = (p - vec2(491.0, 719.0)) / vec2(65.5, 57.0);
		well.y += 0.20 * well.x;
		if (loaded > 0.0 && length(well) < 1.0) {
			c = dye(c, 1.0 - smoothstep(0.91, 1.0, length(well)));
		} else {
			// Wet spotlights follow the selected dabs, not the whole palette.
			vec3 dabs = vec3(
				distance(p / vec2(77.0, 52.0), vec2(499.0, 596.0) / vec2(77.0, 52.0)),
				distance(p / vec2(65.0, 61.0), vec2(341.0, 727.0) / vec2(65.0, 61.0)),
				distance(p / vec2(70.0, 62.0), vec2(640.0, 729.0) / vec2(70.0, 62.0)));
			dabs = vec3(1.0) - smoothstep(vec3(0.44), vec3(1.0), dabs);
			float shine = dot(dabs, picked) * (0.19 + 0.10 * sin(5.0 * TIME));
			c = mix(c, vec3(1.0), shine + dot(dabs, hint) * strength * 0.75);
		}
	}
	if (loaded > 0.0 && p.x > 798.0 && p.x < 877.0 && p.y > 278.0 && p.y < 364.0) {
		vec2 delta = p - vec2(810.0, 350.0);
		float u = dot(delta, vec2(0.68, -0.73)) / 94.5;
		float v = dot(delta, vec2(0.73, 0.68));
		float width = 14.0 * (1.0 - u) + 14.8 * sin(3.14159 * pow(max(u, 0.0), 0.78)) + 1.6 * sin(6.0 * u);
		float bend = (1.4 + 4.6 * u) * (1.0 - smoothstep(0.80, 1.02, u));
		float bristles = smoothstep(0.02, 0.07, u) * (1.0 - smoothstep(width - 1.3, width, abs(v - bend)));
		c = dye(c, bristles);
	}
	COLOR.rgb = c;
}
