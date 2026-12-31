extends RefCounted
## Five optical tricks share the original props and their silhouettes.
## Scenes use viewport coordinates; the card clips the enlarged paintings.
const VIEW := Rect2(112,63,1440,810)
const CREAM := Color("#fff4d8")
const GOLD := Color("#ffce59")
const INK := Color("#171928")
const WATER = preload("res://rooms/optic_water.gdshader")
const GLASS = preload("res://rooms/optic_glass.gdshader")
# Hat, lemon, glasses, moustache, popcorn, cup, lighthouse, medal, sailboat.
const REGIONS := [
	Rect2(31,126,401,204),Rect2(470,69,305,309),Rect2(834,136,384,177),
	Rect2(34,537,399,154),Rect2(471,429,299,355),Rect2(840,485,382,261),
	Rect2(119,812,218,398),Rect2(506,817,229,394),Rect2(840,821,364,385)]
const RACK := [6,0,4,3,5,1,8,2,7]
const LAYERS := [1,0,2,3,4,5,6,7,8]
const PORTRAIT := [0,1,2,3]
const BANK := [[6,0,8,5],[7,8,5,1],[5,4,6,0]]
const FALSE_IMAGE := [2,0,3]
const SUBSTITUTES := [7,1,3]
const FILTERS := [Color("#ec5943"),Color("#44b793"),Color("#5a89f6")]
const HIDDEN := [6,8,5]
const GLINTS := [Vector2(536,283),Vector2(1083,370),Vector2(810,571)]
const NOSE := Vector2(825,434)
const PORTALS := [Vector2(1064,616),Vector2(1113,413),Vector2(1241,140),Vector2(675,378)]
var g
var stage:Control
var id:String
var key:String
var step:int
var props:Texture2D
var picture:TextureRect
var selected:Array
var rows:Array
var lamp:int
var portraits:ShaderMaterial
var frame:Control

func _init(game):
	g=game

func detail(which:String):
	id=which
	key="optic_"+which
	step=g.state.get(key,0)
	props=g.texture("optic_props")
	var cut=g.box(g.canvas,VIEW)
	cut.clip_contents=true
	stage=g.box(cut,Rect2(-VIEW.position,g.FULL.size))
	stage.mouse_filter=Control.MOUSE_FILTER_STOP
	match id:
		"shadow": _shadow()
		"reflection": _pool()
		"glass": _glass()
		"illusion": _town()
		"miniature": _atelier()

func _card(art:String):
	picture=g._photo(stage,art,VIEW)

func _sprite(parent:Control,n:int,center:Vector2,span:float) -> TextureRect:
	var part=AtlasTexture.new()
	part.atlas=props
	part.region=REGIONS[n]
	part.filter_clip=true
	var size=part.region.size*span/maxf(part.region.size.x,part.region.size.y)
	var image=g.picture(parent,part,Rect2(center-size*.5,size))
	image.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.pivot_offset=size*.5
	return image

func _pad(center:Vector2,radius:float,fill:=INK):
	return g.slab(stage,Rect2(center-Vector2.ONE*radius,Vector2.ONE*radius*2.),fill,GOLD,radius,4)

func _hit(r:Rect2,callback:Callable,label:String,kind:="action"):
	var button=g.hotspot(stage,r,callback,label,kind)
	button.item_target=false
	return button

func _feedback(at:Vector2,correct:bool):
	var token=_pad(at,31,GOLD if correct else Color("#b94c42"))
	g.glyph(token,"check" if correct else "close",Rect2(13,13,36,36),INK if correct else CREAM)
	token.pivot_offset=token.size*.5
	token.scale=Vector2.ONE*.5
	var t=token.create_tween()
	t.tween_property(token,"scale",Vector2.ONE,.17).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(token,"modulate:a",0.,.26).set_delay(.23)
	t.tween_callback(token.queue_free)
	g.fx("button" if correct else "knock")

func _save():
	g.state[key]=step
	g.save()

func _advance():
	_save()
	g.busy=false
	g.refresh()

