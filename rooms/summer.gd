extends "res://rooms/pair.gd"
## The loose eye doubles as the occulting disc in the observatory.
## A pinned eye can be taken back until both repairs have been sewn.

const THREADS := [Rect2(1016,97,66,82), Rect2(1084,97,64,82), Rect2(1151,97,61,82)]
const MINERALS := [Rect2(1189,400,74,74), Rect2(1263,400,74,74),
	Rect2(1350,400,74,74), Rect2(1420,400,74,74)]
const SPECTRUM := [1,3,2,0]  # white light, amber, green, violet
const DISC := Rect2(741,413,182,182)
const OFFSETS := [-161,-106,-51,0,51,106,161]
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
	# A held tool is an attempt to use it. Don't open an unrelated view
	# or replace the selection with another pickup on a miss.
	if g.sel and id not in ["toy","eye","belly","orrery","insert","drawer","workshop_exit","lab_exit"]:
		g.no()
		return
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
			g.state.thread=true
			g.give("spool",Vector2(980,852))
		"samples": g.open("threads")
		"pattern":
			g.fx("drawer")
			g.give("butterfly",Vector2(514,654))
		"workshop_exit":
			if v("mended",false): g.win()
			else: g.no()
		"mineral_lock": g.open("minerals")
		"blackboard": g.zoom("F",Rect2(700,214,301,151))
		"key":
			g.state.key_found=true
			g.give("key",Vector2(770,596))
		"orrery":
			if g.sel: await _load_disc(Vector2(730,415))
			else: g.open("sun")
		"insert": await _load_disc(Vector2(832,504))
		"drawer":
			if g.sel=="key":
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
			elif id.begins_with("undo"):
				g.state.spectrum.remove_at(int(id.right(1)))
				g.fx("click")
				g.refresh()

func _oval(id:String, x:int, y:int, rx:int, ry:int, kind:String):
	var points := []
	for i in 24:
		var angle := TAU*i/24
		points.append(x+cos(angle)*rx)
		points.append(y+sin(angle)*ry)
	g.shape(id,points,kind)

func _workshop():
	if v("thread",false):
		_fabric(Rect2(1053,801,148,124),Rect2(908,798,148,124),Vector2(.115,.14))
	else:
		g.shape("thread",[920,853,928,825,947,813,959,815,970,827,1005,834,
			1022,831,1037,841,1041,865,1034,892,1022,906,1004,904,995,895,939,886,924,876],"take")
	if not v("off_rug",false):
		_oval("rug",1438,834,33,22,"take")
	else:
		# The other side of the carpet has the same concentric weave.
		_fabric(Rect2(1394,781,104,35),Rect2(1387,809,104,57),Vector2(.17,.09)).flip_v=true
	_repair_layer(Vector2.ZERO,Vector2(1664.0/1672,936.0/941))
	if not v("mended",false):
		# Follow both ears, the notch at the neck and the feet. The wall,
		# pin cushion and mannequin are separate from the stuffed toy.
		g.shape("toy",[874,391,884,354,915,309,943,290,980,267,1024,262,
			1044,251,1076,251,1107,269,1133,310,1154,359,1150,375,1133,381,
			1111,363,1088,296,1064,276,1080,312,1080,342,1068,365,1111,390,
			1150,423,1161,448,1182,436,1207,438,1225,450,1230,478,1215,509,
			1194,527,1161,533,1090,517,1060,535,1010,539,984,526,971,495,
			948,493,933,475,934,452,976,385,948,355,945,412,933,444,
			906,463,888,449,893,404,880,404],"inspect")
	if not v("sorted",false):
		g.shape("samples",[1012,98,1071,96,1075,106,1199,102,1201,173,1011,174],"inspect")
		g.shape("samples",[875,720,884,703,876,681,898,658,907,637,966,627,
			1080,630,1115,642,1129,670,1126,690,1140,709,1135,735,1140,762,
			1126,779,957,796,879,767,866,744],"inspect")
	if not g.linked and not v("patch",false) and not g.has_item("butterfly"):
		g.shape("pattern",[419,617,586,607,594,616,593,677,585,687,421,696,415,690,414,628],"take")
	g.shape("workshop_exit",[1435,83,1664,72,1664,685,1435,678],"travel" if v("mended",false) else "action")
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
	_oval("eye",834,245,46,46,"take" if v("eye",false) else "action")
	if not v("patch",false):
		g.shape("belly",[843,422,864,389,921,397,958,434,990,458,983,519,
			953,593,907,604,883,550,867,484])
	elif v("eye",false):
		# Once pinned, both wings can receive the final stitch.
		g.shape("belly",[813,472,843,471,877,483,913,509,949,483,983,471,
			1015,472,1004,514,986,534,962,541,978,592,964,609,937,602,
			913,587,890,602,858,610,848,596,866,541,843,534,821,510])
	if v("eye",false):
		g.glyph(g.canvas,"bag",Rect2(891,178,48,48),WALNUT)
		g.spot("eye",Rect2(891,178,48,48),"take")

