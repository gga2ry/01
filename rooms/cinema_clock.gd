extends RefCounted
## Two ringing bells release the escapement together. Their sound decays
## with their swing, and each can be struck again to sustain its note.
const VIEW := Rect2(112,63,1440,810)
const FRAMES := [Rect2(71,22,499,593),Rect2(800,7,281,632),
	Rect2(74,677,498,565),Rect2(657,663,542,581)]
const CHIMES := [Vector2(434,135),Vector2(1230,135)]
const STARS := [Vector2(692,622),Vector2(968,622)]
const BOB := Vector2(832,640)
const PERCH := Vector2(832,442)
const SILL := Vector2(832,390)
const RESONANCE := 4.8
var g
var stage:Control
var bells:Array[Control]
var lights:Array[Control]
var swings:Array[Tween]
var pendulum:Control
var bird:Control
var singing:Control
var beat:Tween
var call_bird:Tween
var releasing:bool
var masks:Dictionary

func _init(game):
	g=game

func _part(id:int,at:Vector2,size:Vector2,pivot:Vector2,cb:Callable,label:String) -> TextureRect:
	var atlas=AtlasTexture.new()
	atlas.atlas=g.texture("tower_parts")
	atlas.region=FRAMES[id]
	var sprite=g.picture(stage,atlas,Rect2(at-pivot,size))
	sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.pivot_offset=pivot
	# The mask follows the exact ink of the rotated pendulum and bells.
	if not masks.has(id):
		var mask=BitMap.new()
		mask.create_from_image_alpha(atlas.get_image(),.25)
		masks[id]=mask
	var hit=g.hotspot(sprite,Rect2(Vector2.ZERO,size),cb,label)
	hit.mask=masks[id]
	hit.item_target=false
	return sprite

func detail():
	stage=g.box(g.canvas,g.FULL)
	var art=g._photo(stage,"tower_room",VIEW)
	art.mouse_filter=Control.MOUSE_FILTER_STOP
	bells.clear()
	lights.clear()
	swings.clear()
	beat=null
	call_bird=null
	releasing=false
	for i in 2:
		var bell=_part(0,CHIMES[i],Vector2(294,350),Vector2(147,39),_strike.bind(i),"Bell"+str(i))
		bells.append(bell)
		swings.append(null)
		var light=_halo(STARS[i],53.)
		light.visible=_done()
		lights.append(light)
	pendulum=_part(1,Vector2(832,472),Vector2(111,247),Vector2(55,16),_push,"Pendulum")
	bird=_part(2,SILL,Vector2(123,139),Vector2(61,139),_wake,"SleepingBird")
	singing=_part(3,PERCH,Vector2(222,238),Vector2(111,238),_wake,"Cuckoo")
	singing.visible=_done()
	bird.visible=not _done()
	if _done(): _swing()
	else: _breathe()

func _done() -> bool:
	return g.state.get("clocktower",false)

func _breathe():
	var rest=bird.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	rest.tween_property(bird,"scale",Vector2(1.015,.965),1.15)
	rest.tween_property(bird,"scale",Vector2.ONE,1.15)

func _halo(at:Vector2,d:float):
	var light=g.add_view(stage,ColorRect.new(),Rect2(at-Vector2.ONE*d*.5,Vector2.ONE*d))
	light.pivot_offset=light.size*.5
	light.material=ShaderMaterial.new()
	light.material.shader=preload("res://rooms/dream_glow.gdshader")
	light.material.set_shader_parameter("hue",Color("#ffe495"))
	return light

func _flash(at:Vector2):
	var glint=_halo(at,78.)
	var flash=glint.create_tween().set_parallel()
	flash.tween_property(glint,"scale",Vector2.ONE*1.75,.47)
	flash.tween_property(glint,"modulate:a",0.,.47)
	flash.chain().tween_callback(glint.queue_free)

