extends "res://rooms/pair.gd"
## The barbershop's loose change pays for a wash. The striped linen comes
## back across the street to clear the barber's mirror.

# Source-pixel centres, shared between the full room and the 1.5× detail.
const CENTERS = [Vector2(734,564),Vector2(1045,563),Vector2(1358,563)]
const MACHINES = [Rect2(580,329,300,425),Rect2(881,324,312,430),Rect2(1195,324,305,430)]
const SLOTS = [Vector2(626,390),Vector2(934,388),Vector2(1246,387)]
const WASH_ORIGIN = Vector2(582,326)
const WASH_POS = Vector2(136,100)
const DIAL = preload("res://rooms/art/clockwork.png")
const BARS = [Rect2(1122,519,65,334),Rect2(1268,380,37,479),Rect2(1398,393,25,462)]
const WIDTHS = [.072,.050,.026]
const LENGTHS = [.265,.321,.339]
const FACES = [Rect2(1160,31,156,149),Rect2(1161,195,156,151),Rect2(1161,363,156,151)]
const ORDER = [2,0,1]
const PORT = Rect2(93,138,310,437)
const FROST = Rect2(1450,163,140,282)
const MIRROR = Rect2(588,117,448,149)
const FOG_ZONE = Rect2(548,72,508,244)
const DARK = Color("#152344")
const RUST = Color("#ab3924")

# Feather a crop from the frosted pane in B. Only the crop's transparency
# changes as the towel moves, leaving the unmodified artwork below.
const MIST_LAYER = """
shader_type canvas_item;
uniform float wiped = -0.12;
void fragment() {
    vec2 uv = (UV / TEXTURE_PIXEL_SIZE - vec2(1450.,163.)) / vec2(140.,282.);
    float edge = length(uv*2.-1.) + (COLOR.r-.8)*.35;
    COLOR.a *= (1.-smoothstep(.37,1.,edge))*smoothstep(wiped,wiped+.12,uv.x);
}
"""
var machine := 0
var mist_filter:Shader
var mist:TextureRect
var dials := []
var turns := {}

func paint():
	if g.room == "A":
		_laundry()
	else:
		_barber()

# Cut on the original ink outlines. UVs are coordinates in the source
# illustration, shared by the small newspaper and enlarged machines.
func _cutout(letter:String,points:Array,origin:Vector2,dest:Vector2,factor:float):
	var art=Polygon2D.new()
	var shape=PackedVector2Array()
	for i in range(0,points.size(),2):
		shape.append(Vector2(points[i],points[i+1]))
	art.texture=g.texture(letter)
	art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.polygon=shape
	art.uv=shape
	art.position=dest-origin*factor
	art.scale=Vector2.ONE*factor
	art.antialiased=true
	g.canvas.add_child(art)

func _laundry():
	if g.linked:
		# The foreign newspaper in the coin window also identifies the
		# partner room when the player enters the laundromat first.
		if not _paid() and not g.has_item("coin"):
			_cutout("B",[42,698,43,692,51,688,48,682,51,673,60,668,118,665,
				179,648,230,665,251,674,259,684,258,692,195,702,133,723,96,708],
				Vector2(42,647),Vector2(1559,408),.29)
	elif g.phase=="play":
		_mist(PORT,.91)
	if not _washed():
		for i in 3:
			if _paid(): _clock(CENTERS[i]*Vector2(1664./1672.,936./941.),203,i)
			g.spot("washer"+str(i),MACHINES[i],"inspect")
		var rim=[]
		for i in 32:
			var point=Vector2(1558,113)+Vector2.RIGHT.rotated(TAU*i/32.)*99.
			rim.append_array([point.x,point.y])
		g.shape("clock",rim,"inspect")
	if not _paid() and not g.has_item("coin"):
		g.shape("change",[1507,275,1528,248,1651,248,1651,759,1526,759,1507,738],
			"inspect" if g.linked else "take")
	if g.linked or _washed():
		g.shape("glass",[84,196,432,221,435,671,374,678,307,670,258,558,
			225,543,175,559,126,551,86,553],"travel" if g.linked else "action")
		g.spot("glass",Rect2(405,404,50,125),"travel" if g.linked else "action")

