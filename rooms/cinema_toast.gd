extends RefCounted
## Smell the covered dishes, then cool the fresh biscuit with the boater.
const STEAM = preload("res://rooms/toast_steam.gdshader")
const FRAME = Rect2(128,72,1408,792)
const PAPER = Vector2(1672,941)
const PIECES = {
	"pup": Rect2(120,72,330,283), "nose": Rect2(594,15,381,341),
	"leap": Rect2(1062,12,391,332), "lid": Rect2(76,400,372,264),
	"plate": Rect2(550,460,400,180), "bone": Rect2(1080,450,366,196),
	"hat": Rect2(62,753,398,220), "fish": Rect2(549,756,425,206),
	"lemon": Rect2(1122,732,320,252)
}
const PLACES = [600.,1005.,1405.]
const MEAL = ["fish","lemon","bone"]
const HAT = Vector2(286,198)
const NOSE = Vector2(954,273)
var g
var panel:Control
var hat:Control
var dog:Control
var steam:Control
var lids:Array
var dishes:Array

func _init(game):
	g=game

func _sprite(id:String,center:Vector2,width:float) -> TextureRect:
	var region=AtlasTexture.new()
	region.atlas=g.texture("toast_table")
	region.region=PIECES[id]
	region.filter_clip=true
	var span=region.region.size*(width/region.region.size.x)
	var view=g.picture(panel,region,Rect2(center-span*.5,span))
	view.pivot_offset=span*.5
	view.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return view

func detail():
	panel=g.box(g.canvas,Rect2(FRAME.position,PAPER))
	panel.scale=FRAME.size/PAPER
	g._photo(panel,"toast_cafe",Rect2(Vector2.ZERO,PAPER)).mouse_filter=Control.MOUSE_FILTER_STOP
	var done:bool=g.state.get("toast",false)
	var opened:bool=g.state.get("toast_open",false)
	hat=_sprite("hat",HAT,388)
	dog=_sprite("pup",Vector2(820,377),306)
	lids=[]
	dishes=[]
	steam=null
	for i in 3:
		var x:float=PLACES[i]
		_sprite("plate",Vector2(x,771),384)
		var food=_sprite(MEAL[i],Vector2(x,750 if i!=1 else 740),174 if i==1 else 238)
		dishes.append(food)
		if i==2 and opened:
			food.visible=not done
			if not done:
				g.shaped(panel,[1287,732,1302,703,1341,701,1376,719,1440,719,1476,697,
					1513,708,1524,741,1512,759,1521,788,1506,816,1472,819,1443,798,
					1362,798,1331,819,1292,798,1287,774,1300,758],_serve,"Biscuit","action")
				if not g.state.get("toast_cool",false): _hot()
			continue
		var lid=_sprite("lid",Vector2(x,712),352)
		lids.append(lid)
		var outline=[]
		for point in [Vector2(-30,569),Vector2(0,559),Vector2(31,575),Vector2(37,611),
			Vector2(97,631),Vector2(138,675),Vector2(171,739),Vector2(163,771),
			Vector2(91,796),Vector2(-88,796),Vector2(-162,773),Vector2(-171,737),
			Vector2(-138,675),Vector2(-94,631),Vector2(-35,610)]:
			outline.append_array([x+point.x,point.y+27])
		g.shaped(panel,outline,_lift.bind(i),"Cover"+str(i),"action")
	g.shaped(panel,[101,255,144,222,145,160,179,140,326,105,374,108,411,171,
		455,172,481,199,458,224,246,283,126,297,98,282],_fan,"Boater","action")
	g.shaped(panel,[671,334,707,307,747,325,791,319,816,274,860,246,
		907,251,939,257,967,239,975,280,940,350,911,388,880,434,890,503,
		687,503,689,423,681,394],_sniff,"Croissant","action")

func _hot():
	steam=g.add_view(panel,ColorRect.new(),Rect2(1240,478,330,255))
	var vapor=ShaderMaterial.new()
	vapor.shader=STEAM
	vapor.set_shader_parameter("breeze",0.)
	steam.material=vapor

func _move(t:Tween,c:Control,to:Vector2,time:float,turn:=0.):
	t.tween_property(c,"position",to-c.pivot_offset,time)
	t.parallel().tween_property(c,"rotation",turn,time)

func _tip(t:Tween):
	_move(t,hat,HAT+Vector2(-20,-55),.18,-.18)
	_move(t,hat,HAT,.22)

