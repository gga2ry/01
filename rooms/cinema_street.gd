extends RefCounted
## Six optional shorts in the same square. A print belongs to a location,
## and can be taken before, during or after the original screening.
const Comic = preload("res://rooms/cinema_comic.gd")
const MODULES = {
	"garden":preload("res://rooms/cinema_garden.gd"),
	"cups":preload("res://rooms/cinema_cups.gd"),
	"toast":preload("res://rooms/cinema_toast.gd"),
	"clocktower":preload("res://rooms/cinema_clock.gd"),
	"party":preload("res://rooms/cinema_develop.gd")
}
const SHORTS := ["garden","cups","toast","clocktower","kittens","audience"]
const FRAMES := [5,6,7,16,3,20]
const KITTENS := ["sail","linen","scooter"]
const LANDMARKS := [Rect2(231,62,90,103), Rect2(1352,26,151,108), Rect2(1323,638,128,132)]
const PAPER := Color("#fff3cc")
const NIGHT := Color("#151622")
const GOLD := Color("#ffd47a")
const PRINT = preload("res://rooms/cinema_print.gdshader")
# The centre of each close-up is a small identifying part of the actor.
const PARTS := [Rect2(.06,.37,.32,.32), Rect2(.33,.18,.36,.36),
	Rect2(.03,.61,.35,.35), Rect2(.45,.12,.32,.32), Rect2(.17,.35,.36,.36)]
const ORDER := [1,3,0,4,2]
const GAGS := {"ice":8,"cherries":9,"album":10,"dog":7,"bike":11,"projector":13,
	"mail":24,"cat":15,"coffee":23,"garden":5,"toast":7,"cups":6,"cart":4,
	"painter":22,"spyglass":12,"seats":17,"window":21,"clocktower":16,
	"screen":20,"fountain":14,"gull":12,"streetlamp":10,"shaker":13,
	"lampchain":19,"case":10,"sail":0,"linen":1,"scooter":2,"clapper":13}
var g
var comic
var episodes={}
var town:Control
var glow:ShaderMaterial
var puzzle_center:Control
var take:Tween

func _init(game):
	g=game
	comic=Comic.new(g)
	for name in MODULES: episodes[name]=MODULES[name].new(g)

func finished(id:String) -> bool:
	return g.state.get(id,false)

func ready() -> bool:
	return SHORTS.all(finished)

func install(material:ShaderMaterial):
	town=g.canvas
	glow=material
	glow.set_shader_parameter("lamp",finished("lamp_on"))
	# On the map the hotel balcony, pastry dog and little cups have their
	# own contours. The bakery dog's original stamp stays on its own button.
	g.shape("garden",[206,371,230,345,289,348,329,370,343,330,377,313,403,319,
		412,354,439,344,463,387,500,394,504,453,402,448,398,420,347,413,330,441,
		262,433,213,405],"inspect")
	g.shape("cups",[251,731,244,709,269,681,299,686,310,693,351,695,344,742,
		362,737,392,723,420,744,409,785,402,816,371,818,353,780,330,763,341,831,
		269,840,256,804,278,767],"inspect")
	g.shape("toast",[783,771,795,752,849,740,880,764,875,835,900,850,881,873,
		882,918,811,925,798,851,786,825],"inspect")
	g.shape("clocktower",[449,115,484,86,525,86,563,118,560,211,462,211],"inspect")
	g.shape("sail",[243,153,275,77,307,148,286,165,246,166],"action")
	g.spot("sail",Rect2(300,43,51,63))
	g.shape("linen",[1365,24,1412,38,1464,41,1506,20,1493,100,1450,113,1363,97],"action")
	g.shape("scooter",[1334,738,1336,695,1357,675,1396,673,1395,649,1427,651,
		1447,724,1428,749,1397,742,1361,761],"action")
	g.shape("gull",[59,10,84,12,103,34,122,35,136,46,103,56,73,61],"action")
	g.shape("streetlamp",[157,524,196,483,235,525,220,589,208,593,213,797,
		232,842,163,841,180,800,185,586,170,575],"action")
	g.shape("case",[42,716,77,704,101,726,94,754,45,740],"inspect")
	g.shape("lampchain",[573,378,698,417,965,453,1158,443,1487,383,1492,415,
		1190,479,1014,498,732,466,573,406],"action")
	g.shape("shaker",[1325,262,1344,236,1383,241,1383,313,1375,370,1330,379,1310,288],"action")
	if g.phase!="done":
		g.shape("fountain",[340,873,364,838,415,832,433,771,485,754,553,832,
			583,865,577,933,337,933],"action")
	if not finished("running"): g.spot("clapper",Rect2(691,61,307,168),"inspect")
	if g.detail or g.puzzle.cut.field.armed: return
	var x=287 if g.phase=="done" else 181
	var photo_button=g.coin(g.page,"photo",x,71,_index,82,finished("party"))
	if ready() and not finished("party"):
		var pulse=photo_button.create_tween().set_loops()
		pulse.tween_property(photo_button,"modulate",GOLD,.54)
		pulse.tween_property(photo_button,"modulate",Color.WHITE,.65)

