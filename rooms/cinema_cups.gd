extends RefCounted
## The shapes are ingredients, not a sequence. A sneeze only clears the
## current animal. The two cups can still play together after both matches.
const FORMS=[
	Rect2(22,17,374,372),Rect2(425,18,407,346),Rect2(930,5,221,391),
	Rect2(21,438,382,398),Rect2(443,381,353,458),Rect2(804,451,443,364),
	Rect2(4,846,405,392),Rect2(417,875,412,360),Rect2(832,868,407,361)]
const GOAL=Vector2(650,245)
const MIX=Vector2(1030,295)
const LIPS=Vector2(1159,616)
const MUM=Vector2(524,534)
var g
var family:Array
var wish:Control
var pieces:Array
var shapes:Array

func _init(game):
	g=game

func detail():
	var scene=g._photo(g.canvas,"cups_quay",Rect2(160,90,1344,756))
	scene.mouse_filter=Control.MOUSE_FILTER_STOP
	family=[]
	pieces=[]
	var done=g.state.get("cups",false)
	for who in 2:
		var x=1230 if who else 468
		var feet=794 if who else 780
		var dst=Rect2(x-204,feet-380,410,410)
		var shadow=g.crop("cups_walk",Rect2(who*512,0,512,512),dst)
		shadow.self_modulate=Color("#31234c8b")
		shadow.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		shadow.pivot_offset=Vector2(205,380)
		shadow.position.x+=29
		shadow.scale=Vector2(.96,.11)
		var figure=g.crop("cups_walk",Rect2(who*512,0,512,512),dst)
		figure.pivot_offset=Vector2(205,380)
		figure.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		family.append(figure)
		var button=g.hotspot(g.canvas,dst,_play.bind(who),"LittleCup" if who else "MamaCup")
		button.mask=BitMap.new()
		button.mask.create_from_image_alpha(figure.texture.get_image(),.32)
	if done:
		for i in 2:
			var animal=_bubble(3+i,GOAL if i==0 else MIX,225 if i==0 else 245)
			_float(animal)
			var paw=g.hotspot(animal,Rect2(Vector2.ZERO,animal.size),_play.bind(i),"Kitten" if i==0 else "Bunny")
			paw.mask=BitMap.new()
			paw.mask.create_from_image_alpha(animal.texture.get_image(),.18)
			animal.scale=Vector2.ONE*.72
			animal.create_tween().tween_property(animal,"scale",Vector2.ONE,.31+.16*i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	var bunny=g.state.get("cups_cat",false)
	wish=_bubble(4 if bunny else 3,GOAL,235)
	_float(wish)
	var clue=g.hotspot(wish,Rect2(Vector2.ZERO,wish.size),_play.bind(0),"Wish")
	clue.mask=BitMap.new()
	clue.mask.create_from_image_alpha(wish.texture.get_image(),.18)
	for i in 3:
		_bubble(0,Vector2(607+i*9,438-i*31),16+7*i)
	g.slab(g.canvas,Rect2(623,674,418,132),Color("#133054f5"),Color("#ffc964"),61,5)
	for i in 3:
		var x=692+140*i
		var button=g.hotspot(g.canvas,Rect2(x-64,674,128,132),_blow.bind(i),"Bubble"+str(i))
		var icon=_bubble(i,Vector2(x,740),91)
		g._accent(button,icon)
	shapes=g.state.get("cups_parts",[]).duplicate()
	for i in shapes.size(): _piece(i)

func _bubble(which:int,center:Vector2,span:float):
	var region:Rect2=FORMS[which]
	var size=region.size*span/maxf(region.size.x,region.size.y)
	var art=g.crop("cups_bubbles",region,Rect2(center-size*.5,size))
	art.pivot_offset=size*.5
	art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return art

func _float(art:Control):
	var tween=art.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween.tween_property(art,"position:y",art.position.y-9.,1.4)
	tween.tween_property(art,"position:y",art.position.y,1.4)

func _pose(row:int):
	for i in 2:
		family[i].texture.region=Rect2(i*512,row*512,512,512)

func _piece(i:int):
	var id=shapes[i]
	var body=shapes.find(0)==i
	var ear=i-int(shapes.has(0) and shapes.find(0)<i)
	var pos=MIX+Vector2(0,42) if body else MIX+Vector2(-78+ear*133,-64)
	var part=_bubble(id,pos,183 if body else (122 if id==2 else 96))
	part.rotation=0. if body else (-.22 if ear==0 else .22)
	if body: part.z_index=1
	pieces.append(part)
	return part

func _flight(art:Control,from:Vector2,time:float):
	var landing=art.position
	art.position=from-art.pivot_offset
	art.scale=Vector2.ONE*.12
	var t=art.create_tween().set_parallel()
	t.tween_property(art,"position",landing,time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(art,"scale",Vector2.ONE,time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return t

func _blow(id:int):
	if g.busy: return
	g.busy=true
	shapes.append(id)
	g.fx("bubble",-5.)
	await _flight(_piece(shapes.size()-1),LIPS,.35).finished
	if shapes.size()<3:
		g.state.cups_parts=shapes.duplicate()
		g.save()
		g.busy=false
		return
	var cat=not g.state.get("cups_cat",false)
	var match_hit=shapes.count(0)==1 and shapes.count(1 if cat else 2)==2
	for part in pieces: part.hide()
	var result=_bubble((3 if cat else 4) if match_hit else 5,MIX,245)
	g.fx("accept" if match_hit else "knock")
	await _flight(result,MIX,.19).finished
	if match_hit:
		_pose(2)
		await _jump()
		g.state["cups_cat" if cat else "cups"]=true
	else:
		await _sneeze(result)
	g.state.erase("cups_parts")
	g.save()
	g.busy=false
	g.refresh()

func _jump():
	var kid:Control=family[1]
	var leap=kid.create_tween()
	leap.tween_property(kid,"position:y",kid.position.y-47,.23).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	leap.tween_property(kid,"position:y",kid.position.y,.29).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	leap.tween_interval(.27)
	await leap.finished

func _sneeze(fish:Control):
	_pose(1)
	g.fx("sneeze",-5.)
	var shake=fish.create_tween().set_loops(3)
	shake.tween_property(fish,"rotation",.13,.11)
	shake.tween_property(fish,"rotation",-.13,.11)
	await shake.finished
	fish.hide()
	g.fx("bubble",-6.)
	var splash=_bubble(8,fish.position+fish.pivot_offset,260)
	var burst=splash.create_tween().set_parallel()
	burst.tween_property(splash,"scale",Vector2.ONE*1.45,.35)
	burst.tween_property(splash,"modulate:a",0.,.27).set_delay(.08)
	await burst.finished

func _play(who:int):
	if g.busy: return
	g.busy=true
	if g.state.get("cups",false):
		if who==0:
			g.fx("bubble")
			var heart=_bubble(7,Vector2(1090,496),113)
			await _flight(heart,MUM,.5).finished
			_pose(2)
			for i in 3:
				_flight(_bubble(6,Vector2(1120+i*96,429+abs(i-1)*53),52),heart.position+heart.pivot_offset,.35)
			await _jump()
		else:
			var surprise=_bubble(5,Vector2(802,483),238)
			await _flight(surprise,LIPS,.46).finished
			await _sneeze(surprise)
	elif who==0:
		wish.hide()
		g.fx("bubble")
		for i in 3:
			var pos=GOAL+Vector2(-106+i*106,36 if i==0 else -20)
			var shape=0 if i==0 else (2 if g.state.get("cups_cat",false) else 1)
			_flight(_bubble(shape,pos,94),GOAL,.32)
		await g.get_tree().create_timer(1.35).timeout
	else:
		for part in pieces: part.hide()
		g.state.erase("cups_parts")
		await _sneeze(_bubble(5,Vector2(993,365),202))
	g.busy=false
	g.refresh()