func _finish():
	g.busy=true
	g.state[id]=true
	g.state.erase(key)
	g.save()
	g.fx("accept")
	var star=_sprite(stage,7,Vector2(832,457),269)
	star.scale=Vector2(.16,.16)
	var t=star.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(star,"scale",Vector2.ONE,.35)
	t.tween_property(star,"rotation",.15,.17)
	t.tween_property(star,"rotation",-.13,.22)
	t.tween_property(star,"rotation",0.,.18)
	await t.finished
	g.busy=false
	g.puzzle.cut.solved(id)

# Four pieces build the gentleman. The darker overlaps separate his
# spectacles and moustache from the round lemon behind them.
func _face(parent:Control,n:int,x:float,shade:bool) -> TextureRect:
	var pos=[Vector2(0,311),Vector2(0,472),Vector2(0,455),Vector2(0,558),
		Vector2(-88,418),Vector2(90,546),Vector2(0,441),Vector2(0,521),Vector2(23,417)]
	var sizes=[397,337,369,305,218,201,403,226,305]
	var obj=_sprite(parent,n,Vector2(x,0)+pos[n],sizes[n])
	if shade: obj.self_modulate=Color("#311728bd")
	return obj

func _shadow():
	_card("optic_stage")
	rows=[]
	selected=[]
	for n in PORTRAIT: _face(stage,n,565,true)
	g.glyph(stage,"arrow",Rect2(797,390,70,70),Color("#a75130"))
	selected.resize(9)
	for n in LAYERS:
		var cast=g.box(stage,g.FULL)
		var projection=_face(cast,n,1119,true)
		projection.position.y+=15.
		projection.modulate.a=.56
		var sprite=_face(cast,n,1106,false)
		cast.pivot_offset=sprite.get_rect().get_center()
		cast.visible=bool(step&(1<<n))
		selected[n]=cast
	for i in RACK.size():
		var n=RACK[i]
		var at=Vector2(232+150*i,783)
		var token=_pad(at,59,CREAM)
		token.modulate=Color("#ffd362") if selected[n].visible else Color.WHITE
		_sprite(token,n,Vector2(59,59),93)
		var hit=_hit(Rect2(at-Vector2(68,63),Vector2(136,126)),_cast.bind(n,i),"Prop"+str(n))
		g._accent(hit,token.get_child(0))
		rows.append(token)

func _cast(n:int,i:int):
	if g.busy: return
	g.busy=true
	step^=1<<n
	if step!=15: _save()
	var on=bool(step&(1<<n))
	rows[i].modulate=Color("#ffd362") if on else Color.WHITE
	var art=selected[n]
	g.fx("paper")
	art.show()
	art.scale=Vector2.ONE*(.15 if on else 1.)
	var t=art.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(art,"scale",Vector2.ONE if on else Vector2.ONE*.1,.23)
	await t.finished
	art.visible=on
	if step==15:
		for cell in PORTRAIT:
			var projected=_face(stage,cell,565,false)
			projected.modulate.a=0.
			projected.create_tween().tween_property(projected,"modulate:a",1.,.48)
		await g.get_tree().create_timer(.54).timeout
		_finish()
	else:
		g.busy=false

# A change in the water is the clue. The row above the water is the
# reference, and either half of a matching pair accepts the tap.
func _pool():
	_card("optic_pool")
	rows=[]
	for i in 4:
		var x=352+320*i
		var n=BANK[step][i]
		var obj=_sprite(stage,n,Vector2(x,0),187)
		obj.position.y=316-obj.size.y
		var reflected=SUBSTITUTES[step] if i==FALSE_IMAGE[step] else n
		var mirror=_sprite(stage,reflected,Vector2(x,489),265)
		mirror.flip_v=true
		mirror.scale=Vector2(1.,.85)
		var region=REGIONS[reflected]
		var shader=ShaderMaterial.new()
		shader.shader=WATER
		shader.set_shader_parameter("phase",1.3*i)
		shader.set_shader_parameter("region",Vector4(region.position.x,region.position.y,region.size.x,region.size.y)/props.get_width())
		mirror.material=shader
		rows.append(mirror)
		_hit(Rect2(x-153,122,306,525),_find.bind(i),"Water"+str(i),"inspect")
	var hint=g.slab(stage,Rect2(620,697,424,109),INK,GOLD,49,4)
	g.glyph(hint,"eye",Rect2(33,26,57,57))
	for j in 3:
		var done=step>j
		var point=g.slab(hint,Rect2(131+92*j,24,61,61),GOLD if done else INK,CREAM,31)
		if done: g.glyph(point,"check",Rect2(12,12,37,37),INK)

