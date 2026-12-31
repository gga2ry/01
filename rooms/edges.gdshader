shader_type canvas_item;
render_mode unshaded;

// Atlas UVs, independent of inventory size or camera scale.
uniform bool felt;
void fragment() {
	if (felt) {
		// Separate the fuzzy edge from the low-opacity studio backdrop.
		COLOR.a *= smoothstep(0.365, 0.74, COLOR.a);
	} else {
		// Negative space underneath the brass tube on the atomizer.
		vec2 p = UV / TEXTURE_PIXEL_SIZE;
		if (p.x > 315.0 && p.x < 366.0 && p.y > 137.0 && p.y < 188.0
				&& p.y > min(162.0, 164.0 - (p.x - 334.0) * 0.84)
				&& p.y < 177.0 + (p.x - 315.0) * 0.36) {
			COLOR.a *= 1.0 - smoothstep(0.12,0.40,COLOR.b);
		}
	}
}