func _index():
	g.fx("paper")
	g.sel=""
	g.open("shorts")

func react(id:String):
	if not GAGS.has(id): return
	var subject=town.get_node_or_null(NodePath(id))
	if not subject: return
	var at=subject.get_global_rect().get_center()
	var gag=GAGS[id]
	if id=="album" and g.sel=="popcorn": gag=4
	if id=="window" and g.sel!="coupon": gag=4
	if id=="cat" and finished("kittens"): gag=3
	if id=="seats": gag=20 if g.sel=="popcorn" else 17
	comic.pop(gag,at)

func act(id:String) -> bool:
	if g.sel and id in GAGS:
		var allowed=(id=="window" and g.sel=="popcorn") or (id=="cart" and g.sel=="coupon") or (id=="projector" and g.sel in ["crank","bulb"]) or (id=="mail" and g.sel=="star_key")
		if allowed: return false
		react(id)
		return true
	if id in SHORTS:
		_open(id)
	elif id in KITTENS:
		_find(KITTENS.find(id))
	elif id in ["clapper","case"]:
		_index()
	elif id=="seats":
		_open("audience")
	elif id=="streetlamp":
		g.state.lamp_on=not finished("lamp_on")
		glow.set_shader_parameter("lamp",g.state.lamp_on)
		g.fx("lamp")
		react(id)
	elif id in ["lampchain","shaker"]:
		glow.set_shader_parameter("ripple",0.)
		var t=town.create_tween()
		t.tween_property(glow,"shader_parameter/ripple",1.,1.18)
		react(id)
	elif id=="gull" or (id=="fountain" and g.phase!="done"):
		react(id)
	elif id=="mail" and not finished("encore"):
		react(id)
	else: return false
	return true

func _open(id:String):
	g.fx("shutter" if id=="party" else "click")
	g.open(id)

func show(id:String):
	if id in episodes: episodes[id].detail()
	elif id=="shorts": _sheet()
	elif id=="audience": _audience()
	elif id=="kittens": _kittens()
	if id in SHORTS or id=="party":
		var link=g.coin(g.page,"photo",76,73,_index,84)
		if finished(id):
			var seal=g.slab(link,Rect2(50,53,43,43),GOLD,NIGHT,22)
			g.glyph(seal,"check",Rect2(8,8,27,27),NIGHT)
			g.appear(seal,9,.22)