func _barber():
	if _sprayed() or g.has_item("spray"):
		_counter()
	if _revealed():
		_reflections(MIRROR)
	elif _sprayed():
		_mist(FOG_ZONE,.91)
	if _drawer() and not g.has_item("key") and g.phase=="play":
		# Lift the real drawer face. The brass key rests on its lip.
		g.slab(g.canvas,Rect2(808,552,139,49),Color("#332319"))
		g.crop("B",Rect2(811,556,139,40),Rect2(808,586,139,40))
		g.item("key",Rect2(811,548,132,44))
	g.shape("bell",[1387,103,1664,48,1664,874,1387,808],"travel" if g.has_item("key") else "action")
	# Exclude the actual chair, shaving brush, perfume bottles and gold frame.
	if (_sprayed() or g.has_item("spray")) and not _drawer():
		g.shape("mirror",[531,359,531,140,540,100,563,76,595,64,1006,64,
			1045,74,1070,102,1079,140,1079,379,1069,408,1040,437,
			1017,443,1007,422,986,413,951,427,945,447,748,447,728,431,
			703,436,687,447,604,447,574,435,589,419,587,381,578,363],
			"inspect" if _sprayed() else "action")
	if not _sprayed() and not g.has_item("spray"):
		g.shape("spray",[928,490,949,465,947,429,977,412,1005,418,1015,435,
			1010,454,991,461,975,448,974,463,996,488,996,512,984,532,942,532,929,519],"take")
	if not g.linked and not _revealed() and not g.has_item("towel"):
		g.spot("towels",Rect2(983,249,64,46),"take")
		g.spot("linen_drawer",Rect2(976,553,170,41),"take")
	if _drawer() and not g.has_item("key"):
		g.spot("drawer",Rect2(805,545,146,78),"take")
	if g.linked and not _paid() and not g.has_item("coin"):
		g.shape("news",[40,689,49,666,122,659,178,644,244,664,259,686,253,696,197,701,130,721,40,697],"take")
	if _revealed() and not _drawer():
		for i in 3:
			var r:Rect2=FACES[i]
			r.position-=Vector2(6,2)
			g.spot("face"+str(i),r)
			if i in v("coast_press",[]):
				g.glyph(g.canvas,"check",Rect2(r.end.x-42,r.end.y-55,36,36),RUST)

# Reveal the mirror surround, wood and wall under the perfume bottle using
# the adjacent, unoccluded canvas at the same heights.
func _counter():
	var scale=Vector2(1664./1672.,936./941.)
	# Sample the empty frame starting *below* the reflected red armrest.
	# The first patch extends under it to avoid hairlines at fractional scales.
	for strip in [
		[Rect2(940,406,84,10),Rect2(939,415,84,39)],
		[Rect2(859,451,81,28),Rect2(938,451,81,28)],
		[Rect2(910,478,19,61),Rect2(927,478,93,61)]
	]:
		var source:Rect2=strip[0]
		var dest:Rect2=strip[1]
		g.crop("B",source,Rect2(dest.position*scale,dest.size*scale))

func _paid(): return v("coast_paid",false)
func _washed(): return v("coast_wash",false)
func _sprayed(): return v("coast_mist",false)
func _revealed(): return v("coast_clean",false)
func _drawer(): return v("coast_drawer",false)

func act(id:String):
	if id.begins_with("washer"):
		machine=id.right(1).to_int()
		id="washer"
	if id=="glass" and g.linked:
		g.travel()
		return
	if g.sel != "":
		if id=="washer" and g.sel=="coin" and not _paid():
			var slot=Vector2(574,451) if g.detail=="slot" else SLOTS[machine]
			await g.use_item(slot)
			g.state.coast_paid=true
			g.fx("button")
			g.open("cycle")
		elif id=="glass" and not g.linked and g.sel=="towel" and _washed():
			await _wipe_glass()
		elif id=="mirror" and g.sel=="spray" and not _sprayed():
			await g.use_item(MIRROR.get_center())
			g.fx("cloth")
			g.state.coast_mist=true
			g.refresh()
			g.appear(mist,0.,.31)
		elif id=="mirror" and g.sel=="towel" and _sprayed() and not _revealed():
			await _wipe_mirror()
		elif id=="bell" and g.sel=="key" and _drawer():
			await g.use_item(Vector2(1407,540))
			g.fx("key")
			g.win()
		else:
			g.no()
		return
	match id:
		"change":
			if g.linked: g.open("change")
			else: g.give("coin",Vector2(1590,571))
		"clock": g.open("clock")
		"washer": g.open("cycle" if _paid() else "slot")
		"glass": g.no()
		"news": g.give("coin",Vector2(166,681))
		"spray": g.give("spray",Vector2(962,476))
		"towels": g.give("towel",Vector2(1016,272))
		"linen_drawer": g.give("towel",Vector2(1054,573))
		"mirror":
			if _sprayed() and not g.detail: g.open("reflection")
			else: g.no()
		"drawer": g.give("key",Vector2(876,567))
		"face0","face1","face2": _press(id.right(1).to_int())
		"bell": g.no()

