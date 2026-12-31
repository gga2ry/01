extends RefCounted
## The boater's lining is the ticket. Props stay in this story, so the
## player's ordinary inventory never fills with temporary wet objects.
const Table=preload("res://rooms/cinema_toast.gd")
const ROTOR=preload("res://rooms/hat_breeze.gdshader")
const WIDE=Rect2(104,104,1456,728)
const PIECES={
	"thief":Rect2(5,22,411,338), "wet":Rect2(436,75,387,311),
	"ticket":Rect2(852,82,390,281), "net":Rect2(26,437,375,349),
	"splash":Rect2(430,438,390,360), "ripple":Rect2(465,685,311,100),
	"fan":Rect2(888,424,314,386), "recorder":Rect2(9,845,396,380),
	"kernel":Rect2(729,1033,85,76),
	"gull":Rect2(428,849,395,354), "pot":Rect2(865,832,380,403)
}
const POOL=Vector2(1070,555)
const BRIM=Vector2(800,500)
const SEATS=[Vector2(375,394),Vector2(679,394),Vector2(984,394),Vector2(1289,394),
	Vector2(330,592),Vector2(669,592),Vector2(1005,592),Vector2(1340,592)]
const LABELS=["A1","A2","A3","A4","B1","B2","B3","B4"]
const TICKET="B3"
var g
var hat:TextureRect
var dog:TextureRect
var net:TextureRect
var fan:TextureRect
var bob:Tween
var action:int
var joke:Tween

func _init(game):
	g=game

func _sprite(id:String,at:Vector2,width:float,parent=null) -> TextureRect:
	var a=AtlasTexture.new()
	if id in PIECES:
		a.atlas=g.texture("hat_props")
		a.region=PIECES[id]
	else:
		a.atlas=g.texture("toast_table")
		a.region=Table.PIECES[id]
	a.filter_clip=true
	var size=a.region.size*width/a.region.size.x
	var art=g.picture(parent if parent else g.canvas,a,Rect2(at-size*.5,size))
	art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.pivot_offset=size*.5
	return art

func _hit(art:TextureRect,tag:String,cb:Callable):
	var h=g.hotspot(art,Rect2(Vector2.ZERO,art.size),cb,tag)
	h.mask=BitMap.new()
	var pixels=art.texture.get_image()
	if art.flip_h: pixels.flip_x()
	h.mask.create_from_image_alpha(pixels,.24)
	# Small gaps in the mesh should be as easy to catch as the handle.
	if tag=="LandingNet": h.mask.grow_mask(16,Rect2i(Vector2i.ZERO,h.mask.get_size()))

func _scene(seats:bool):
	var r=Rect2(1,628 if seats else 1,1252,624)
	var plate=g.crop("hat_places",r,WIDE)
	plate.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	plate.mouse_filter=Control.MOUSE_FILTER_STOP

func _done(id:String):
	g.state[id]=true
	g.save()
	g.busy=false
	g.puzzle.cut.solved(id)

func detail(id:String):
	action=0
	match id:
		"chase","dryhat":
			g._photo(g.canvas,"toast_cafe",Table.FRAME).mouse_filter=Control.MOUSE_FILTER_STOP
			if id=="chase":
				hat=_sprite("hat",Vector2(370,236),322)
				dog=_sprite("pup",Vector2(990,369),261)
				dog.flip_h=true
				_hit(dog,"FetchDog",_fetch)
				_hit(hat,"FetchHat",_toss)
			else:
				fan=_sprite("fan",Vector2(1300,540),283)
				fan.material=ShaderMaterial.new()
				fan.material.shader=ROTOR
				fan.material.set_shader_parameter("phase",0.)
				fan.material.set_shader_parameter("speed",0.)
				_hit(fan,"DryFan",_dry)
				hat=_sprite("wet",Vector2(800,590),474)
				hat.rotation=.23
				_hit(hat,"Brim",_flip)
		"fishhat":
			_scene(false)
			_sprite("ripple",POOL+Vector2(0,56),293)
			hat=_sprite("hat",POOL,228)
			hat.rotation=.21
			_hit(hat,"FloatingHat",_catch_hat)
			bob=hat.create_tween().set_trans(Tween.TRANS_SINE).set_loops()
			bob.tween_property(hat,"position:y",hat.position.y-9.,.88)
			bob.tween_property(hat,"position:y",hat.position.y,.88)
			net=_sprite("net",Vector2(401,723),225)
			_hit(net,"LandingNet",_ready_net)
		"seat":
			_scene(true)
			_sprite("ticket",Vector2(832,188),198)
			for i in SEATS.size():
				var r=Rect2(SEATS[i]-Vector2(129,48),Vector2(258,96))
				g.txt(g.canvas,LABELS[i],r,44,g.CREAM,true)
				g.hotspot(g.canvas,r.grow(11),_lift.bind(i),"Chair"+LABELS[i])

