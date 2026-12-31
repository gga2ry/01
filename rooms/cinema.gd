extends "res://rooms/puzzle.gd"
## Interactions stay on the same plane as the ink. The rooftop has no exit
## door: the finished screening stays open for browsing and the night letter.
const MapView = preload("res://rooms/rooftop_view.gd")
const Tin = preload("res://rooms/cinema_tin.gd")
const Film = preload("res://rooms/cinema_film.gd")
const Evening = preload("res://rooms/roof_light.gd")
const SUN = preload("res://rooms/summer_water.gdshader")
const INK = preload("res://rooms/stamp_ink.gdshader")
const PAPER = Vector2(1672,941)
const GUESTS = ["ice","cherries","dog"]
const SCENES = ["spyglass","coffee","painter","cat"]
const WITH_BAG = Rect2(192,30,1280,720)
const LARGE = Rect2(160,90,1344,756)
const BUCKET = Rect2(952,379,248,326)
const KEY = Rect2(0,0,128,128)
const SILL = Vector2(786,610)
const CRANK_BOX = Rect2(1133,187,398,307)
const AXLE = Vector2(1162,446)

var view
var tin
var film
var turning:Control
var light:ShaderMaterial
var projected:Control
var bucket:Control
var starting=false
var latest_stamp=""

func _init(game):
	super(game)
	view=MapView.new(g)
	tin=Tin.new(g)
	film=Film.new(g)

func show_bag() -> bool:
	return g.detail in ["","machine","window","cart"]

func notice(message:String,icon:String,hold:float) -> Panel:
	var text_width=ceilf(g.SERIF.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,34).x)
	var width=text_width+96.
	var gold=Color("#ffd692")
	var panel=g.slab(g.page,Rect2((g.W-width)*.5,846,width,68),Color("#14151ef5"),gold,22,3)
	panel.name="CinemaNotice"
	g.glyph(panel,icon,Rect2(21,16,36,36),gold)
	g.txt(panel,message,Rect2(70,0,text_width+2.,68),34,g.CREAM,true).name="Caption"
	var fade=panel.create_tween()
	fade.tween_property(panel,"modulate:a",0.,.35).set_delay(hold)
	fade.tween_callback(panel.queue_free)
	return panel

func town(scene:TextureRect):
	var water=ShaderMaterial.new()
	water.shader=SUN
	water.set_shader_parameter("rolling",bool(v("running")))
	scene.material=water
	if v("running"):
		projected=film.project()
		if starting: projected.modulate.a=0.
		light=Evening.install(g,0. if starting else 1.)
	# World targets are above the night filter. This also keeps hover outlines
	# equally legible on a pale facade and in the shadows of the arcade.
	g.canvas=g.box(g.world,Rect2(Vector2.ZERO,PAPER))
	g.canvas.scale=g.FULL.size/PAPER
	_terrace()
	_square()
	if g.phase=="done" and not g.detail:
		g.coin(g.page,"check",181,71,g._home,82,true)

func _terrace():
	if v("running"): g.shape("screen",[681,52,1009,52,1008,236,682,256],"inspect")
	else:
		g.shape("projector",[1200,220,1240,218,1240,207,1218,188,1214,148,1228,126,1257,124,
			1276,146,1282,151,1299,134,1325,136,1344,164,1340,199,1324,216,1328,260,1310,299,
			1250,303,1226,289,1228,257,1200,252],"inspect")
		g.shape("projector",[1310,277,1327,267,1339,241,1367,236,1387,253,1376,293,1378,369,
			1325,375,1330,321,1309,303],"inspect")
	g.shape("cart",[1395,236,1412,211,1452,198,1507,205,1549,224,1549,252,1535,256,
		1549,322,1545,380,1487,403,1444,398,1404,382,1393,321,1410,310,1411,252,1395,250],"inspect")
	# The backs of the five seats are a second, reachable view of the clue.
	g.shape("seats",[690,325,714,298,714,260,761,253,789,312,809,312,820,270,
		879,263,901,277,907,320,925,284,1028,277,1038,311,1070,269,1104,284,
		1127,321,1144,289,1204,280,1234,330,1214,416,686,423],"inspect")