func detail(id:String):
	match id:
		"change":
			_cutout("A",[1516,273,1533,251,1650,251,1659,255,1660,760,1534,760,1517,744],
				Vector2(1516,251),Vector2(528,83),1.45)
			g.crop("B",Rect2(31,614,243,198),Rect2(794,260,486,396))
			g.item("coin",Rect2(987,422,80,80))
			g.spot("glass",Rect2(794,260,486,396),"travel")
		"clock":
			_clock(Vector2(832,465),475,-1)
		"slot":
			# Keep the slot of the washer actually clicked at the same position.
			var x=roundf(SLOTS[machine].x*1672./1664.)-43.
			g.crop("A",Rect2(x,352,292,77),Rect2(467,360,730,192.5))
			g.item("coin",Rect2(526,409,96,96)).modulate.a=.55
			g.spot("washer"+str(machine),Rect2(514,372,121,168))
		"cycle":
			_cutout("A",[583,758,583,350,586,344,599,334,605,331,860,330,
				869,332,878,339,885,350,890,340,899,332,909,328,1177,327,
				1187,331,1195,339,1200,349,1207,338,1217,330,1224,328,
				1482,327,1494,331,1503,340,1508,350,1508,756],
				WASH_ORIGIN,WASH_POS,1.5)
			dials.clear()
			turns.clear()
			for i in 3: _dial(i)
		"reflection":
			# Only the upper pane carries a clue. Keep the counter, chair and
			# foreground cup out of the close-up and preserve the frame crest.
			g.crop("B",Rect2(494,0,630,314),Rect2(265,149,1134,565.2))
			if _revealed():
				_reflections(Rect2(438,361,806.4,268.2))
			else:
				_mist(Rect2(366,279,914,439),.91)
				g.shape("mirror",[340,714,340,399,355,340,404,292,455,270,
					1224,270,1290,305,1326,370,1326,714])

func _mist(rect:Rect2,opacity:float):
	if not mist_filter:
		mist_filter=Shader.new()
		mist_filter.code=MIST_LAYER
	mist=g.crop("B",FROST,rect)
	mist.modulate.a=opacity
	var mat=ShaderMaterial.new()
	mat.shader=mist_filter
	mat.set_shader_parameter("wiped",-.12)
	mist.material=mat

func _reflections(where:Rect2):
	for i in 3:
		var width:=where.size.x/3.
		var photo=g.crop("B",FACES[ORDER[i]],Rect2(where.position+Vector2(width*i,0),Vector2(width,where.size.y)))
		photo.flip_h=true
		photo.modulate=Color(.91,.94,1,.93)

func _press(i:int):
	if not _revealed() or _drawer(): return
	var buttons:Array=v("coast_press",[]).duplicate()
	buttons.append(i)
	g.fx("button")
	if buttons.size()<3:
		g.state.coast_press=buttons
		g.refresh()
		return
	g.state.coast_press=[]
	if buttons!=ORDER:
		g.refresh()
		g.no()
		return
	g.fx("drawer")
	g.state.coast_drawer=true
	g.refresh()

func _part(parent,source:Rect2,dest:Rect2):
	var part=AtlasTexture.new()
	part.atlas=DIAL
	part.region=source
	part.filter_clip=true
	var layer=g.picture(parent,part,dest)
	layer.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return layer

