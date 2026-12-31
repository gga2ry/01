extends "res://rooms/puzzle.gd"
## Each device uses the same state for its miniature and for the close-up.
const DRIVE = Vector2(1292,661)
const HUB = Vector2(1151,469)
const CASE = Rect2(367,391,930,372)
const TRACKS = [605,832,1060]
const STOPS = [500,579,659]
const INITIAL = [0,2,1]
const STAMP = [2,0,2]
const STENCIL = [529,695,538,724,570,725,544,745,554,775,529,757,
	503,775,514,745,487,725,519,724]
const LEVER = [1354,635,1358,622,1369,616,1382,621,1388,635,1406,678,
	1459,679,1467,684,1467,698,1461,703,1407,700,1404,695,1393,692,
	1389,686,1373,650,1363,649,1356,644]
const PANEL = Rect2(300,69,1064,798)
const SCALE = 1064.0/1448.0
const BRIDGE = Rect2(365,186,759,401)
const STILL = [0,0]
const FALL = [2,-1]
var wheel:Control
var hand:Polygon2D
var scenery:Control
var panels:=[]
var stars:=[]

func _star(center:Vector2,width:float):
	return g.cutout("props_C",STENCIL,Vector2(529,737),center,width/83.)

func _open() -> bool:
	return v("c_stars",INITIAL)==STAMP or g.has_item("gear") or v("c_gear")

func _loose_gear(center:Vector2,r:float):
	g.item("gear",Rect2(center-Vector2.ONE*r,Vector2.ONE*2.*r))
	# Include the axle hole, but leave the corners outside the cog inactive.
	var ring=[]
	for i in 32:
		var p=center+Vector2.from_angle(TAU*i/32.)*r
		ring.append_array([p.x,p.y])
	g.shape("gear",ring,"take")

func shelf(ready:bool):
	var parent=g.canvas
	var r=Rect2(0,0,187,75)
	var box=g.box(parent,Rect2(Vector2(1454,159),r.size))
	box.rotation=-.103
	g.canvas=box
	g._photo(box,"star_box",r)
	for i in 3:
		var pos=Vector2(48+46*i,22+16*v("c_stars",INITIAL)[i])
		_star(pos,17)
	if _open():
		box.modulate=Color(.62,.62,.62)
	elif ready:
		g.spot("cabinet",r,"inspect")
	g.canvas=parent
	if _open() and not g.has_item("gear") and not v("c_gear"):
		_loose_gear(Vector2(1551,181),39)

func cabinet():
	# The same three embossed stars on the admitted ticket set the stops.
	g.item("pass",Rect2(518,60,628,281))
	# Keep the painted moulding around the recessed compartment as the lid rises.
	var drawer=g._photo(g.canvas,"star_box",CASE)
	drawer.self_modulate=Color(.84,.79,.72)
	var lining=g.crop("star_box",Rect2(590,132,304,522),CASE.grow(-61))
	lining.self_modulate=Color(.55,.60,.60)
	if _open():
		_loose_gear(CASE.get_center(),115)
		return
	drawer.mouse_filter=Control.MOUSE_FILTER_STOP
	var cover=g._photo(g.canvas,"star_box",CASE)
	cover.name="StarLid"
	stars.clear()
	var order:Array=v("c_stars",INITIAL)
	for i in 3:
		stars.append(_star(Vector2(TRACKS[i],STOPS[order[i]]),82))
		for j in 3:
			g.spot("star_%d_%d"%[i,j],Rect2(TRACKS[i]-72,STOPS[j]-40,144,80))

func set_star(id:String):
	var p=id.split("_")
	var rail=int(p[1])
	var level=int(p[2])
	var order:Array=v("c_stars",INITIAL).duplicate()
	# Press a point on the rail, or tap the knob to move to its opposite stop.
	if order[rail]==level: level=0 if level==2 else 2
	g.busy=true
	g.fx("button")
	var t=stars[rail].create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(stars[rail],"position:y",float(STOPS[level]-STOPS[order[rail]]),.23).as_relative()
	await t.finished
	order[rail]=level
	g.state.c_stars=order
	if order==STAMP:
		g.fx("drawer")
		await g.get_tree().create_timer(.26).timeout
		var lid=g.canvas.get_node("StarLid")
		var lift=lid.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		for part in stars+[lid]:
			lift.tween_property(part,"position:y",-115.,.43).as_relative()
			lift.tween_property(part,"modulate:a",0.,.43)
		await lift.finished
	g.busy=false
	g.refresh()
	if _open(): g.fx("key")