func _sniff():
	if g.busy: return
	if g.state.get("toast",false):
		_celebrate(false)
		return
	g.busy=true
	dog.visible=false
	var sniff=_sprite("nose",Vector2(845,350),355)
	# Follow the fragrance upstream. Smaller and smaller biscuit shapes
	# reach the flared nostrils, tracing the path from the right cover.
	var start=Vector2(1405,712 if g.state.get("toast_open",false) else 613)
	g.fx("sniff")
	for i in 3:
		var scent=_sprite("bone",start,88)
		scent.modulate.a=0.
		var trace=scent.create_tween().set_trans(Tween.TRANS_SINE)
		_move(trace,scent,Vector2(1348,390),.33,-.34)
		trace.parallel().tween_property(scent,"modulate:a",.84,.2)
		_move(trace,scent,Vector2(1160,246),.3,.24)
		_move(trace,scent,NOSE,.27,-.22)
		trace.parallel().tween_property(scent,"scale",Vector2.ONE*.21,.27)
		trace.parallel().tween_property(scent,"modulate:a",0.,.27)
		trace.tween_callback(scent.queue_free)
		var twitch=sniff.create_tween().set_trans(Tween.TRANS_SINE)
		twitch.tween_property(sniff,"rotation",-.05,.11)
		twitch.tween_property(sniff,"rotation",0.,.13)
		await twitch.finished
	await g.get_tree().create_timer(.68).timeout
	sniff.queue_free()
	dog.visible=true
	g.state.toast_sniff=true
	g.save()
	g.busy=false

func _lift(i:int):
	if g.busy: return
	if i==2 and not g.state.get("toast_sniff",false):
		_sniff()
		return
	g.busy=true
	var lid=lids[i]
	var x:float=PLACES[i]
	var t=panel.create_tween().set_trans(Tween.TRANS_SINE)
	g.fx("cup")
	_move(t,lid,Vector2(x,462),.27,.1)
	if i==2:
		t.parallel().tween_property(lid,"modulate:a",0.,.26)
		await t.finished
		g.state.toast_open=true
		g.busy=false
		g.refresh()
		return
	# The fish tries to escape. The lemon rolls and rocks the dome.
	var food=dishes[i]
	var origin=food.position+food.pivot_offset
	if i==0:
		t.tween_callback(g.fx.bind("spritz",-6.))
		_move(t,food,origin+Vector2(26,-89),.18,-.65)
		_move(t,food,origin,.19)
	else:
		t.tween_callback(g.fx.bind("knock",-6.))
		_move(t,food,origin+Vector2(-64,0),.2,-.85)
		_move(t,food,origin+Vector2(45,0),.23,.51)
		_move(t,food,origin,.18)
	_move(t,lid,Vector2(x,712),.22)
	t.tween_callback(g.fx.bind("cup",-7.))
	_move(t,lid,Vector2(x,691),.1,-.08)
	_move(t,lid,Vector2(x,712),.12)
	await t.finished
	g.busy=false

func _fan():
	if g.busy: return
	g.busy=true
	var t=panel.create_tween().set_trans(Tween.TRANS_SINE)
	g.fx("cloth")
	if not steam:
		_tip(t)
		await t.finished
		g.busy=false
		return
	hat.move_to_front()
	_move(t,hat,Vector2(806,125),.31,.13)
	_move(t,hat,Vector2(1150,469),.25,-.31)
	steam.material.set_shader_parameter("breeze",1.)
	for i in 3:
		t.tween_callback(g.fx.bind("cloth",-5.))
		_move(t,hat,Vector2(1170,554),.14,.56)
		_move(t,hat,Vector2(1110,421),.17,-.31)
	t.parallel().tween_property(steam,"modulate:a",0.,.84)
	_move(t,hat,Vector2(806,125),.31,.14)
	_move(t,hat,HAT,.34)
	await t.finished
	g.state.toast_cool=true
	g.busy=false
	g.refresh()

func _serve():
	if g.busy: return
	if not steam:
		_celebrate(true)
		return
	g.busy=true
	g.fx("spritz")
	var t=panel.create_tween().set_trans(Tween.TRANS_SINE)
	var biscuit=dishes[2]
	for tilt in [.11,-.14,.08,0.]:
		t.tween_property(biscuit,"rotation",tilt,.07)
	_tip(t)
	await t.finished
	g.busy=false

func _celebrate(feed:bool):
	g.busy=true
	dog.visible=false
	var flight=_sprite("leap",Vector2(818,365),330)
	var t=panel.create_tween().set_trans(Tween.TRANS_SINE)
	_move(t,flight,Vector2(913,225),.38,-.17)
	if feed:
		var biscuit=dishes[2]
		biscuit.move_to_front()
		t.parallel().tween_property(biscuit,"position:x",1021.-biscuit.pivot_offset.x,.38).set_trans(Tween.TRANS_LINEAR)
		t.parallel().tween_property(biscuit,"position:y",206.-biscuit.pivot_offset.y,.38).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(biscuit,"scale",Vector2.ONE*.41,.38)
		t.parallel().tween_property(biscuit,"rotation",-.19,.38)
		t.tween_interval(.11)
		t.tween_callback(biscuit.hide)
	t.tween_callback(g.fx.bind("woof",-4.))
	t.tween_interval(.21)
	_move(t,flight,Vector2(818,365),.32)
	await t.finished
	flight.queue_free()
	dog.visible=true
	var cheer=panel.create_tween().set_trans(Tween.TRANS_SINE)
	_tip(cheer)
	await cheer.finished
	g.busy=false
	if feed:
		g.state.toast=true
		g.save()
		g.refresh()
