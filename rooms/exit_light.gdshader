shader_type canvas_item;
render_mode unshaded, blend_add;

// Coordinates on the original painting, before camera movement or scaling.
uniform vec4 handle;
uniform vec2 jamb;
uniform float progress = 1.0;

void fragment() {
	vec2 px = UV / TEXTURE_PIXEL_SIZE;
	vec2 axis = handle.zw - handle.xy;
	vec2 delta = px - handle.xy;
	float t = clamp(dot(delta, axis) / dot(axis, axis), 0.0, 1.0);
	vec2 d = delta - t * axis;
	float r2 = dot(d, d);
	float y = px.y - 0.5 * (handle.y + handle.w);
	float x = abs(px.x - mix(jamb.x, jamb.y, clamp(0.5 + y / 400.0, 0.0, 1.0)));

	// A thin spill from the moving edge of the door spreads from the lock.
	float reach = 195.0 * smoothstep(0.03, 0.78, progress);
	float spill = 1.0 - smoothstep(0.35 * reach, reach + 1.0, abs(y));
	float seam = spill * (exp(-0.24*x*x) + 0.31 * exp(-0.004*x*x));
	// The puppet theatre's bolt passes in front of the door seam.
	seam *= smoothstep(30.0, 85.0, r2);

	// A single reflected glint runs across the metal and settles. Retain
	// the original grain and keep the outlines and keyhole dark.
	float luma = dot(COLOR.rgb, vec3(0.30, 0.59, 0.11));
	float grain = smoothstep(0.04, 0.64, luma) * (1.0 - 0.72 * smoothstep(0.59, 0.96, luma));
	float sheen = exp(-0.0035*r2) * grain;
	vec2 offset = delta - axis * smoothstep(0.24, 0.85, progress);
	float glint = exp(-0.006*dot(offset,offset)) * grain * sin(progress * PI);
	float light = smoothstep(0.0, 0.45, progress);
	vec3 gold = vec3(1.0, 0.58, 0.12);
	vec3 ivory = vec3(1.0, 0.88, 0.57);
	vec3 glow = gold * (0.14 * exp(-0.00045*r2) + 0.70 * sheen);
	glow += ivory * (0.88 * seam + 1.18 * glint);
	COLOR = vec4(glow, light);
}
