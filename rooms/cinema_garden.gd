extends RefCounted
## Every pour splits in two. The outer geraniums share their shower with the
## centre. A wide spray over the middle reaches both edges of the rail.
const VIEW := Rect2(112,63,1440,810)
const WINK = preload("res://rooms/garden_wink.gdshader")
const SPOUT := Vector2(646,383)
const BLOOMS := [Vector2(761,473),Vector2(1052,473),Vector2(1343,473)]
const NEED := [2,3,1]
const PAIRS := [[0,1],[0,2],[1,2]]
const DANCE := [2,0,1,2]
const HOME := Vector2(1070,220)
const CELLS := [Rect2(40,64,458,390),Rect2(538,64,456,390),Rect2(1035,64,458,390),
	Rect2(76,514,387,471),Rect2(573,514,387,471),Rect2(1130,568,272,398)]
var g
var panel: Control
var eyes: ShaderMaterial
var flowers: Array[Control]
var drops: Array
var bee: Control
var action: Tween
var water: Array
var step: int

func _init(game):
	g=game

func detail():
	panel=g.box(g.canvas,g.FULL)
	var art=g._photo(panel,"garden",VIEW)
	art.mouse_filter=Control.MOUSE_FILTER_STOP
	eyes=ShaderMaterial.new()
	eyes.shader=WINK
	art.material=eyes
	flowers.clear()
	drops.clear()
	action=null
	water=g.state.get("garden_water",[0,0,0])
	step=g.state.get("garden_step",0)
	for i in 3:
		var flower=_sprite(i,BLOOMS[i]-Vector2(0,20),Vector2(227,194))
		flower.pivot_offset=Vector2(113,155)
		flower.visible=water[i]==NEED[i]
		flowers.append(flower)
		var row=[]
		for j in NEED[i]:
			var center=Vector2(746+298*i+41*(j-(NEED[i]-1)*.5),710)
			row.append(_sprite(5,center,Vector2(34,50)))
		drops.append(row)
		var hit=g.hotspot(panel,Rect2(BLOOMS[i]-Vector2(124,119),Vector2(248,443)),
			_tap.bind(i),"Geranium"+str(i))
		hit.item_target=false
		hit.mouse_entered.connect(_preview.bind(i,true))
		hit.mouse_exited.connect(_preview.bind(i,false))
	g.hotspot(panel,Rect2(206,244,453,387),_gentleman,"Gardener").item_target=false
	bee=g.box(panel,Rect2(HOME-Vector2(65,79),Vector2(130,158)))
	bee.pivot_offset=bee.size*.5
	for i in 2:
		_sprite(3+i,bee.pivot_offset,bee.size,bee)
	_face(false)
	g.hotspot(bee,Rect2(Vector2.ZERO,bee.size),_replay,"GardenBee").item_target=false
	bee.visible=water==NEED
	_refresh()
	if bee.visible:
		if _done(): _face(true)
		elif step==0: _dance()

func _sprite(id:int,center:Vector2,size:Vector2,parent=null) -> TextureRect:
	var tex=AtlasTexture.new()
	tex.atlas=g.texture("garden_sprites")
	tex.region=CELLS[id]
	var icon=g.picture(parent if parent else panel,tex,Rect2(center-size*.5,size))
	icon.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.pivot_offset=size*.5
	return icon

func _done() -> bool:
	return g.state.get("garden",false)

func _locked() -> bool:
	return action and action.is_valid() and action.is_running()

func _face(smile:bool):
	bee.get_child(0).visible=not smile
	bee.get_child(1).visible=smile

func _refresh():
	for i in 3:
		for j in NEED[i]:
			var drop=drops[i][j]
			drop.visible=water!=NEED
			drop.self_modulate=Color.WHITE if j<water[i] else Color("#50291885")
	if water==NEED and not _done():
		# Only the collected pollen is shown. Unvisited flowers stay secret.
		var track=panel.get_node_or_null("Pollen")
		if track: track.free()
		track=g.box(panel,g.FULL)
		track.name="Pollen"
		for j in DANCE.size():
			var at=Vector2(939+74*j,823)
			g.slab(track,Rect2(at-Vector2(31,31),Vector2(62,62)),g.NAVY,g.CREAM,31)
			if j<step: _sprite(DANCE[j],at,Vector2(49,42),track)

func _preview(i:int,on:bool):
	if _locked() or water==NEED: return
	for j in PAIRS[i]:
		for drop in drops[j]:
			drop.scale=Vector2.ONE*(1.15 if on else 1.)

func _tap(i:int):
	if _locked(): return
	if water==NEED:
		_visit(i)
		return
	g.busy=true
	g.fx("pour")
	action=panel.create_tween()
	for j in PAIRS[i]:
		_spray(BLOOMS[j],7)
	action.tween_interval(.47)
	action.tween_callback(_pour.bind(i))
	action.tween_interval(.21)
	action.tween_callback(_arrive)

