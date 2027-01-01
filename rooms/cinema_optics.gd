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
const PORTRAIT := [1,0,2,3]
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
var hint:Control
var face_bits:int
var detail_chip:Control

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

# Only a missed tap produces text. The clue sits in the dark margin,
# never over the artwork or at the location of the missing object.
func _clear_hint():
	if is_instance_valid(hint):
		hint.hide()
		hint.queue_free()
		hint=null

func _hint(words:String):
	_clear_hint()
	hint=g.txt(g.canvas,words,Rect2(180,874,1304,60),30,CREAM,true)
	hint.add_theme_color_override("font_outline_color",INK)
	hint.add_theme_constant_override("outline_size",7)
	var fade=hint.create_tween()
	hint.modulate.a=0.
	fade.tween_property(hint,"modulate:a",1.,.14)
	fade.tween_property(hint,"modulate:a",0.,.34).set_delay(2.35)
	fade.tween_callback(hint.queue_free)
	g.fx("knock")

func _bounce(item:Control,delay:=0.):
	item.pivot_offset=item.size*.5
	var t=item.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(item,"scale",Vector2.ONE*1.13,.16).set_delay(delay)
	t.tween_property(item,"scale",Vector2.ONE,.23)

# A found object travels back to its matching picture on the tray.
func _collect(n:int,at:Vector2,slot:Control):
	_clear_hint()
	var token=_sprite(stage,n,at,138.)
	var center=stage.get_global_transform().affine_inverse() * slot.get_global_rect().get_center()
	var t=token.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(token,"position",center-token.pivot_offset,.33)
	t.parallel().tween_property(token,"scale",Vector2.ONE*.64,.33)
	t.tween_property(token,"modulate:a",0.,.12)
	t.tween_callback(token.queue_free)
	g.fx("button")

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
	# Leave the result in view before returning to the slate.
	_clear_hint()
	await stage.create_tween().tween_interval(.64).finished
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
	_hit(Rect2(342,140,986,520),_compare,"ComparePortrait","inspect")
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
		var token=_pad(at-Vector2(0,20 if selected[n].visible else 0),59,CREAM)
		token.modulate=Color("#ffd362") if selected[n].visible else Color.WHITE
		_sprite(token,n,Vector2(59,59),93)
		var hit=_hit(Rect2(at-Vector2(68,83),Vector2(136,146)),_cast.bind(n,i),"Prop"+str(n))
		g._accent(hit,token.get_child(0))
		rows.append(token)

func _compare():
	if g.busy: return
	_hint("그림자와 같은 모양을 겹쳐 보자")
	for i in rows.size():
		if not selected[RACK[i]].visible: _bounce(rows[i],i*.045)

func _cast(n:int,i:int):
	if g.busy: return
	g.busy=true
	step^=1<<n
	if step!=15: _save()
	_clear_hint()
	var on=bool(step&(1<<n))
	rows[i].position.y=704. if on else 724.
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
			var ink=_face(stage,cell,565,false)
			ink.modulate.a=0.
			ink.create_tween().tween_property(ink,"modulate:a",1.,.48)
		await g.get_tree().create_timer(.54).timeout
		_finish()
	elif on and (step&15)==15:
		g.busy=false
		_hint("다시 누르면 소품이 빠져")
	else:
		g.busy=false

# A change in the water is the clue. The row above the water is the
# reference, and either half of a matching pair accepts the tap.
func _reflection(n:int,i:int):
	var mirror=_sprite(stage,n,Vector2(352+320*i,483),226)
	mirror.flip_v=true
	mirror.scale=Vector2(1.,.85)
	var region=REGIONS[n]
	var shader=ShaderMaterial.new()
	shader.shader=WATER
	shader.set_shader_parameter("phase",1.3*i)
	shader.set_shader_parameter("region",Vector4(region.position.x,region.position.y,region.size.x,region.size.y)/props.get_width())
	mirror.material=shader
	return mirror

func _pool():
	_card("optic_pool")
	rows=[]
	for i in 4:
		var x=352+320*i
		var n=BANK[step][i]
		var obj=_sprite(stage,n,Vector2(x,0),204)
		obj.position.y=318-obj.size.y
		var reflected=SUBSTITUTES[step] if i==FALSE_IMAGE[step] else n
		var mirror=_reflection(reflected,i)
		rows.append([obj,mirror])
		var hit=_hit(Rect2(x-153,112,306,525),_find.bind(i),"Water"+str(i),"inspect")
		hit.mouse_entered.connect(_pair.bind(obj,mirror,true))
		hit.mouse_exited.connect(_pair.bind(obj,mirror,false))
	var tray=g.slab(stage,Rect2(635,706,394,100),INK,GOLD,48,4)
	g.glyph(tray,"eye",Rect2(27,23,54,54))
	for j in 3:
		var point=g.slab(tray,Rect2(104+93*j,15,70,70),CREAM if step>j else INK,CREAM,35)
		if step>j: _sprite(point,BANK[j][FALSE_IMAGE[j]],Vector2(35,35),57)

# The two halves lift together on hover. Taps also move the print, so
# touch players see the comparison without relying on the desktop cursor.
func _pair(obj:Control,mirror:Control,lit:bool):
	if g.busy or not is_instance_valid(obj) or not obj.is_visible_in_tree(): return
	var factor=1.09 if lit else 1.
	obj.scale=Vector2.ONE*factor
	mirror.scale=Vector2(1.,.85)*factor