func collect():
	await g.give("gear",CASE.get_center() if g.detail=="cabinet" else Vector2(1551,181))
	if g.detail: g.open("")

func _cog(center:Vector2,diameter:float):
	var r=Rect2(center-Vector2.ONE*diameter*.5,Vector2.ONE*diameter)
	var gear=g.item("gear",r)
	gear.pivot_offset=r.size*.5
	if not v("c_gear"):
		gear.self_modulate=Color(.19,.22,.24,.87)
	return gear

func drive():
	wheel=_cog(DRIVE,93.)

func level() -> bool:
	return v("c_cued") or v("c_flats",FALL)==STILL

func _at(x:float,y:float) -> Vector2:
	return PANEL.position+Vector2(x,y)*SCALE

func console():
	g.slab(g.canvas,PANEL,Color("#1c1b18")).mouse_filter=Control.MOUSE_FILTER_STOP
	g._photo(g.canvas,"winch",PANEL)
	var installed:bool=v("c_gear")
	if installed and _connected():
		_scrim()
	wheel=_cog(HUB,225.)
	hand=g.cutout("C",LEVER,Vector2(1369,634),HUB,1.13)
	hand.position=HUB
	hand.offset=Vector2(-1369,-634)
	if not installed:
		hand.modulate.a=.35
		g.spot("socket",Rect2(HUB-Vector2(115,115),Vector2(230,230)))
	else:
		g.spot("wind",Rect2(HUB-Vector2(119,119),Vector2(250,238)))

func _connected() -> bool:
	return v("c_turns",[0,0,0])==[0,0,0]

# The middle flat is fixed. Each outer flat hangs on its own drum. All
# three fragments are cut from contiguous pixels of the painted bridge.
func _scrim():
	var shifts:Array=STILL if v("c_cued") else v("c_flats",FALL)
	panels.clear()
	var parent=g.canvas
	scenery=g.box(parent,Rect2(Vector2.ZERO,g.FULL.size))
	g.canvas=scenery
	for i in 3:
		var rail=0 if i==0 else 1
		var offset=0 if i==1 else shifts[rail]*80
		var src=Rect2(BRIDGE.position+Vector2(i*253,0),Vector2(253,401))
		var dest=Rect2(_at(98+i*220,442+offset),Vector2(220,349)*SCALE)
		var panel=g.box(scenery,dest)
		g.canvas=panel
		g.crop("C",src,Rect2(Vector2.ZERO,dest.size))
		if i==1:
			var size=dest.size/src.size
			g.item("paper_moon",Rect2((Vector2(732,208)-src.position)*size,Vector2(126,126)*size))
			continue
		panels.append(panel)
		if level(): continue
		# A wider button surrounds each visible arrow for touch screens.
		for side in [-1,1]:
			if abs(shifts[rail]+side)>2: continue
			var center=Vector2(dest.size.x/2,-31 if side<0 else dest.size.y+31)
			var button=g.hotspot(panel,Rect2(center-Vector2(55,31),Vector2(110,62)),
				g._act.bind("flat_%d_%d"%[rail,side]),"Lift","action")
			var arrow=g.glyph(button,"chevron",Rect2(38,14,34,34),Color("#ffde99"))
			arrow.pivot_offset=arrow.size*.5
			arrow.rotation=side*PI/2.
	g.canvas=parent

func shift(id:String):
	var p=id.split("_")
	var rail=int(p[1])
	var direction=int(p[2])
	var shifts:Array=v("c_flats",FALL).duplicate()
	if abs(shifts[rail]+direction)>2: return
	g.busy=true
	g.fx("drawer",-9.)
	var slide=panels[rail].create_tween().set_trans(Tween.TRANS_SINE)
	slide.tween_property(panels[rail],"position:y",direction*80.*SCALE,.27).as_relative()
	await slide.finished
	shifts[rail]+=direction
	g.state.c_flats=shifts
	g.busy=false
	if level(): g.fx("accept")
	g.refresh()

func rattle():
	g.no()
	var t=hand.create_tween()
	t.tween_property(hand,"rotation",.10,.08)
	t.tween_property(hand,"rotation",0.,.12)

func wind():
	g.busy=true
	g.fx("drawer")
	var spin=wheel.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	spin.tween_property(wheel,"rotation",TAU,.94)
	spin.tween_property(hand,"rotation",TAU,.94)
	spin.tween_property(scenery,"position:y",-66.,.94).as_relative()
	await spin.finished
