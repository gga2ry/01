extends "res://rooms/pair.gd"
## The loose eye doubles as the occulting disc in the observatory.
## A pinned eye can be taken back until both repairs have been sewn.

const THREADS := [Rect2(1016,97,66,82), Rect2(1084,97,64,82), Rect2(1151,97,61,82)]
const MINERALS := [Rect2(1189,393,74,82), Rect2(1266,393,70,82),
	Rect2(1354,393,71,82), Rect2(1425,393,73,82)]
const SPECTRUM := [1,3,2,0]  # white light, amber, green, violet
const OFFSETS := [-220,-145,-69,0,69,145,220]
const ALIGN := [2,3,4]
const RABBIT := Rect2(861,225,390,320)
const TOY_VIEW := Rect2(442,81,780,640)
const GOLD := Color("#ffd78e")
const WALNUT := Color("#372117")
const INK := Color("#13262e")
const PAPER := Color("#ffebbc")
const SEAM := """
shader_type canvas_item;
uniform vec4 region;
uniform vec2 feather;
void fragment() {
    vec2 p = (UV / TEXTURE_PIXEL_SIZE - region.xy) / region.zw;
    vec2 edge = smoothstep(vec2(0.0),feather,min(p,1.0-p));
    COLOR.a *= edge.x * edge.y;
}
"""
var cutout: Shader
var occluder: Control

func combine(a:String, b:String) -> String:
	if (a=="pin" and b=="spool") or (b=="pin" and a=="spool"):
		return "needle"
	return ""

func paint():
	if g.room=="E":
		_workshop()
	else:
		_lab()

func detail(id:String):
	match id:
		"toy": _toy()
		"threads": _threads()
		"minerals": _minerals()
		"sun": _sun()

func act(id:String):
	match id:
		"toy":
			if g.sel in ["button","butterfly","needle"]:
				await _fit(g.sel)
			elif g.sel:
				g.no()
			else:
				g.open("toy")
		"eye","belly":
			if g.sel=="needle": await _fit("needle")
			elif id=="eye" and g.sel=="button": await _fit("button")
			elif id=="belly" and g.sel=="butterfly": await _fit("butterfly")
			elif id=="eye" and v("eye",false) and not v("mended",false) and not g.sel:
				g.state.eye=false
				g.give("button",Vector2(834,245))
			else: g.no()
		"rug":
			g.state.off_rug=true
			g.give("button",Vector2(1438,835))
		"thread":
			if v("thread",false): g.zoom("E",Rect2(394,196,357,344))
			else:
				g.state.thread=true
				g.give("spool",Vector2(980,852))
		"basket":
			if v("sorted",false): g.zoom("E",Rect2(787,387,135,136))
			else: g.open("threads")
		"pattern":
			if not g.linked and not v("patch",false) and not g.has_item("butterfly"):
				g.fx("drawer")
				g.give("butterfly",Vector2(514,654))
			elif g.linked: g.zoom("F",Rect2(1355,278,146,110))
			else: g.zoom("E",Rect2(554,13,270,274))
		"workshop_exit":
			if v("mended",false): g.win()
			else: g.no()
		"mineral_lock":
			if not v("light",false): g.open("minerals")
			else: g.zoom("F",Rect2(825,503,355,137))
		"undo_mineral":
			var seq:Array=v("spectrum",[])
			if not seq.is_empty(): seq.pop_back()
			g.state.spectrum=seq
			g.fx("click")
			g.refresh()
		"cabinet": g.zoom("F",Rect2(1355,278,146,110))
		"blackboard": g.zoom("F",Rect2(700,214,301,151))
		"orrery":
			if v("eclipse",false) and not v("key_found",false):
				g.state.key_found=true
				g.give("key",Vector2(770,596))
			elif not v("light",false): g.open("minerals")
			elif g.sel=="button": await _load_disc(Vector2(730,415))
			elif v("eclipse",false): g.zoom("F",Rect2(557,369,379,224))
			else: g.open("sun")
		"insert": await _load_disc(Vector2(832,504))
		"drawer":
			if v("drawer",false): g.zoom("F",Rect2(1355,278,146,110))
			elif g.sel=="key":
				await g.use_item(Vector2(823,675))
				g.state.drawer=true
				g.fx("drawer")
				if g.linked: g.give("butterfly",Vector2(820,675))
				else: g.refresh()
			else: g.no()
		"lab_exit":
			if not v("drawer",false): g.no()
			elif g.linked: g.travel()
			else: g.win()
		_:
			if id.begins_with("swap"): _swap(int(id.right(1)))
			elif id.begins_with("gem"): _choose_gem(int(id.right(1)))