func _square():
	g.shape("album",[50,668,72,610,128,607,157,633,157,668,189,662,168,753,119,772,
		78,746,49,695],"inspect")
	g.shape("ice",[174,252,189,228,213,230,229,253,214,283,234,287,231,310,211,312,
		210,327,185,321,189,287],"action")
	g.shape("cherries",[600,837,620,822,624,790,675,785,704,824,730,837,749,866,
		741,905,698,899,682,878,650,874,620,888],"action")
	g.shape("dog",[883,845,933,851,974,837,1007,849,992,885,998,913,902,911],"action")
	g.shape("bike",[265,609,311,583,315,549,365,536,378,580,451,559,499,619,
		495,690,380,699,317,686,310,660,269,673],"inspect")
	g.shape("window",[866,511,965,518,965,632,920,649,850,632,854,598,869,598],"inspect")
	g.shape("mail",[1517,726,1547,701,1574,704,1603,717,1592,747,1589,840,
		1531,854,1520,834,1525,743],"inspect")
	g.glyph(g.canvas,"star",Rect2(1550,769,18,18),Color("#b13728"))
	g.shape("spyglass",[138,146,171,126,201,140,225,141,221,173,199,184,196,224,157,220],"inspect")
	g.shape("coffee",[570,630,621,610,650,625,674,683,701,680,711,647,750,636,782,662,
		759,764,672,778,590,747],"inspect")
	g.shape("painter",[1080,717,1115,666,1159,681,1188,671,1238,678,1225,774,1167,764,
		1164,808,1093,803],"inspect")
	g.shape("cat",[1109,604,1119,578,1141,580,1162,572,1199,578,1209,609,1193,645,1167,640,
		1177,609,1121,614],"inspect")
	if _key_waiting():
		var glint=g.item("star_key",Rect2(1142,597,32,32))
		glint.rotation=-PI/4.
		glint.pivot_offset=glint.size*.5
		var sparkle=glint.create_tween().set_loops()
		sparkle.tween_property(glint,"modulate",Color(1.6,1.45,1.1),.75)
		sparkle.tween_property(glint,"modulate",Color.WHITE,1.0)
		g.spot("cat",Rect2(1133,606,47,29),"inspect")

func _key_waiting():
	return g.phase=="done" and not v("encore") and not g.has_item("star_key")

func _plate(id:String,rect:=WITH_BAG):
	var panel=g.box(g.canvas,Rect2(rect.position,PAPER))
	panel.scale=rect.size/PAPER
	g.canvas=panel
	var painting=g._photo(panel,id,Rect2(Vector2.ZERO,PAPER))
	painting.mouse_filter=Control.MOUSE_FILTER_STOP
	return painting