func _find(i:int):
	if g.busy: return
	g.busy=true
	var obj=rows[i][0]
	var mirror=rows[i][1]
	var good=i==FALSE_IMAGE[step]
	if good:
		_clear_hint()
		g.fx("button")
	else: _hint("물 위와 아래가 다른 한 쌍은?")
	obj.scale=Vector2.ONE*1.1
	mirror.material.set_shader_parameter("splash",1.)
	var t=stage.create_tween().set_parallel()
	t.tween_property(obj,"scale",Vector2.ONE,.32)
	t.tween_property(mirror,"scale",Vector2(1.,.85),.32)
	t.tween_property(mirror.material,"shader_parameter/splash",0.,.53)
	if good:
		var corrected=_reflection(BANK[step][i],i)
		corrected.modulate.a=0.
		t.tween_property(mirror,"modulate:a",0.,.20)
		t.tween_property(corrected,"modulate:a",1.,.21).set_delay(.12)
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
		_sprite(lens,HIDDEN[i],Vector2(58,58),88)
		box.pivot_offset=box.size*.5
		if ready:
			box.modulate=Color(.76,.74,.68,.56)
			box.scale=Vector2.ONE*.81
		else:
			var hit=_hit(Rect2(p-Vector2(73,109),Vector2(146,181)),_light.bind(i),"Separation"+str(i))
			g._accent(hit,lens.get_child(0))
		rows.append(box)

func _light(i:int):
	if g.busy: return
	_clear_hint()
	g.fx("lamp")
	lamp=i
	for j in 3:
		if step&(1<<j): continue
		rows[j].position.y=688. if i==j else 724.
		rows[j].scale=Vector2.ONE*(1.14 if i==j else 1.)
		rows[j].modulate=Color.WHITE if i==j else Color(.74,.74,.8,.8)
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
		_collect(HIDDEN[lamp],GLINTS[lamp],rows[lamp])
		await g.get_tree().create_timer(.49).timeout
		if step==7: _finish()
		else: _advance()
	elif lamp>=0:
		_hint("색유리에 그려진 물건은 어디에 있을까?")
		picture.material.set_shader_parameter("pulse",.65)
		picture.create_tween().tween_property(picture.material,"shader_parameter/pulse",0.,.51)
	else:
		for i in rows.size():
			if not (step&(1<<i)): _bounce(rows[i].get_child(0),i*.09)
		_hint("먼저 색유리 하나를 골라 보자")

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
		# Keep older saves where the player had to find the hat first.
		face_bits=g.state.get("optic_features",(1<<(step-3))-1)
		rows=[]
		for i in 3:
			var center=Vector2(682+150*i,790)
			var pad=_pad(center,57,CREAM)
			_sprite(pad,[0,2,3][i],Vector2(57,57),96)
			pad.pivot_offset=pad.size*.5
			if face_bits & (1<<i):
				pad.modulate=Color(.76,.74,.68,.56)
				pad.scale=Vector2.ONE*.81
			rows.append(pad)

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
	var index=-1
	if Rect2(394,68,856,198).has_point(p): index=0
	elif minf(p.distance_to(Vector2(632,343)),p.distance_to(Vector2(1019,343)))<93.: index=1
	elif Rect2(456,457,739,127).has_point(p): index=2
	if index<0 or (face_bits&(1<<index)):
		for i in rows.size():
			if not (face_bits&(1<<i)): _bounce(rows[i],i*.09)
		_hint("도시가 얼굴이라면?")
		return
	g.busy=true
	face_bits|=1<<index
	_collect([0,2,3][index],p,rows[index])
	await g.get_tree().create_timer(.44).timeout
	if face_bits==7:
		g.state.erase("optic_features")
		_finish()
	else:
		g.state.optic_features=face_bits
		_advance()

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
	# A small viewfinder shows the actual crop of the current painting.
	# Even the brush tip comes from the original art, never an added marker.
	var region=[Rect2(976,517,256,230),Rect2(812,131,805,642),
		Rect2(1229,0,288,227),Rect2(546,320,143,148)][step]
	var detail=AtlasTexture.new()
	detail.atlas=g.texture("optic_nest" if step==3 else "easel")
	detail.region=region
	detail.filter_clip=true
	detail_chip=g.slab(stage,Rect2(151,665,189,162),INK,CREAM,13,5)
	var image=g.picture(detail_chip,detail,Rect2(9,9,171,144))
	image.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var glass=g.slab(detail_chip,Rect2(142,113,64,64),INK,CREAM,32)
	g.glyph(glass,"inspect",Rect2(11,11,42,42))
	_hit(VIEW,_locate,"Within","inspect")

func _locate():
	if g.busy: return
	var p=g.get_node("Pointer").tip_position
	var areas=[Rect2(898,473,322,233),Rect2(744,210,738,415),Rect2(1175,66,276,164),Rect2(594,324,142,129)]
	if not areas[step].has_point(p):
		_bounce(detail_chip)
		_hint("작은 조각과 같은 곳을 찾아보자")
		return
	g.busy=true
	if step==3:
		_finish()
		return
	_clear_hint()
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