func _workshop():
	if v("thread",false):
		_fabric(Rect2(1053,801,148,124),Rect2(908,798,148,124),Vector2(.115,.14))
	if not v("off_rug",false):
		g.spot("rug",Rect2(1374,776,118,113))
	else:
		# The other side of the carpet has the same concentric weave.
		_fabric(Rect2(1394,781,104,35),Rect2(1387,809,104,57),Vector2(.17,.09)).flip_v=true
	_repair_layer(Vector2.ZERO,Vector2(1664.0/1672,936.0/941))
	g.spot("toy",Rect2(876,244,356,295))
	g.spot("thread",Rect2(870,813,199,115))
	g.spot("thread",Rect2(392,203,367,320))
	g.spot("basket",Rect2(624,637,235,190))
	g.spot("basket",Rect2(1001,51,229,146))
	g.spot("basket",Rect2(757,389,114,134))
	g.spot("basket",Rect2(887,604,268,191))
	g.spot("pattern",Rect2(391,603,205,211))
	g.spot("workshop_exit",Rect2(1434,84,220,594))
	if v("mended",false): _unlatched(1492,441)

func _unlatched(x:int,y:int):
	if g.phase!="play": return
	g.slab(g.canvas,Rect2(x-39,y-39,78,78),INK,PAPER,39,3)
	g.glyph(g.canvas,"unlocked",Rect2(x-25,y-25,50,50),PAPER)

func _fabric(source:Rect2, dest:Rect2, feather:Vector2) -> TextureRect:
	if not cutout:
		cutout=Shader.new()
		cutout.code=SEAM
	var cloth=g.crop("E",source,dest)
	var mat=ShaderMaterial.new()
	mat.shader=cutout
	mat.set_shader_parameter("region",Vector4(source.position.x,source.position.y,source.size.x,source.size.y))
	mat.set_shader_parameter("feather",feather)
	cloth.material=mat
	return cloth

func _repair_layer(origin:Vector2, factor:Vector2):
	if v("mended",false):
		# The final stitch uses the original embroidered cross on the other eye.
		_fabric(Rect2(979,299,44,44),Rect2(origin+Vector2(1035,285)*factor,Vector2(44,44)*factor),Vector2(.20,.20))
	elif v("eye",false):
		g.item("button",Rect2(origin+Vector2(1038,288)*factor,Vector2(38,38)*factor)).modulate.a=.92
	if v("patch",false):
		var patch=g.item("butterfly",Rect2(origin+Vector2(1045,411)*factor,Vector2(104,88)*factor))
		patch.modulate=Color(1,.91,.83,.94)

func _toy():
	g.slab(g.canvas,TOY_VIEW.grow(11),WALNUT,GOLD,7,9)
	g.crop("E",RABBIT,TOY_VIEW)
	_repair_layer(TOY_VIEW.position-RABBIT.position*2,Vector2(2,2))
	g.spot("eye",Rect2(760,170,150,146))
	g.spot("belly",Rect2(779,421,264,196))
	if v("eye",false) and not v("mended",false):
		g.glyph(g.canvas,"bag",Rect2(891,178,48,48),WALNUT)
		g.spot("eye",Rect2(901,148,92,97))

func _fit(id:String):
	var near:bool=g.detail=="toy"
	var target:Vector2
	match id:
		"button": target=Vector2(834,245) if near else Vector2(1052,306)
		"butterfly": target=Vector2(914,531) if near else Vector2(1092,447)
		"needle":
			if not (v("eye",false) and v("patch",false)):
				g.no()
				return
			target=Vector2(914,531) if near else Vector2(1092,447)
	await g.use_item(target)
	match id:
		"button": g.state.eye=true
		"butterfly": g.state.patch=true
		"needle":
			g.state.mended=true
			g.fx("accept")
			g.open("")
			return
	g.fx("cloth")
	g.refresh()

func _threads():
	# Move the thread samples until the rows match the folded cloth.
	g.slab(g.canvas,Rect2(323,102,1018,613),WALNUT,GOLD,22,8)
	g.crop("E",Rect2(882,619,275,186),Rect2(602,154,697,507))
	var order:Array=v("threads",[1,2,0])
	for i in 3:
		var r=Rect2(385,158+i*169,122,147)
		g.slab(g.canvas,r.grow(6),GOLD if v("picked",-1)==i else Color("#936647"),GOLD,7)
		g.crop("E",THREADS[order[i]],r)
		g.glyph(g.canvas,"arrow",Rect2(534,209+i*169,43,43),PAPER)
		g.spot("swap"+str(i),r.grow(8))

func _swap(index:int):
	var start:int=v("picked",-1)
	var order:Array=v("threads",[1,2,0])
	if start<0:
		g.state.picked=index
	else:
		var first=order[start]
		order[start]=order[index]
		order[index]=first
		g.state.threads=order
		g.state.picked=-1
	if order==[0,1,2]:
		g.state.sorted=true
		g.fx("accept")
		g.open("")
		g.give("pin",Vector2(839,436))
	else:
		g.fx("cloth")
		g.refresh()