func detail(id:String):
	match id:
		"album": _album()
		"tin": tin.detail()
		"cart":
			_plate("popcorn_cart")
			if not v("paid"):
				g.shape("slot",[270,385,609,303,664,464,517,507,518,624,625,628,
					625,741,290,739,290,623,431,621,424,544,310,568,254,430])
			elif not v("trade") and not g.has_item("popcorn"):
				var shadow=g.item("popcorn",BUCKET)
				shadow.self_modulate=Color("#160c0875")
				shadow.pivot_offset=Vector2(124,322)
				shadow.scale=Vector2(1.06,.109)
				shadow.position.x+=22
				bucket=g.pickup("popcorn","popcorn",BUCKET)
		"window":
			_plate("bulb_happy" if v("trade") else "bulb_wait")
			if not v("trade"):
				g.shape("neighbour",[557,465,589,316,711,249,857,285,918,402,
					980,752,955,799,627,794,647,593])
				g.shape("neighbour",[1001,145,1070,78,1190,10,1307,16,1450,109,
					1467,279,1393,391,1217,441,1065,370,988,246])
				g.shape("neighbour",[341,713,384,642,411,575,479,553,531,583,
					598,673,579,814,364,812])
		"machine": _machine()
		"film": film.detail()
		"encore": _plate("encore",Rect2(112,63,1440,810))
		"spyglass","coffee":
			g._photo(g.canvas,id,Rect2(240,137,1184,662))
		"painter","cat":
			var origin=Vector2(839 if id=="cat" else 3,3)
			var snap=g.crop("neighbours",Rect2(origin,Vector2(830,464)),Rect2(240,137,1184,662))
			snap.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			if id=="cat" and _key_waiting():
				# Rest on the sill at the cat's paws. Rotate the alpha mask
				# and drawing together around the shaft, as in the wide shot.
				g.canvas=g.box(g.canvas,Rect2(SILL-KEY.get_center(),KEY.size))
				g.canvas.pivot_offset=KEY.get_center()
				g.canvas.rotation=-PI/4.
				var shade=g.item("star_key",Rect2(-3,5,128,128))
				shade.self_modulate=Color("#60391d77")
				g.pickup("star_key","star_key",KEY)