func _arc(t:float,node:Control,start:Vector2,end:Vector2,h:float):
	node.position=start.lerp(end,t)-node.pivot_offset-Vector2(0,4.*h*t*(1.-t))

func _fly(track:Tween,node:Control,end:Vector2,height:float,time:float):
	var start=node.position+node.pivot_offset
	track.tween_method(_arc.bind(node,start,end,height),0.,1.,time)

func _shake(art:Control):
	var t=art.create_tween()
	var a=art.rotation
	for v in [-.12,.12,-.08,0.]:
		t.tween_property(art,"rotation",a+v,.1)

func _toss():
	if action:
		_fetch()
		return
	g.busy=true
	g.fx("rustle")
	var t=hat.create_tween()
	_fly(t,hat,Vector2(688,413),103.,.56)
	t.parallel().tween_property(hat,"rotation",.29,.56)
	t.parallel().tween_property(hat,"scale",Vector2.ONE*.78,.56)
	await t.finished
	action=1
	g.fx("sniff")
	_shake(dog)
	g.busy=false

func _fetch():
	if action==0:
		g.fx("woof")
		_shake(hat)
		return
	g.busy=true
	g.fx("woof")
	var t=dog.create_tween()
	_fly(t,dog,Vector2(884,365),41.,.31)
	await t.finished
	dog.hide()
	hat.hide()
	var runner=_sprite("thief",Vector2(887,353),315)
	runner.flip_h=true
	var dash=runner.create_tween()
	dash.tween_interval(.2)
	dash.tween_property(runner,"scale:x",.07,.1)
	dash.tween_callback(runner.set_flip_h.bind(false))
	dash.tween_property(runner,"scale:x",1.,.1)
	for i in 2:
		var at=Vector2(887+242*i,353)
		dash.tween_method(_arc.bind(runner,at,at+Vector2(242,0),67.),0.,1.,.32)
		dash.tween_callback(g.fx.bind("button",-10.))
	await dash.finished
	_scene(false)
	hat=_sprite("hat",Vector2(408,237),228)
	var splash=hat.create_tween()
	_fly(splash,hat,POOL,145.,.57)
	splash.parallel().tween_property(hat,"rotation",TAU+.21,.57)
	await splash.finished
	_splash(POOL)
	await g.get_tree().create_timer(.69).timeout
	_done("chase")

