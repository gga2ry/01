extends RefCounted
## The print and mask share a 16:9 frame. Store the small exposure plate
## rather than a trail of mouse events so long sessions stay inexpensive.
const PRINT = Rect2(112,63,1440,810)
const PROCESS = preload("res://rooms/develop.gdshader")
const WIDTH = 144
const HEIGHT = 81
const COUNT = WIDTH*HEIGHT
const RADIUS = 18.0
var g
var photo:TextureRect
var chemistry:ShaderMaterial
var plate:ImageTexture
var previous:ImageTexture
var mask:PackedByteArray
var exposed:int
var last:Vector2
var dragged:bool
var ripple:Tween
var bloom:Tween
var dirty:bool

func _init(game):
	g=game

func detail():
	g.slab(g.canvas,Rect2(91,42,1482,863),Color("#fff6e2"),Color("#d2bea0"),3,13)
	photo=g._photo(g.canvas,"cast_party",PRINT)
	photo.mouse_filter=Control.MOUSE_FILTER_STOP
	if g.state.get("party",false):
		g.puzzle.street.cast_reactions()
		return
	dragged=false
	dirty=false
	mask=g.state.get("party_mask",PackedByteArray()).duplicate()
	if mask.size()!=COUNT:
		mask.resize(COUNT)
		mask.fill(0)
	exposed=0
	for value in mask:
		if value>=128: exposed+=1
	plate=ImageTexture.create_from_image(_emulsion())
	previous=ImageTexture.create_from_image(_emulsion())
	chemistry=ShaderMaterial.new()
	chemistry.shader=PROCESS
	chemistry.set_shader_parameter("emulsion",plate)
	chemistry.set_shader_parameter("prior",previous)
	chemistry.set_shader_parameter("dye",1.)
	chemistry.set_shader_parameter("wave",1.)
	chemistry.set_shader_parameter("finish",0.)
	photo.material=chemistry
	photo.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	# Project touch input is already converted to mouse events by Godot.
	photo.gui_input.connect(_touch)

func _emulsion() -> Image:
	return Image.create_from_data(WIDTH,HEIGHT,false,Image.FORMAT_R8,mask)

func _touch(event:InputEvent):
	if g.busy or g.state.get("party",false): return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		dragged=event.pressed
		if dragged:
			last=event.position
			g.fx("cloth",-8.)
			previous.update(_emulsion())
			if bloom and bloom.is_valid(): bloom.kill()
			chemistry.set_shader_parameter("dye",0.)
			bloom=photo.create_tween()
			bloom.tween_property(chemistry,"shader_parameter/dye",1.,.5)
			_stroke(last)
		else:
			_store()
	elif event is InputEventMouseMotion and dragged:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_stroke(event.position)
		else:
			dragged=false
			_store()

func _stroke(point:Vector2):
	var pos=point.clamp(Vector2.ZERO,PRINT.size)
	# Interpolate even when a low frame rate skips most of a long swipe.
	var count=maxi(1,ceili(last.distance_to(pos)/65.))
	for i in count:
		_dab(last.lerp(pos,float(i+1)/count)*.1)
	last=pos
	plate.update(_emulsion())
	chemistry.set_shader_parameter("finger",pos/PRINT.size)
	if ripple and ripple.is_valid(): ripple.kill()
	chemistry.set_shader_parameter("wave",0.)
	ripple=photo.create_tween()
	ripple.tween_property(chemistry,"shader_parameter/wave",1.,.73)
	if exposed>=COUNT*.7:
		_finish()
	elif dirty:
		# Keep progress even if the detail is closed during a drag.
		g.state.party_mask=mask.duplicate()

func _dab(center:Vector2):
	var bound=Vector2i(center)
	for y in range(maxi(0,bound.y-24),mini(HEIGHT,bound.y+25)):
		for x in range(maxi(0,bound.x-24),mini(WIDTH,bound.x+25)):
			var d=center.distance_to(Vector2(x+.5,y+.5))
			var value=roundi(255.*(1.-smoothstep(RADIUS-6.,RADIUS+6.,d)))
			var index=y*WIDTH+x
			if value<=mask[index]: continue
			if value>=128 and mask[index]<128: exposed+=1
			mask[index]=value
			dirty=true

func _store():
	if not dirty: return
	dirty=false
	g.save()

func _finish():
	g.busy=true
	dragged=false
	var fade=photo.create_tween().set_trans(Tween.TRANS_SINE)
	g.fx("paper")
	fade.tween_property(chemistry,"shader_parameter/finish",1.,1.05)
	await fade.finished
	g.state.erase("party_mask")
	g.state.party=true
	g.save()
	g.fx("accept")
	g.busy=false
	g.refresh()