func _photo(parent,id:int,center:Vector2,size:float,done:bool):
	var board=g.slab(parent,Rect2(center-Vector2.ONE*size*.5,Vector2.ONE*size),PAPER,NIGHT,6,5)
	var art=comic.still(board,id,Rect2(Vector2.ZERO,board.size).grow(-12))
	if not done:
		var m=ShaderMaterial.new()
		m.shader=PRINT
		art.material=m
	var stamp=g.slab(board,Rect2(size-62,size-62,51,51),GOLD if done else NIGHT,PAPER,25)
	g.glyph(stamp,"check" if done else "inspect",Rect2(10,10,31,31),NIGHT if done else PAPER)
	return board

func _sheet():
	var book=g.slab(g.canvas,Rect2(296,42,1072,848),NIGHT,Color("#e1bc7c"),20,8)
	book.mouse_filter=Control.MOUSE_FILTER_STOP
	for j in 2:
		for i in 12:
			g.slab(book,Rect2(20+1002*j,28+67*i,30,38),Color("#514646"),g.INVISIBLE,4)
	var missing:Array[Control]=[]
	for i in SHORTS.size():
		var id=SHORTS[i]
		var pos=Vector2(520+312*(i%3),240+316*floori(i/3.))
		var print_card=_photo(g.canvas,FRAMES[i],pos,279,finished(id))
		var tap=g.hotspot(g.canvas,print_card.get_rect(),_open.bind(id),id,"inspect")
		if not finished(id): missing.append(print_card)
		g._accent(tap,print_card)
	var live=ready()
	var button=g.coin(g.canvas,"photo" if live else "lock",832,795,_print.bind(missing),108,live)
	if not live: button.item_target=false
	for i in SHORTS.size():
		var x=590+65*i+(158 if i>2 else 0)
		g.slab(g.canvas,Rect2(x-15,780,30,30),GOLD if finished(SHORTS[i]) else g.INVISIBLE,PAPER,15)

func _print(missing:Array[Control]):
	if ready(): _open("party")
	else:
		g.fx("knock")
		for art in missing:
			var tween=art.create_tween()
			tween.tween_property(art,"rotation",-.04,.08)
			tween.tween_property(art,"rotation",.04,.12)
			tween.tween_property(art,"rotation",0.,.08)

func _find(i:int):
	var fresh=not finished("kit_"+str(i))
	g.state["kit_"+str(i)]=true
	var complete=finished("kit_0") and finished("kit_1") and finished("kit_2")
	var at=town.get_node(KITTENS[i]).get_global_rect().get_center()
	if complete and not finished("kittens"):
		g.state.kittens=true
		g.refresh()
		var t=g.page.create_tween()
		t.tween_interval(1.28)
		t.tween_callback(comic.pop.bind(3,at,268.,1.4,true))
	comic.pop(i,at,253.,1.22 if fresh else .93)
	if i==1: g.fx("purr",-12)

func _kittens():
	var card=g.slab(g.canvas,Rect2(238,55,1188,810),PAPER,NIGHT,16,6)
	card.mouse_filter=Control.MOUSE_FILTER_STOP
	var cat=g.crop("neighbours",Rect2(839,3,830,464),Rect2(520,82,624,349))
	cat.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	g.hotspot(g.canvas,cat.get_rect(),_yawn,"Meow")
	for i in 3:
		var done=finished("kit_"+str(i))
		var center=Vector2(474+358*i,634)
		var photo=_photo(g.canvas,i,center,304,done)
		if not done:
			# Show a piece of the actual search area to identify the landmark.
			var hint=g.crop("G",LANDMARKS[i],Rect2(center-Vector2.ONE*140,Vector2.ONE*280))
			hint.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			photo.get_child(1).reparent(hint,false)
		g.hotspot(g.canvas,photo.get_rect(),_look.bind(i),"Clue"+str(i),"inspect")

func _look(i:int):
	if finished("kit_"+str(i)):
		comic.pop(i,Vector2(474+358*i,566))
		return
	g.open("")
	g.puzzle.view.focus(LANDMARKS[i].get_center())

func _yawn():
	comic.pop(3 if finished("kittens") else 15,Vector2(832,434))

