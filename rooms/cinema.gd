extends "res://rooms/puzzle.gd"
## Interactions stay on the same plane as the ink. The rooftop has no exit
## door: the finished screening stays open for browsing and the night letter.
const MapView = preload("res://rooms/rooftop_view.gd")
const Tin = preload("res://rooms/cinema_tin.gd")
const Film = preload("res://rooms/cinema_film.gd")
const Beacon = preload("res://rooms/cinema_beacon.gd")
const Coffee = preload("res://rooms/cinema_coffee.gd")
const Painter = preload("res://rooms/cinema_painter.gd")
const Dream = preload("res://rooms/cinema_dream.gd")
const Pop = preload("res://rooms/cinema_pop.gd")
const Cut = preload("res://rooms/cinema_cut.gd")
const Street = preload("res://rooms/cinema_street.gd")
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
var beacon
var coffee
var painter
var dream
var pop
var street
var cut
var turning:Control
var light:ShaderMaterial
var projected:Control
var window_plate:TextureRect
var bucket:Control
var starting=false
var latest_stamp=""

func _init(game):
	super(game)
	view=MapView.new(g)
	tin=Tin.new(g)
	film=Film.new(g)
	beacon=Beacon.new(g)
	coffee=Coffee.new(g)
	painter=Painter.new(g)
	dream=Dream.new(g)
	pop=Pop.new(g)
	street=Street.new(g)
	cut=Cut.new(g)
	# Previously screened saves keep the finale, including access to the key.
	if not v("color_print"):
		if g.phase=="done":
			for id in Film.SOURCES: g.state[id]=true
			g.state.footlights=Film.ALL
			g.state.dream=true
		if v("paid"): g.state.popped=true
		g.state.erase("sequence")
		g.state.color_print=true

func restore_color(id:String):
	g.state[id]=true
	g.fx("stamp")
	g.refresh()

func show_bag() -> bool:
	if g.detail=="cart" and v("paid") and not v("popped"): return false
	return not cut.field.armed and g.detail in ["","machine","window","cart"]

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
	g.canvas=g.box(g.world,Rect2(Vector2.ZERO,PAPER))
	g.canvas.scale=g.FULL.size/PAPER
	cut.night.dress()
	if v("running"):
		projected=film.project()
		if starting: projected.modulate.a=0.
		light=Evening.install(g,0. if starting else 1.)
	# World targets are above the night filter. This also keeps hover cues
	# equally legible on a pale facade and in the shadows of the arcade.
	g.canvas=g.box(g.world,Rect2(Vector2.ZERO,PAPER))
	g.canvas.scale=g.FULL.size/PAPER
	_terrace()
	_square()
	street.install(water)
	cut.install()
	if g.phase=="done" and not g.detail:
		g.coin(g.page,"stages",181,71,g._home,82,true)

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
	# Each spectator is also an actor in the sound-effects short.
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
	g.shape("spyglass",[138,146,171,126,201,140,225,141,221,173,199,184,196,224,157,220],"inspect")
	g.shape("coffee",[570,630,621,610,650,625,674,683,701,680,711,647,750,636,782,662,
		759,764,672,778,590,747],"inspect")
	g.shape("painter",[1080,717,1115,666,1159,681,1188,671,1238,678,1225,774,1167,764,
		1164,808,1093,803],"inspect")
	g.shape("cat",[1109,604,1119,578,1141,580,1162,572,1199,578,1209,609,1193,645,1167,640,
		1177,609,1121,614],"inspect")
	if g.phase=="done":
		g.shape("fountain",[341,872,354,849,416,837,425,801,479,753,525,770,
			559,845,582,866,580,940,344,940],"inspect")
	if _key_waiting():
		var glint=g.item("star_key",Rect2(1142,597,32,32))
		glint.rotation=-PI/4.
		glint.pivot_offset=glint.size*.5
		var sparkle=glint.create_tween().set_loops()
		sparkle.tween_property(glint,"modulate",Color(1.6,1.45,1.1),.75)
		sparkle.tween_property(glint,"modulate",Color.WHITE,1.0)
		g.spot("cat",Rect2(1133,606,47,29),"inspect")