func _pour(i:int):
	g.busy=false
	for j in PAIRS[i]:
		water[j]+=1
		if water[j]>NEED[j]:
			water[j]=0
			_wink()
			flowers[j].visible=false
			_scatter(BLOOMS[j],5)
			g.fx("knock")
		elif water[j]==NEED[j]:
			g.fx("lamp",-10)
			var f=flowers[j]
			f.visible=true
			f.scale=Vector2.ONE*.24
			f.create_tween().tween_property(f,"scale",Vector2.ONE,.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	g.state.garden_water=water
	g.save()
	_refresh()

func _spray(to:Vector2,count:int):
	for k in count:
		var drop=_sprite(5,SPOUT,Vector2(15,22))
		drop.visible=false
		var dest=to+Vector2(randf_range(-51,51),randf_range(-12,12))
		var tween=drop.create_tween()
		tween.tween_interval(.035*k)
		tween.tween_callback(drop.show)
		tween.tween_method(_arc.bind(drop,SPOUT,dest,74.+dest.distance_to(SPOUT)*.16),0.,1.,.39)
		tween.tween_callback(drop.queue_free)

func _arc(t:float,icon:Control,start:Vector2,end:Vector2,height:float):
	icon.position=start.lerp(end,t)-icon.pivot_offset-Vector2(0,4.*height*t*(1.-t))
	if icon!=bee:
		icon.rotation=(end-start+Vector2(0,4.*height*(2.*t-1.))).angle()-PI*.5

func _scatter(at:Vector2,id:int):
	for k in 9:
		var mote=_sprite(id,at,Vector2(20,28) if id==5 else Vector2(30,26))
		var turn=mote.create_tween().set_parallel()
		var dest=at+Vector2((k-4)*29,randf_range(43,115))
		turn.tween_method(_arc.bind(mote,at,dest,randf_range(66,143)),0.,1.,.54)
		turn.tween_property(mote,"modulate:a",0.,.26).set_delay(.28)
		turn.chain().tween_callback(mote.queue_free)

func _arrive():
	if water!=NEED: return
	bee.visible=true
	bee.position=Vector2(1384,130)
	_dance()

func _fly(to:Vector2,duration:float):
	action.tween_property(bee,"position",to-bee.pivot_offset,duration).set_trans(Tween.TRANS_SINE)

func _alight(i:int):
	g.fx("cup",-11)
	_face(true)
	var swing=flowers[i].create_tween()
	swing.tween_property(flowers[i],"rotation",-.15,.11)
	swing.tween_property(flowers[i],"rotation",0.,.23).set_trans(Tween.TRANS_BACK)

func _dance():
	g.fx("bee")
	action=panel.create_tween()
	_face(false)
	for i in DANCE:
		_fly(BLOOMS[i]-Vector2(0,176),.42)
		action.tween_callback(_alight.bind(i))
		action.tween_interval(.25)
		action.tween_callback(_face.bind(false))
		_fly(BLOOMS[i]-Vector2(0,270),.15)
	_fly(HOME,.36)

func _visit(i:int):
	action=panel.create_tween()
	_face(false)
	_fly(BLOOMS[i]-Vector2(0,176),.26)
	action.tween_callback(_alight.bind(i))
	action.tween_interval(.11)
	if _done():
		_spray(BLOOMS[i],5)
		action.tween_callback(_scatter.bind(BLOOMS[i],i))
		_fly(HOME,.35)
		return
	g.busy=true
	if DANCE[step]!=i:
		action.tween_callback(_mistake.bind(i))
		action.tween_interval(.44)
		action.tween_callback(_dance)
		return
	action.tween_callback(_collect)
	_fly(HOME,.32)
	action.tween_callback(_face.bind(false))
	if step==DANCE.size()-1:
		action.tween_callback(_celebrate.bind(true))

func _mistake(i:int):
	g.busy=false
	g.fx("knock")
	_face(false)
	_scatter(BLOOMS[i]-Vector2(0,80),5)
	var wobble=bee.create_tween()
	for a in [.23,-.23,.1,0.]:
		wobble.tween_property(bee,"rotation",a,.09)
	step=0
	g.state.garden_step=step
	g.save()
	_refresh()

func _collect():
	g.busy=false
	step+=1
	g.state.garden_step=step
	if step==DANCE.size():
		g.state.garden=true
		panel.get_node("Pollen").hide()
	g.save()
	_refresh()

func _wink():
	var blink=panel.create_tween()
	var lid=func(amount:float): eyes.set_shader_parameter("wink",amount)
	blink.tween_method(lid,0.,1.,.11)
	blink.tween_interval(.18)
	blink.tween_method(lid,1.,0.,.13)

func _celebrate(reward:=false):
	g.fx("accept")
	_face(true)
	action=panel.create_tween()
	_fly(Vector2(720,294),.39)
	action.tween_callback(_wink)
	for i in 3:
		action.tween_callback(_scatter.bind(BLOOMS[i],i))
		action.tween_callback(_alight.bind(i))
		action.tween_interval(.13)
	_fly(HOME,.55)
	if reward: action.tween_callback(g.refresh)

func _replay():
	if _locked(): return
	if _done(): _celebrate()
	else: _dance()

func _gentleman():
	if _locked(): return
	_wink()
	if _done():
		g.fx("pour")
		for at in BLOOMS: _spray(at,8)
		action=panel.create_tween()
		_fly(SPOUT+Vector2(110,-176),.5)
		action.tween_callback(_face.bind(false))
		_fly(HOME,.65)
		action.tween_callback(_face.bind(true))
	elif bee.visible:
		_replay()
	else:
		g.fx("pour")
		_spray(SPOUT+Vector2(50,139),5)
		action=panel.create_tween()
		action.tween_interval(.44)
		action.tween_callback(_scatter.bind(SPOUT+Vector2(50,139),5))
