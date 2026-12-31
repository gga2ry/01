extends Node2D
## A light matte made from the same hit test as the cursor. Keep it local
## to the button so it follows the print when zooming, panning or rotating.
const LIGHT = preload("res://rooms/cinema_glow.gdshader")
const PAD := 8
var sweep:Tween

func _init(target:Button):
	var span=maxf(target.size.x,target.size.y)
	var pitch=span/clampf(span*.25,40.,84.)
	var cells=Vector2i((target.size/pitch).ceil())
	var matte=Image.create(cells.x+2*PAD,cells.y+2*PAD,false,Image.FORMAT_R8)
	var peak=Vector2.ZERO
	var best=-INF
	for y in cells.y:
		for x in cells.x:
			if target._has_point((Vector2(x,y)+Vector2(.5,.5))*pitch):
				matte.set_pixel(x+PAD,y+PAD,Color.WHITE)
				if x*.65-y>best:
					best=x*.65-y
					peak=Vector2(x+PAD,y+PAD)+Vector2(.5,.5)
	matte.generate_mipmaps()
	var light=Sprite2D.new()
	light.texture=ImageTexture.create_from_image(matte)
	light.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	light.centered=false
	light.position=-Vector2.ONE*PAD*pitch
	light.scale=Vector2.ONE*pitch
	material=ShaderMaterial.new()
	material.shader=LIGHT
	material.set_shader_parameter("peak",peak)
	light.use_parent_material=true
	add_child(light)

func reveal():
	if sweep and sweep.is_valid(): sweep.kill()
	material.set_shader_parameter("travel",0.)
	sweep=create_tween()
	sweep.tween_method(func(t): material.set_shader_parameter("travel",t),0.,1.,.84)

# Trigger on accepted clicks and taps only. A pan or cancelled press never
# reaches here, and both useful and unrelated items get the same glimmer.
static func contact(pointer:CanvasLayer,target:Button):
	if not target.item_target: return
	var flash=ColorRect.new()
	flash.mouse_filter=Control.MOUSE_FILTER_IGNORE
	flash.size=Vector2(68,68)
	flash.pivot_offset=flash.size*.5
	flash.position=pointer.tip_position-flash.pivot_offset
	flash.material=ShaderMaterial.new()
	flash.material.shader=LIGHT
	flash.material.set_shader_parameter("contact",true)
	flash.z_index=4
	pointer.add_child(flash)
	flash.scale=Vector2.ONE*.34
	var fade=flash.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fade.tween_property(flash,"scale",Vector2.ONE,.3)
	fade.tween_property(flash,"modulate:a",0.,.26).set_delay(.04)
	fade.chain().tween_callback(flash.queue_free)