func _audience():
	# Guess the source of five noises. The cropped detail is also a
	# complete visual clue for players with the sound off.
	var stage=g._photo(g.canvas,"mariners",Rect2(150,143,1364,768))
	stage.mouse_filter=Control.MOUSE_FILTER_STOP
	for i in 5:
		var x=150+g.puzzle.film.CAST[i]*1364./1672.
		g.hotspot(g.canvas,Rect2(x-105,357,210,494),_listen.bind(i),"Actor"+str(i))
	var progress=g.state.get("noises",0)
	if finished("audience"): return
	puzzle_center=g.slab(g.canvas,Rect2(712,22,240,230),NIGHT,GOLD,16,5)
	comic.still(puzzle_center,16+ORDER[progress],Rect2(18,13,204,204),PARTS[ORDER[progress]])
	g.coin(g.canvas,"sound",633,87,_cue,88)
	g.hotspot(g.canvas,puzzle_center.get_rect(),_cue,"Listen")
	for i in 5:
		g.slab(g.canvas,Rect2(980+i*49,70,31,31),GOLD if i<progress else NIGHT,PAPER,16)
	_cue()

func _cue():
	comic.sound(16+ORDER[g.state.get("noises",0)])
	var pulse=puzzle_center.create_tween()
	puzzle_center.pivot_offset=puzzle_center.size*.5
	pulse.tween_property(puzzle_center,"scale",Vector2.ONE*1.06,.1)
	pulse.tween_property(puzzle_center,"scale",Vector2.ONE,.24)

func _listen(i:int):
	var point=Vector2(150+g.puzzle.film.CAST[i]*1364./1672.,611)
	var progress=g.state.get("noises",0)
	comic.pop(16+i,point,260.,.62)
	if finished("audience") or i!=ORDER[progress]: return
	g.busy=true
	g.state.noises=progress+1
	if progress==4: g.state.audience=true
	g.save()
	await g.get_tree().create_timer(1.13).timeout
	g.fx("stamp",-10)
	g.busy=false
	g.refresh()

func cast_reactions():
	# The developed print is a second set of clickable outtakes.
	for face in [[240,454,5],[614,561,7],[746,338,21],[1001,307,13],
		[1051,526,6],[1250,640,6],[1370,754,3],[287,746,22],[461,753,23],[889,101,12],[489,205,16]]:
		var at=Vector2(face[0],face[1])
		var r=Rect2(at-Vector2(80,84),Vector2(160,168))
		g.hotspot(g.canvas,r,_outtake.bind(face[2],at),"Outtake"+str(face[2]))
	g.hotspot(g.canvas,Rect2(759,544,166,190),_outtake.bind(7,Vector2(845,610)),"Puppy")
	g.hotspot(g.canvas,Rect2(1086,226,117,89),_retake,"Slate")

# The slate on the finished print starts a silent-comedy retake. Like the
# other outtakes it can be interrupted by touching any individual face.
func _retake():
	if take and take.is_valid(): take.kill()
	g.fx("shutter")
	take=g.canvas.create_tween()
	for moment in [[12,889,101],[13,1026,280],[5,240,454],[7,820,579],[3,1370,754]]:
		var at=Vector2(moment[1],moment[2])
		take.tween_interval(.26 if moment[0]==12 else 1.03)
		take.tween_callback(comic.pop.bind(moment[0],at,251.,.66))
	take.tween_interval(1.35)
	take.tween_callback(g.fx.bind("shutter"))
	take.tween_property(episodes.party.photo,"self_modulate",Color(1.7,1.7,1.7),.09)
	take.tween_property(episodes.party.photo,"self_modulate",Color.WHITE,.39)

func _outtake(id:int,at:Vector2):
	if take and take.is_valid():
		take.kill()
		episodes.party.photo.self_modulate=Color.WHITE
	comic.pop(id,at)