func _lab():
	g.spot("mineral_lock",Rect2(910,482,231,155))
	g.spot("mineral_lock",Rect2(1164,384,354,101))
	g.spot("blackboard",Rect2(685,203,309,145))
	g.spot("cabinet",Rect2(1358,274,141,103))
	g.spot("orrery",Rect2(553,352,350,270))
	g.spot("drawer",Rect2(647,641,345,78))
	g.spot("lab_exit",Rect2(1542,117,122,642))
	if v("eclipse",false) and not v("key_found",false):
		g.item("key",Rect2(692,567,167,58))
	if v("drawer",false): _unlatched(1583,503)

func _minerals():
	g.slab(g.canvas,Rect2(299,45,1066,695),INK,PAPER,18,10)
	g.crop("F",Rect2(832,500,342,139),Rect2(453,70,758,308))
	var seq:Array=v("spectrum",[])
	# One incident ray, the prism, then three outgoing wavelengths.
	var xs=[484,772,939,1106]
	g.glyph(g.canvas,"arrow",Rect2(655,410,68,68),PAPER)
	for i in 4:
		var r=Rect2(xs[i],395,106,106)
		g.slab(g.canvas,r.grow(4),Color("#091519"),GOLD if i==seq.size() else Color("#836d4d"),7)
		if i<seq.size():
			g.crop("F",MINERALS[seq[i]],r)
			g.spot("undo_mineral",r)
		var stone=Rect2(492+171*i,532,163,173)
		g.crop("F",MINERALS[i],stone)
		if i in seq:
			g.slab(g.canvas,stone,Color("#07151daf"))
		g.spot("gem"+str(i),stone)

func _choose_gem(i:int):
	var seq:Array=v("spectrum",[])
	if i in seq:
		g.no()
		return
	seq.append(i)
	g.state.spectrum=seq
	g.fx("cup")
	if seq.size()<4:
		g.refresh()
		return
	g.busy=true
	# Do not persist a four-gem attempt before its result is known.
	g.crop("F",MINERALS[i],Rect2(1106,395,106,106))
	g.slab(g.canvas,Rect2(492+171*i,532,163,173),Color("#07151daf"))
	await g.get_tree().create_timer(.35).timeout
	g.busy=false
	if seq!=SPECTRUM:
		g.state.spectrum=[]
		g.refresh()
		g.no()
		return
	g.state.light=true
	g.fx("accept")
	if g.linked:
		g.open("sun")
	else:
		g.open("")
		g.give("button",Vector2(1290,435))

func _sun():
	g.slab(g.canvas,Rect2(304,30,1056,679),INK,GOLD,12,8)
	g.crop("F",Rect2(710,235,284,110),Rect2(527,44,610,236))
	g.crop("F",Rect2(597,357,270,113),Rect2(346,292,972,407))
	var phase:int=v("phase",0)
	for i in 3:
		var x=646+186*i
		if i<phase: g.glyph(g.canvas,"check",Rect2(x-25,206,50,50),PAPER)
		elif i==phase:
			g.slab(g.canvas,Rect2(x-63,224,126,5),GOLD)
	if not v("loaded",false):
		g.item("button",Rect2(709,381,246,246)).modulate.a=.38
		g.spot("insert",Rect2(675,354,314,300))
		return
	occluder=g.item("button",Rect2(709+OFFSETS[v("step",0)],381,246,246))
	g.coin(g.canvas,"back",226,504,_slide.bind(-1),110)
	g.coin(g.canvas,"arrow",1438,504,_slide.bind(1),110)
	g.coin(g.canvas,"check",832,808,_expose,119,true)

func _load_disc(target:Vector2):
	if g.sel!="button" or v("loaded",false):
		g.no()
		return
	await g.use_item(target)
	g.state.loaded=true
	g.open("sun")

func _slide(delta:int):
	if g.busy: return
	var index:int=v("step",0)
	var next=clampi(index+delta,0,OFFSETS.size()-1)
	if next==index:
		g.no()
		return
	g.state.step=next
	g.fx("button")
	g.refresh()
	var target=occluder.position.x
	occluder.position.x+=OFFSETS[index]-OFFSETS[next]
	occluder.create_tween().tween_property(occluder,"position:x",target,.12).set_trans(Tween.TRANS_SINE)

func _expose():
	if g.busy: return
	var phase:int=v("phase",0)
	if v("step",0)!=ALIGN[phase]:
		g.no()
		return
	g.state.phase=phase+1
	g.fx("lamp")
	if phase<2:
		g.refresh()
	else:
		g.state.eclipse=true
		g.fx("accept")
		g.open("")
		if g.linked: g.give("button",Vector2(730,415))