func _splash(at:Vector2):
	g.fx("spritz")
	var spray=_sprite("splash",at,290)
	spray.scale=Vector2.ONE*.3
	var t=spray.create_tween()
	t.tween_property(spray,"scale",Vector2.ONE,.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(spray,"modulate:a",0.,.31)
	t.parallel().tween_property(spray,"position:y",spray.position.y+30.,.31)
	t.tween_callback(spray.queue_free)

func _ready_net():
	if action:
		_shake(hat)
		return
	action=1
	g.busy=true
	g.fx("cloth")
	var t=net.create_tween()
	_fly(t,net,Vector2(628,587),60.,.38)
	t.parallel().tween_property(net,"scale",Vector2.ONE*1.43,.38)
	await t.finished
	g.busy=false

func _catch_hat():
	if not action:
		_shake(net)
		g.fx("bubble")
		var fish=_sprite("fish",Vector2(785,550),151)
		var hop=fish.create_tween()
		_fly(hop,fish,Vector2(928,552),117.,.53)
		hop.tween_callback(fish.queue_free)
		hop.tween_callback(_splash.bind(Vector2(928,552)))
		return
	g.busy=true
	bob.kill()
	net.move_to_front()
	var dip=net.create_tween()
	_fly(dip,net,Vector2(991,632),45.,.53)
	await dip.finished
	_splash(POOL)
	hat.hide()
	hat=_sprite("wet",POOL,219)
	var lift=net.create_tween().set_trans(Tween.TRANS_SINE)
	var delta=Vector2(-218,-223)
	lift.tween_property(net,"position",net.position+delta,.63)
	lift.parallel().tween_property(hat,"position",hat.position+delta,.63)
	lift.tween_interval(.5)
	await lift.finished
	_done("fishhat")

func _dry():
	if action:
		_shake(hat)
		return
	g.busy=true
	g.fx("button")
	g.fx("rustle")
	var t=fan.create_tween()
	t.tween_property(fan.material,"shader_parameter/speed",1.,.23)
	t.parallel().tween_property(fan.material,"shader_parameter/phase",15.,1.33)
	for i in 7:
		var drop=g.crop("garden_sprites",Rect2(1130,568,272,398),Rect2(770+43*i,604,18,26))
		var arc=drop.create_tween()
		arc.tween_interval(.09*i)
		_fly(arc,drop,Vector2(575-24*i,689),110.+i*8,.46)
		arc.tween_callback(drop.queue_free)
	for i in 3: _shake_later(i*.4)
	t.tween_property(fan.material,"shader_parameter/speed",0.,.2)
	await t.finished
	hat.hide()
	hat=_sprite("hat",Vector2(800,597),465)
	hat.rotation=.16
	_hit(hat,"Brim",_flip)
	g.fx("cloth")
	action=1
	g.busy=false

func _shake_later(delay:float):
	var t=hat.create_tween()
	t.tween_interval(delay)
	t.tween_callback(_shake.bind(hat))

func _flip():
	if not action:
		g.fx("bubble")
		_shake(fan)
		return
	if action==2:
		g.fx("stamp")
		_done("dryhat")
		return
	g.busy=true
	g.fx("paper")
	var flip=hat.create_tween()
	flip.tween_property(hat,"scale:y",.03,.16)
	await flip.finished
	hat.hide()
	hat=_sprite("ticket",BRIM,531)
	_hit(hat,"TicketLining",_flip)
	hat.scale.y=.03
	var open=hat.create_tween()
	open.tween_property(hat,"scale:y",1.,.22)
	await open.finished
	action=2
	g.busy=false

func _lift(i:int):
	if action: return
	if LABELS[i]!=TICKET:
		g.puzzle.street.comic.pop(16+i%5,SEATS[i],194.,.67)
		return
	g.busy=true
	action=1
	g.fx("drawer")
	g.slab(g.canvas,WIDE,Color("#12091794")).mouse_filter=Control.MOUSE_FILTER_STOP
	var reel=_sprite("recorder",SEATS[i],442)
	reel.scale=Vector2.ONE*.14
	_hit(reel,"Recorder",_take)
	var t=reel.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(reel,"position",Vector2(832,465)-reel.pivot_offset,.46)
	t.parallel().tween_property(reel,"scale",Vector2.ONE,.46)
	await t.finished
	g.busy=false

func _take():
	g.fx("accept")
	_done("seat")

func _burst(board:Control):
	# One kernel vanishes at beak height while the others fall back into the cart.
	g.fx("popcorn")
	var start=Vector2(1472,277)
	for i in 6:
		var flake=_sprite("kernel",start,22+i*1.35,board)
		var end=Vector2(1419,258) if i==0 else start+Vector2(15*i-42,8)
		var pop=flake.create_tween()
		pop.tween_interval(i*.045)
		_fly(pop,flake,end,79.+i*11,.47 if i==0 else .63)
		pop.parallel().tween_property(flake,"rotation",5.+i,.47 if i==0 else .63)
		pop.tween_callback(flake.queue_free)

func _panel(id:int,at:Vector2,span:float,hold:float):
	var arc=g.world.get_global_transform_with_canvas()
	g.puzzle.street.comic.pop(id,arc*at,span,hold)

func chain():
	if joke and joke.is_valid(): return
	var board=g.box(g.world,g.FULL)
	board.clip_contents=true
	var bird=_sprite("gull",Vector2(1725,142),146,board)
	bird.flip_h=true
	bird.hide()
	var pot=_sprite("pot",Vector2(837,443),87,board)
	pot.hide()
	pot.pivot_offset=Vector2(43,85)
	joke=board.create_tween()
	joke.tween_callback(_panel.bind(13,Vector2(1355,281),183.,.5))
	joke.tween_interval(.7)
	joke.tween_callback(_burst.bind(board))
	joke.tween_callback(bird.show)
	_fly(joke,bird,Vector2(1479,256),66.,.46)
	joke.tween_callback(g.fx.bind("gull"))
	joke.tween_method(_arc.bind(bird,Vector2(1479,256),Vector2(1046,481),187.),0.,1.,.83)
	joke.tween_callback(_panel.bind(15,Vector2(1151,594),174.,.6))
	joke.tween_method(_arc.bind(bird,Vector2(1046,481),Vector2(834,400),20.),0.,1.,.52)
	joke.tween_callback(pot.show)
	joke.tween_callback(_shake.bind(pot))
	joke.tween_callback(g.fx.bind("cup"))
	joke.tween_method(_arc.bind(bird,Vector2(834,400),Vector2(-130,103),100.),0.,1.,.95)
	joke.tween_callback(_panel.bind(5,Vector2(382,369),192.,.77))
	joke.tween_property(pot,"modulate:a",0.,.42)
	joke.tween_callback(board.queue_free)