func _key_waiting():
	return g.phase=="done" and v("dream") and not v("encore") and not g.has_item("star_key")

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
			if v("paid") and not v("popped"):
				pop.detail()
				return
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
			window_plate=_plate("bulb_happy" if v("trade") else "bulb_wait")
			if v("trade"):
				g.spot("crunch",Rect2(552,237,484,584))
			else:
				g.shape("neighbour",[557,465,589,316,711,249,857,285,918,402,
					980,752,955,799,627,794,647,593])
				g.shape("neighbour",[1001,145,1070,78,1190,10,1307,16,1450,109,
					1467,279,1393,391,1217,441,1065,370,988,246])
				g.shape("neighbour",[341,713,384,642,411,575,479,553,531,583,
					598,673,579,814,364,812])
		"machine": _machine()
		"film": film.detail()
		"encore": _plate("encore",Rect2(112,63,1440,810))
		"spyglass": beacon.detail()
		"coffee": coffee.detail()
		"painter": painter.detail()
		"fountain": dream.detail()
		"cat":
			var snap=g.crop("neighbours",Rect2(839,3,830,464),Rect2(240,137,1184,662))
			snap.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			g.spot("purr",Rect2(622,444,426,139))
			g.coin(g.canvas,"photo",319,719,g.open.bind("kittens"),82)
			if g.phase=="done" and not v("dream"):
				g.spot("wish",Rect2(644,145,297,174),"inspect")
			if _key_waiting():
				# Rest on the sill at the cat's paws. Rotate the alpha mask
				# and drawing together around the shaft, as in the wide shot.
				g.canvas=g.box(g.canvas,Rect2(SILL-KEY.get_center(),KEY.size))
				g.canvas.pivot_offset=KEY.get_center()
				g.canvas.rotation=-PI/4.
				var shade=g.item("star_key",Rect2(-3,5,128,128))
				shade.self_modulate=Color("#60391d77")
				g.pickup("star_key","star_key",KEY)
		_:
			if not cut.show(id): street.show(id)
	if id in Film.SOURCES and v(id) and g.phase!="done":
		film.receipt(id)

func _album():
	var paper=_plate("festival",LARGE)
	var stamps:Array=v("stamps",[])
	var ink=ShaderMaterial.new()
	ink.shader=INK
	ink.set_shader_parameter("collected",Vector3(float("ice" in stamps),float("cherries" in stamps),float("dog" in stamps)))
	paper.material=ink
	if latest_stamp in GUESTS:
		# Collected portraits already change from ink outlines to full color.
		var slot=GUESTS.find(latest_stamp)
		var stamp=g.crop("festival",Rect2(222+slot*428,224,400,392),Rect2(222+slot*428,224,400,392))
		stamp.pivot_offset=stamp.size*.5
		stamp.scale=Vector2.ONE*1.08
		var settle=stamp.create_tween()
		settle.tween_property(stamp,"scale",Vector2.ONE,.24).set_trans(Tween.TRANS_QUAD)
		settle.tween_callback(stamp.queue_free)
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
	if not g.detail:
		if id=="shaker" and not v("running") and g.sel in ["bulb","crank"]:
			id="projector"
		if cut.act(id) or street.act(id): return
	if id in GUESTS:
		var stamps:Array=v("stamps",[]).duplicate()
		if id not in stamps:
			stamps.append(id)
			g.state.stamps=stamps
			latest_stamp=id
			g.fx("stamp")
		else: g.fx("paper")
		g.open("album")
		street.comic.pop(street.GAGS[id],Vector2(1390,395),192.,.93)
		return
	if id in SCENES:
		if g.sel: return g.no()
		g.fx({"cat":"purr","coffee":"cup","spyglass":"click","painter":"paper"}[id])
		g.open(id)
		return
	match id:
		"fountain":
			if g.sel: return g.no()
			g.fx("cup")
			g.open("fountain")
		"wish":
			g.fx("purr")
			g.open("")
			view.focus(Vector2(455,836))
		"coupon","star_key","crank","popcorn":
			var at={"coupon":Vector2(836,764),"star_key":KEY.get_center(),"crank":Vector2(821,464),"popcorn":BUCKET.get_center()}
			await g.give(id,at[id])
			g.open("")
		"crunch":
			street.comic.pop(20,Vector2(1144,540))
		"purr":
			street.comic.pop(3 if v("kittens") else 15,Vector2(978,546))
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
			else: street.comic.pop(21 if g.sel else 4,Vector2(529,489))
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
				if unlocking: notice("특별 엽서가 도착했습니다","mail",3.)
			else: g.no()

func _pay():
	await g.use_item(Vector2(460,678))
	g.state.paid=true
	g.fx("click")
	g.refresh()

func cooked():
	g.state.popped=true
	g.fx("popcorn")
	g.refresh()
	g.appear(bucket,35,.35)

func _trade():
	await g.use_item(Vector2(789,692))
	g.state.trade=true
	# Empty the drawn box before the loose bulb begins its trip to the bag.
	window_plate.texture=g.texture("bulb_happy")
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
