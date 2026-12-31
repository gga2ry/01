extends RefCounted

## Add after the film and before fixed-size controls. Keep the same UV
## coordinates as the painting even when the player zooms or moves the map.
static func install(g, strength:float) -> ShaderMaterial:
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://rooms/roof_light.gdshader")
	mat.set_shader_parameter("strength",strength)
	var layer=g.add_view(g.world,ColorRect.new(),g.FULL)
	layer.name="Evening"
	layer.material=mat
	return mat