func _find(i:int):
	if g.busy: return
	g.busy=true
	var mirror=rows[i]
	var good=i==FALSE_IMAGE[step]
	_feedback(Vector2(352+320*i,527),good)
	mirror.material.set_shader_parameter("splash",1.)
	var t=mirror.create_tween()
	t.tween_property(mirror.material,"shader_parameter/splash",0.,.53)
	await t.finished
	if not good:
		g.busy=false
		return
	step+=1
	if step==3: _finish()
	else: _advance()

func _glass():
	_card("G")
	var mat=ShaderMaterial.new()
	mat.shader=GLASS
	mat.set_shader_parameter("prints",props)
	mat.set_shader_parameter("filter_ink",Vector3.ZERO)
	var regions=PackedVector4Array()
	var locations=PackedVector4Array()
	for i in 3:
		var rect=REGIONS[HIDDEN[i]]
		regions.append(Vector4(rect.position.x,rect.position.y,rect.size.x,rect.size.y)/props.get_width())
		var size=rect.size*(169./maxf(rect.size.x,rect.size.y))
		var from=(GLINTS[i]-size*.5-VIEW.position)/VIEW.size
		locations.append(Vector4(from.x,from.y,size.x/VIEW.size.x,size.y/VIEW.size.y))
	mat.set_shader_parameter("regions",regions)
	mat.set_shader_parameter("locations",locations)
	mat.set_shader_parameter("filled",Vector3(step&1,(step>>1)&1,(step>>2)&1))
	picture.material=mat
	# The retouched faces are separate prints. Filter them with the town
	# without projecting the three hidden shapes a second time.
	portraits=mat.duplicate()
	portraits.set_shader_parameter("filter_ink",Vector3.ZERO)
	portraits.set_shader_parameter("filled",Vector3.ONE)
	for layer in picture.get_children(): layer.material=portraits
	lamp=-1
	rows=[]
	_hit(VIEW,_scan,"Loupe","inspect")
	for i in 3:
		var p=Vector2(620+212*i,790)
		var box=_pad(p,66)
		var ready=step&(1<<i)
		var lens=g.slab(box,Rect2(8,8,116,116),FILTERS[i],CREAM,58)
		if ready:
			g.glyph(lens,"check",Rect2(25,25,66,66))
		else:
			_sprite(lens,HIDDEN[i],Vector2(58,58),88)
			_hit(box.get_rect(),_light.bind(i),"Separation"+str(i))
		rows.append(lens)

func _light(i:int):
	if g.busy: return
	g.fx("lamp")
	lamp=i
	for j in 3:
		rows[j].pivot_offset=rows[j].size*.5
		rows[j].scale=Vector2.ONE*(1.12 if i==j else 1.)
	var target=Vector3.ZERO
	target[i]=1.
	var t=picture.create_tween().set_parallel()
	for mat in [picture.material,portraits]:
		t.tween_property(mat,"shader_parameter/filter_ink",target,.22)

func _scan():
	if g.busy: return
	var p=g.get_node("Pointer").tip_position
	if lamp>=0 and p.distance_to(GLINTS[lamp])<113.:
		g.busy=true
		step|=1<<lamp
		_feedback(p,true)
		await g.get_tree().create_timer(.49).timeout
		if step==7: _finish()
		else: _advance()
	elif lamp>=0:
		g.fx("knock")
		picture.material.set_shader_parameter("pulse",.65)
		picture.create_tween().tween_property(picture.material,"shader_parameter/pulse",0.,.51)
	else:
		for lens in rows:
			g.appear(lens,11,.22)
		g.fx("click")

# Pull back from street level. The amber portrait prompts now refer to
# rooflines, windows and hedges instead of the original three objects.
func _town():
	_card("optic_city")
	var crop=_postcard(step)
	picture.position=crop.position
	picture.size=crop.size
	_hit(VIEW,_spot,"Skyline","inspect")
	if step<3:
		var back=g.coin(stage,"inspect",832,790,_withdraw,115,true)
		g.slab(back,Rect2(33,44,27,6),INK,g.INVISIBLE,3)
	else:
		var clues=[0,2,3]
		for i in clues.size():
			var center=Vector2(682+150*i,790)
			var pad=_pad(center,57,GOLD if i+3==step else CREAM)
			if i+3<step: g.glyph(pad,"check",Rect2(22,22,70,70),INK)
			else: _sprite(pad,clues[i],Vector2(57,57),98)