# The same hand-painted dial is used in all views. Only the hand rotates.
func _clock(center:Vector2,diameter:float,index:int):
	var radius=diameter*.5
	var face=_part(g.canvas,Rect2(62,26,950,956),Rect2(center,Vector2.ZERO).grow(radius))
	var pivot=Vector2.ONE*radius
	for i in 3:
		if index!=-1 and index!=i: continue
		var hand=g.box(face,Rect2(pivot,Vector2.ZERO))
		var width=WIDTHS[i]*diameter
		var height=LENGTHS[i]*diameter
		_part(hand,BARS[i],Rect2(-width*.5,-height,width,height+.019*diameter))
		var hour=[10,2,7][i] if index==-1 else v("coast_hands",[0,0,0])[i]
		hand.rotation=hour*TAU/12.
		if index!=-1: dials.append(hand)
	_part(face,Rect2(1218,160,126,126),Rect2(pivot,Vector2.ZERO).grow(diameter*.066))

func _dial(i:int):
	var center:Vector2=WASH_POS+(CENTERS[i]-WASH_ORIGIN)*1.5
	_clock(center,306,i)
	var rim=PackedVector2Array()
	for j in 40:
		rim.append(center+Vector2.RIGHT.rotated(TAU*j/40.)*153.)
	var hit=g.hotspot(g.canvas,Rect2(center,Vector2.ZERO).grow(153),_check_cycle,"Hand"+str(i),"action",rim)
	hit.mouse_force_pass_scroll_events=false
	hit.gui_input.connect(_drag.bind(i,hit))
	for d in [-1,1]:
		var x=center.x+84*d
		var button=g.hotspot(g.canvas,Rect2(x-55,756,110,102),_step.bind(i,d))
		var bg=g.slab(button,Rect2(8,13,94,76),Color("#fff0d7"),DARK,24,2)
		var mark=g.glyph(bg,"chevron",Rect2(21,12,52,52),DARK)
		mark.flip_h=d<0
		g._accent(button,bg)

func _drag(event:InputEvent,i:int,button:Control):
	if g.busy: return
	if event is InputEventMouseButton:
		if not event.pressed: return
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_step(i,1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
			button.accept_event()
			return
		if event.button_index!=MOUSE_BUTTON_LEFT: return
	elif not (event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		return
	var offset:Vector2=event.position-button.size/2.
	if offset.length()<19.: return
	var hours=roundi(Vector2.UP.angle_to(offset)*6./PI)
	_set_hour(i,posmod(hours,12))

func _step(i:int,delta:int):
	if g.busy: return
	_set_hour(i,posmod(v("coast_hands",[0,0,0])[i]+delta,12))
	_check_cycle()

func _set_hour(i:int,hour:int):
	var values:Array=v("coast_hands",[0,0,0])
	if values[i]==hour: return
	values[i]=hour
	g.state.coast_hands=values
	g.fx("button")
	var dial=dials[i]
	var displayed=dial.rotation
	var angle=hour*TAU/12.
	if turns.has(i) and turns[i].is_valid(): turns[i].kill()
	turns[i]=dial.create_tween().set_trans(Tween.TRANS_SINE)
	turns[i].tween_property(dial,"rotation",displayed+angle_difference(displayed,angle),.13)
	g.save()

func _check_cycle():
	if g.busy or _washed() or not _paid(): return
	var values=v("coast_hands",[0,0,0])
	# Both blue hands are printed in the same ink. Accept either order.
	if values!=[10,2,7] and values!=[2,10,7]: return
	g.busy=true
	g.fx("accept")
	var t=g.canvas.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for i in 3:
		var dial=dials[i].get_parent()
		dial.pivot_offset=dial.size/2
		t.tween_property(dial,"rotation",TAU,.64+i*.12).set_delay(.21)
		t.tween_property(dial,"modulate:a",0.,.35).set_delay(.49+i*.12)
	await t.finished
	g.busy=false
	g.state.coast_wash=true
	g.open("")
	g.give("towel",CENTERS[0])

func _wipe_mirror():
	await _wipe()
	g.state.coast_clean=true
	g.open("reflection")

func _wipe_glass():
	await _wipe()
	g.win()

func _wipe():
	var center=mist.position+mist.size/2
	var length=mist.size.x*.47
	await g.use_item(center-Vector2(length,0))
	g.busy=true
	g.fx("cloth")
	var towel=g.item("towel",Rect2(center-Vector2(78+length,65),Vector2(156,130)))
	var t=mist.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_method(func(value): mist.material.set_shader_parameter("wiped",value),-.12,1.,.39)
	t.tween_property(towel,"position:x",towel.position.x+length*2,.39)
	t.tween_property(towel,"modulate:a",0.,.13).set_delay(.29)
	await t.finished
	g.busy=false