func _fit(id:String):
	var near:bool=g.detail=="toy"
	var target:Vector2
	match id:
		"button": target=Vector2(834,245) if near else Vector2(1052,306)
		"butterfly","needle":
			if id=="needle" and not (v("eye",false) and v("patch",false)):
				g.no()
				return
			target=Vector2(914,541) if near else Vector2(1092,453)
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
	g.crop("E",Rect2(882,619,275,186),Rect2(602,169,697,471))
	var order:Array=v("threads",[1,2,0])
	for i in 3:
		var r=Rect2(385,158+i*169,122,147)
		g.slab(g.canvas,r.grow(6),GOLD if v("picked",-1)==i else Color("#936647"),GOLD,7)
		g.crop("E",THREADS[order[i]],r)
		g.glyph(g.canvas,"arrow",Rect2(534,209+i*169,43,43),PAPER)
		g.spot("swap"+str(i),r.grow(6))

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
	if not v("light",false):
		# The prism, its spectrum and the four specimens share one puzzle.
		g.shape("mineral_lock",[939,579,978,520,987,525,1020,581,1064,587,
			1137,608,1127,621,1082,616,1017,592,950,592],"inspect")
		g.shape("mineral_lock",[1183,468,1183,456,1195,453,1187,439,1199,423,
			1234,409,1247,417,1254,439,1243,455,1249,456,1249,468],"inspect")
		g.shape("mineral_lock",[1267,468,1267,461,1275,458,1264,421,1274,418,
			1282,425,1285,413,1295,405,1304,413,1304,427,1312,422,1316,431,
			1304,460,1314,462,1314,468],"inspect")
		g.shape("mineral_lock",[1354,468,1354,458,1358,455,1352,443,1364,427,
			1377,420,1392,425,1408,441,1400,455,1407,458,1407,468],"inspect")
		g.shape("mineral_lock",[1419,468,1419,458,1426,456,1418,440,1438,424,
			1453,417,1471,426,1480,445,1473,456,1480,458,1480,468],"inspect")
	elif not v("eclipse",false):
		_orrery()
	elif not v("key_found",false):
		g.item("key",Rect2(692,567,167,58))
		g.shape("key",[692,601,716,587,728,588,740,581,746,581,752,570,766,568,
			780,580,853,586,857,594,851,598,851,611,831,611,831,598,
			779,599,767,615,753,614,741,602,730,598,709,624,699,617,708,605],"take")
	if not v("eclipse",false):
		g.spot("blackboard",Rect2(732,243,236,94),"inspect")
	if not v("drawer",false):
		g.spot("drawer",Rect2(662,660,316,47))
	g.shape("lab_exit",[1565,126,1664,78,1664,781,1565,727],"travel" if v("drawer",false) else "action")
	if v("drawer",false): _unlatched(1583,503)

func _orrery():
	# Keep the chalkboard visible through the gaps between the brass arms.
	g.shape("orrery",[650,578,656,557,673,547,663,528,649,525,649,514,
		662,512,680,496,709,496,716,504,715,452,723,450,723,442,
		736,442,736,450,745,452,747,542,775,543,798,553,806,575,
		790,582,727,586,673,583],"inspect")
	for arm in [Rect2(584,449,12,43),Rect2(615,419,11,54),Rect2(651,445,12,75),
			Rect2(590,485,133,11),Rect2(620,467,103,11),Rect2(741,478,136,12),
			Rect2(866,423,12,62),Rect2(802,445,12,79),Rect2(741,515,67,12)]:
		g.spot("orrery",arm,"inspect")
	for planet in [[590,446,11],[620,414,11],[657,438,18],[730,415,33],[808,441,12],[872,418,19]]:
		_oval("orrery",planet[0],planet[1],planet[2],planet[2],"inspect")
	g.shape("orrery",[839,425,891,409,904,410,900,416,849,431,840,431],"inspect")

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
			g.spot("undo"+str(i),r)
		var stone=Rect2(492+171*i,537,163,163)
		g.crop("F",MINERALS[i],stone)
		if i in seq:
			g.slab(g.canvas,stone,Color("#07151daf"))
		else:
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
	g.slab(g.canvas,Rect2(492+171*i,537,163,163),Color("#07151daf"))
	await g.get_tree().create_timer(.35).timeout
	g.busy=false
	if seq!=SPECTRUM:
		g.state.spectrum=[]
		g.refresh()
		g.no()
		return
	g.state.light=true
	g.fx("accept")
	g.open("")
	if not g.linked:
		g.give("button",Vector2(1290,435))

func _sun():
	g.slab(g.canvas,Rect2(304,30,1056,679),INK,GOLD,12,8)
	g.crop("F",Rect2(710,235,284,110),Rect2(527,44,610,236))
	# Keep both outer planets in frame and register the sun at (832,504).
	g.crop("F",Rect2(548,336,370,155),Rect2(346,292,972,407))
	var phase:int=v("phase",0)
	for i in 3:
		var x=646+186*i
		if i<phase: g.glyph(g.canvas,"check",Rect2(x-25,206,50,50),PAPER)
		elif i==phase:
			g.slab(g.canvas,Rect2(x-63,224,126,5),GOLD)
	if not v("loaded",false):
		g.item("button",DISC).modulate.a=.38
		_oval("insert",832,504,84,86,"action")
		return
	occluder=g.item("button",DISC)
	occluder.position.x+=OFFSETS[v("step",0)]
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