func _postcard(amount:int) -> Rect2:
	var level=mini(3,amount)
	var center=[Vector2(614,390),Vector2(914,399),NOSE,VIEW.get_center()][level]
	var scale=[3.75,2.4,1.63,1.][level]
	return Rect2(VIEW.get_center()-(center-VIEW.position)*scale,VIEW.size*scale)

func _withdraw():
	if g.busy: return
	g.busy=true
	g.fx("shutter")
	step+=1
	var target=_postcard(step)
	var t=picture.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_parallel()
	t.tween_property(picture,"position",target.position,.54)
	t.tween_property(picture,"size",target.size,.54)
	await t.finished
	_advance()

func _spot():
	if g.busy: return
	if step<3:
		_withdraw()
		return
	var p=g.get_node("Pointer").tip_position
	var success=false
	match step:
		3: success=Rect2(394,68,856,198).has_point(p)
		4: success=minf(p.distance_to(Vector2(632,343)),p.distance_to(Vector2(1019,343)))<88.
		5: success=Rect2(456,457,739,127).has_point(p)
	_feedback(p,success)
	if not success: return
	g.busy=true
	step+=1
	await g.get_tree().create_timer(.44).timeout
	if step==6: _finish()
	else: _advance()

# The cheese hole looks into the mouse's studio. Its easel holds the
# original painting, aligned exactly with the next camera move.
func _painting(index:int) -> Control:
	var layer=g.box(stage,g.FULL)
	var mouse=index%2==1
	g._photo(layer,"optic_nest" if mouse else "easel",VIEW)
	if mouse:
		var inner=Rect2(744,210,738,415)
		g._photo(layer,"easel",inner)
	elif index==0:
		var hole=g._photo(layer,"optic_nest",Rect2(1042,595,44,42))
		var lens=ShaderMaterial.new()
		lens.shader=preload("res://rooms/optic_portal.gdshader")
		hole.material=lens
	return layer

func _atelier():
	frame=_painting(step)
	var clue=_pad(Vector2(216,766),72)
	var chip=g.box(clue,Rect2(14,14,116,116))
	chip.clip_contents=true
	if step==3:
		g.glyph(chip,"star",Rect2(14,14,88,88),GOLD)
	else:
		var region=[Rect2(974,518,257,230),Rect2(831,398,360,360),Rect2(1241,0,232,203)][step]
		var detail=AtlasTexture.new()
		detail.atlas=g.texture("easel")
		detail.region=region
		detail.filter_clip=true
		g.picture(chip,detail,Rect2(17,17,82,82))
	_hit(VIEW,_locate,"Within","inspect")

func _locate():
	if g.busy: return
	var p=g.get_node("Pointer").tip_position
	var areas=[Rect2(898,473,322,233),Rect2(744,210,738,415),Rect2(1175,66,276,164),Rect2(594,324,142,129)]
	if not areas[step].has_point(p):
		_feedback(p,false)
		var spark=g.glyph(stage,"star",Rect2(PORTALS[step]-Vector2(20,20),Vector2(40,40)),GOLD)
		var flash=spark.create_tween()
		flash.tween_property(spark,"modulate:a",0.,.64)
		flash.tween_callback(spark.queue_free)
		return
	g.busy=true
	if step==3:
		_finish()
		return
	g.fx("shutter")
	var point=PORTALS[step]
	var next=_painting(step+1)
	next.modulate.a=0.
	var zoom=1.95 if step==1 else 3.8
	var offset=(VIEW.get_center()-point*zoom).clamp(VIEW.end*(1.-zoom),VIEW.position*(1.-zoom))
	var t=frame.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(frame,"scale",Vector2.ONE*zoom,.53)
	t.tween_property(frame,"position",offset,.53)
	t.tween_property(next,"modulate:a",1.,.27).set_delay(.26)
	await t.finished
	step+=1
	_advance()