func _album():
	var paper=_plate("festival",LARGE)
	var stamps:Array=v("stamps",[])
	var ink=ShaderMaterial.new()
	ink.shader=INK
	ink.set_shader_parameter("collected",Vector3(float("ice" in stamps),float("cherries" in stamps),float("dog" in stamps)))
	paper.material=ink
	for i in 3:
		if not GUESTS[i] in stamps: continue
		var seal=g.slab(g.canvas,Rect2(506+429*i,514,85,85),Color("#ba3d2c"),Color("#fff2c7"),43)
		g.glyph(seal,"check",Rect2(12,12,61,61))
		if latest_stamp==GUESTS[i]:
			seal.pivot_offset=seal.size*.5
			seal.scale=Vector2.ONE*1.8
			seal.create_tween().tween_property(seal,"scale",Vector2.ONE,.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	latest_stamp=""
	if not v("paid") and not g.has_item("coupon"):
		var prize=Rect2(687,657,298,195)
		if stamps.size()==3: g.pickup("coupon","coupon",prize)
		else: g.item("coupon",prize).self_modulate=Color("#9a685e45")

func _machine():
	_plate("machine")
	if v("lit"):
		var well=g.box(g.canvas,Rect2(580,250,266,355))
		well.clip_contents=true
		g.Items.place(g,well,"bulb",Rect2(0,0,266,460))
		g.crop("machine",Rect2(643,604,141,19),Rect2(643,604,141,19))
	else:
		g.shape("socket",[508,261,556,207,872,207,912,259,912,649,864,700,553,700,508,645])
	if v("wound"):
		turning=g.item("crank",CRANK_BOX)
		turning.pivot_offset=AXLE-CRANK_BOX.position
		g.crop("machine",Rect2(1142,424,39,43),Rect2(1142,424,39,43))
		g.shape("spin",[1139,403,1248,374,1271,235,1303,225,1326,196,1518,186,
			1540,275,1496,317,1349,304,1314,438,1171,494])
	var ring=[]
	for j in 40:
		var p=Vector2(1150,450)+Vector2.from_angle(TAU*j/40.)*98
		ring.append_array([p.x,p.y])
	g.shape("spin" if v("wound") else "spindle",ring)

func act(id:String):
	if id in GUESTS:
		if g.sel: return g.no()
		var stamps:Array=v("stamps",[]).duplicate()
		if id not in stamps:
			stamps.append(id)
			g.state.stamps=stamps
			latest_stamp=id
			g.fx("stamp")
		else: g.fx("paper")
		g.open("album")
		return
	if id in SCENES:
		if g.sel: return g.no()
		g.fx({"cat":"purr","coffee":"cup","spyglass":"click","painter":"paper"}[id])
		g.open(id)
		return
	match id:
		"coupon","star_key","crank","popcorn":
			var at={"coupon":Vector2(836,764),"star_key":KEY.get_center(),"crank":Vector2(821,464),"popcorn":BUCKET.get_center()}
			await g.give(id,at[id])
			g.open("")
		"seats":
			if g.sel: return g.no()
			view.focus(Vector2(946,249))
		"album","bike":
			if g.sel: return g.no()
			g.fx("paper" if id!="bike" else "drawer")
			g.open("tin" if id=="bike" else id)
		"screen":
			if g.sel: return g.no()
			g.open("film")
		"cart","window","projector":
			var which={"cart":"cart","window":"window","projector":"machine"}[id]
			if g.sel:
				if which=="machine" and g.sel in ["crank","bulb"]:
					g.open(which)
					await _install(g.sel)
				elif id=="cart" and g.sel=="coupon":
					g.open(which)
					await _pay()
				elif id=="window" and g.sel=="popcorn":
					g.open(which)
					await _trade()
				else: g.no()
			else:
				g.fx("click")
				g.open(which)
		"slot":
			if g.sel=="coupon": await _pay()
			elif g.sel: g.no()
			else: g.fx("knock")
		"neighbour":
			if g.sel=="popcorn": await _trade()
			else: g.no()
		"socket","spindle":
			var part="crank" if id=="spindle" else "bulb"
			if g.sel==part: await _install(part)
			elif g.sel: g.no()
			else: await _impression(part)
		"spin":
			if g.sel: g.no()
			elif not v("lit"): await _impression("bulb")
			else: await _run_projector()
		"mail":
			var unlocking=g.sel=="star_key" and not v("encore")
			if unlocking:
				await g.use_item(Vector2(1555,774))
				g.state.encore=true
			if v("encore"):
				g.fx("paper")
				g.open("encore")
				if unlocking: notice("특별 엽서가 도착했습니다","star",3.)
			else: g.no()

func _pay():
	await g.use_item(Vector2(460,678))
	g.state.paid=true
	g.fx("popcorn")
	g.refresh()
	g.appear(bucket,35,.35)

func _trade():
	await g.use_item(Vector2(789,692))
	g.state.trade=true
	g.fx("popcorn")
	await g.give("bulb",Vector2(460,657))

func _install(part:String):
	await g.use_item(AXLE if part=="crank" else Vector2(708,450))
	g.state["wound" if part=="crank" else "lit"]=true
	g.fx("key" if part=="crank" else "lamp")
	g.refresh()
	if v("wound") and v("lit"):
		var t=turning.create_tween().set_trans(Tween.TRANS_SINE)
		t.tween_property(turning,"rotation",.16,.22)
		t.tween_property(turning,"rotation",0.,.2)

func _impression(part:String):
	# Only a press on the unfilled fitting reveals its silhouette.
	g.fx("knock")
	var hint=g.item(part,CRANK_BOX if part=="crank" else Rect2(604,232,218,377))
	hint.self_modulate=Color("#ffeca300")
	var t=hint.create_tween()
	t.tween_property(hint,"self_modulate:a",.50,.22)
	t.tween_interval(.4)
	t.tween_property(hint,"self_modulate:a",0.,.32)
	t.tween_callback(hint.queue_free)

func _run_projector():
	g.busy=true
	g.fx("projector")
	var turn=turning.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	turn.tween_property(turning,"rotation",TAU*2.,1.4)
	await turn.finished
	view.reset()
	g.state.running=true
	starting=true
	g.open("")
	starting=false
	var sunset=g.world.create_tween().set_trans(Tween.TRANS_SINE)
	sunset.tween_property(light,"shader_parameter/strength",1.,1.45)
	sunset.parallel().tween_property(projected,"modulate:a",1.,.73).set_delay(.62)
	await sunset.finished
	g.busy=false