func _strike(i:int):
	if releasing: return
	g.fx("bell",-5 if i==0 else -9)
	var bell=bells[i]
	if swings[i] and swings[i].is_valid(): swings[i].kill()
	var swing=bell.create_tween().set_trans(Tween.TRANS_SINE)
	swings[i]=swing
	var direction=1 if i==0 else -1
	for n in 12:
		var amplitude=.29*(1.-n/13.)
		swing.tween_property(bell,"rotation",direction*amplitude,RESONANCE/13.)
		direction*= -1
	swing.tween_property(bell,"rotation",0.,RESONANCE/13.)
	swing.tween_callback(_silence.bind(i))
	# A spark from the clapper lands on its matching gold inlay.
	var note=_halo(CHIMES[i]+Vector2(0,281),42.)
	var flight=note.create_tween().set_trans(Tween.TRANS_SINE)
	flight.tween_property(note,"position",STARS[i]-Vector2(21,21),.34)
	flight.tween_callback(note.queue_free)
	flight.tween_callback(_flash.bind(STARS[i]))
	lights[i].show()
	if _done():
		_sing()
	elif lights[1-i].visible:
		_flash(BOB)
		_prompt()
	else:
		_nod(direction)

func _silence(i:int):
	if _done(): return
	lights[i].hide()
	if beat and beat.is_valid(): beat.kill()
	pendulum.self_modulate=Color.WHITE

func _prompt():
	if beat and beat.is_valid(): beat.kill()
	beat=pendulum.create_tween().set_loops()
	beat.tween_property(pendulum,"self_modulate",Color(1.35,1.5,1.45),.38)
	beat.tween_property(pendulum,"self_modulate",Color.WHITE,.38)

func _nod(direction:int):
	var nod=bird.create_tween().set_trans(Tween.TRANS_SINE)
	nod.tween_property(bird,"rotation",direction*.17,.17)
	nod.tween_property(bird,"rotation",0.,.28)

func _wake():
	if releasing: return
	if _done():
		_sing()
	else:
		g.fx("click")
		_nod(1)
		_flash(BOB)

func _push():
	if releasing: return
	if _done():
		_sing()
		return
	if not lights[0].visible or not lights[1].visible:
		g.fx("knock")
		for i in 2:
			if not lights[i].visible:
				_flash(STARS[i])
				_flash(CHIMES[i]+Vector2(0,274))
		var jam=pendulum.create_tween()
		for angle in [.045,-.045,0.]: jam.tween_property(pendulum,"rotation",angle,.09)
		return
	releasing=true
	g.state.clocktower=true
	g.save()
	_swing()
	_sing()
	var reveal=stage.create_tween()
	reveal.tween_interval(1.5)
	reveal.tween_callback(g.refresh)

func _swing():
	if beat and beat.is_valid(): beat.kill()
	pendulum.self_modulate=Color.WHITE
	beat=pendulum.create_tween().set_trans(Tween.TRANS_SINE)
	beat.tween_property(pendulum,"rotation",.20,.35)
	beat.tween_callback(_tick)

func _tick():
	beat=pendulum.create_tween().set_trans(Tween.TRANS_SINE).set_loops()
	beat.tween_property(pendulum,"rotation",-.20,.7)
	beat.tween_property(pendulum,"rotation",.20,.7)

func _sing():
	if call_bird and call_bird.is_valid(): return
	g.fx("gull")
	bird.hide()
	singing.show()
	if releasing:
		singing.scale=Vector2.ONE*.52
		singing.position=SILL-singing.pivot_offset
	else:
		singing.scale=Vector2(1.,.88)
	call_bird=singing.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	call_bird.tween_property(singing,"scale",Vector2.ONE,.32)
	call_bird.parallel().tween_property(singing,"position",PERCH-singing.pivot_offset,.32)
	for angle in [-.1,.1,0.]:
		call_bird.tween_property(singing,"rotation",angle,.21)
