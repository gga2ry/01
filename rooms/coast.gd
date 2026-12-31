extends "res://rooms/puzzle.gd"
## Independent scenes. Source art is 1672 x 941. Hit tests use 1664 x 936.
const SCALE = Vector2(1664./1672.,936./941.)
const CENTERS = [Vector2(734,564),Vector2(1045,563),Vector2(1358,563)]
const MACHINES = [Rect2(580,329,300,425),Rect2(881,324,312,430),Rect2(1195,324,305,430)]
const SLOTS = [Vector2(626,390),Vector2(934,388),Vector2(1246,387)]
const WASH_ORIGIN = Vector2(582,326)
const WASH_POS = Vector2(136,100)
const DIAL = preload("res://rooms/art/clockwork.png")
const BARS = [Rect2(1122,519,65,334),Rect2(1268,380,37,479),Rect2(1398,393,25,462)]
const WIDTHS = [.072,.050,.026]
const LENGTHS = [.265,.321,.339]
const FACES = [Rect2(1160,32,156,147),Rect2(1161,195,155,150),Rect2(1162,362,155,153)]
const ORDER = [2,0,1]
# Actual sock fabric, cropped within the stitched edges.
const FABRICS = [Rect2(924,117,53,53),Rect2(1069,123,52,52),Rect2(1219,110,50,50)]
const CHANGE = [1516,273,1533,251,1650,251,1659,255,1660,760,1534,760,1517,744]
const PORT = Rect2(98,185,329,367)
const MIRROR = Rect2(588,152,448,149)
const FOG_ZONE = Rect2(552,84,506,282)
const DARK = Color("#152344")
const RINSE_START = [1,2,1]
const POLE_START = [2,0,3,1]
const POLE_ORIGIN = Vector2(273,145)
# Follow the black ink on the glass and brass. The mounting brackets
# belong to the wall, so they stay out of the loose lock and its emblem.
const POLE_TOP = [247,145,245,142,240,138,240,123,247,119,248,112,252,108,
	259,104,255,100,255,95,250,90,245,83,241,74,241,62,244,53,250,45,
	258,39,266,36,278,36,287,39,295,45,301,53,304,62,304,74,301,83,
	296,90,290,95,291,100,288,104,296,108,300,113,301,119,
	308,123,308,138,303,142,301,145]
const POLE_BASE = [301,297,304,301,304,308,309,311,308,325,302,328,299,336,
	295,342,290,347,281,351,283,357,280,362,276,364,271,363,266,359,269,351,
	260,347,254,343,250,337,247,329,240,325,240,311,245,308,245,301,247,297]
const POLE_SCALE = 2.6
const POLE_POS = Vector2(832,314)

# Image coordinates keep the reflected frame, wall and counter continuous,
# even on fractional camera scales. Remove the entire atomizer shadow.
const EMPTY_COUNTER = """
shader_type canvas_item;
void fragment() {
	vec2 p=UV/TEXTURE_PIXEL_SIZE;
	vec2 source=p;
	float weight=0.;
	if (p.y>414. && p.y<449.) {
		source.x=938.+(p.x-940.)*.06;
		weight=smoothstep(940.,952.,p.x)*(1.-smoothstep(1018.,1021.,p.x))*smoothstep(414.,417.,p.y);
	} else if (p.y>=449. && p.y<478.) {
		source.x=934.+(p.x-938.)*.10;
		source.y+=smoothstep(1004.,1020.,p.x)*1.35;
		weight=step(938.,p.x)*step(p.x,p.y<463.?1017.:991.);
	} else if (p.y>=478. && p.y<539.) {
		source.x=910.+(p.x-926.)*.178;
		weight=smoothstep(926.,932.,p.x)*(1.-smoothstep(1019.,1021.,p.x));
	}
	COLOR=vec4(textureLod(TEXTURE,source*TEXTURE_PIXEL_SIZE,0.).rgb,weight);
}
"""
# The counter and chair cover the lower rim in the room. In the close-up,
# reuse the exposed upper brass moulding, inverted, to complete this rim.
const BRASS_RIM = """
shader_type canvas_item;
void fragment() {
	vec2 p=UV/TEXTURE_PIXEL_SIZE;
	float radius=length(max(abs(p-vec2(807.,189.))-vec2(209.,61.),vec2(0.)));
	if(p.y>248. && radius>64.) p.y=378.-p.y;
	COLOR=textureLod(TEXTURE,p*TEXTURE_PIXEL_SIZE,0.);
}
"""

const MIST_LAYER = """
shader_type canvas_item;
uniform float wiped = -0.12;
uniform vec4 patch;
uniform bool daylight;
void fragment() {
	vec2 uv = (UV / TEXTURE_PIXEL_SIZE - patch.xy) / patch.zw;
	float grain = COLOR.r;
	float edge = length((uv-.5)*2.);
	if (daylight) COLOR.rgb = mix(vec3(.64,.79,.92),vec3(1.,.99,.9),grain);
	COLOR.a *= (1.-smoothstep(.36,1.,edge+grain*.07))*smoothstep(wiped,wiped+.12,uv.x);
}
"""
var machine := 0
var mist_filter:Shader
var mist:TextureRect
var dials := []
var turns := {}
var counter_shader:Shader
var rim_shader:Shader
var rotors:Array[Node2D]=[]
var strips:Array[TextureRect]=[]
var held_band:=-1

func paint():
	if g.room == "A": _laundry()
	else: _barber()

func _circle(id:String,center:Vector2,radius:float,kind:="action"):
	var rim=[]
	for i in 40:
		var p=center+Vector2.from_angle(TAU*i/40.)*radius
		rim.append_array([p.x,p.y])
	return g.shape(id,rim,kind)

func _laundry():
	if v("glass_clear"):
		g.look(Vector2(392,426),1.09,Color("#ffefda"),Vector2(247,378),Color(1.38,1.28,1.12),950.)
	elif _washed():
		g.look(Vector2(542,503),1.06,Color("#b6cbe7"),Vector2(500,520),Color(1.19,1.13,1.),590.)
	elif _rinsing():
		g.look(Vector2(1042,570),1.105,Color("#a6b9e0"),Vector2(1040,565),Color(1.2,1.19,1.1),664.)
	elif _paid():
		g.look(Vector2(1094,410),1.07,Color("#b4cbe2"),Vector2(1254,321),Color(1.23,1.14,1.),735.)
	elif v("patterns_ok"):
		g.look(Vector2(1147,410),1.045,Color("#c7d4ec"),Vector2(1503,531),Color(1.26,1.12,.92),675.)
	else:
		g.look(Vector2(832,468),1.,Color("#d4e1f5"),Vector2(1193,162),Color(1.2,1.09,.97),740.)
	if not v("glass_clear"): _mist(PORT,true)
	if _rinsing():
		for i in 3:
			_rotor(i,CENTERS[i]*SCALE,SCALE.x,g.state.coast_drums[i])
			_circle("rinse",CENTERS[i]*SCALE,127.,"inspect")
	elif not _washed():
		for i in 3:
			if _paid(): _clock(CENTERS[i]*SCALE,203,i)
			g.spot("washer"+str(i),MACHINES[i],"inspect")
		_circle("clock",Vector2(1558,113),99.,"inspect")
	for i in 3: _swatch(i,Vector2(1550+35*i,657),31.)
	if not _paid() and not g.has_item("coin"):
		if not v("patterns_ok"):
			g.shape("change",[1507,275,1528,248,1651,248,1651,759,1526,759,1507,738],"inspect")
		else:
			g.pickup("coin","coin",Rect2(1567,524,60,60))
			g.cutout("A",[1568,565,1578,576,1597,581,1625,581,1644,571,1640,593,1631,602,1616,607,1586,604,1574,595],
				Vector2(1568,565),Vector2(1568,565)*SCALE,SCALE.x)
			g.shape("tray",[1559,561,1635,561,1633,589,1617,604,1570,600],"take")
	if _washed():
		# The finished cycle leaves a single drum open for collection.
		_clock(CENTERS[0]*SCALE,201,-2)
		if not v("glass_clear") and not g.has_item("towel"):
			g.pickup("linen","towel",Rect2(652,496,158,132))
		if v("glass_clear") or g.has_item("towel"):
			var kind="travel" if v("glass_clear") else "action"
			g.shape("glass",[96,205,425,227,429,670,317,678,264,552,213,544,168,562,93,552],kind)
			g.spot("glass",Rect2(402,403,52,127),kind)

# The same three prints are on the little dispenser and the large controls.
func _swatch(i:int,center:Vector2,diameter:float):
	var index=v("patterns",[1,0,1])[i]
	var source:Rect2=FABRICS[index]
	var ring=g.slab(g.canvas,Rect2(center,Vector2.ZERO).grow(diameter*.5),DARK,Color("#ffcb53"),diameter/2,1)
	var inset=diameter*.067
	var disk=g.slab(ring,Rect2(inset,inset,diameter-2*inset,diameter-2*inset),Color.WHITE,Color.TRANSPARENT,diameter/2)
	disk.clip_children=CanvasItem.CLIP_CHILDREN_ONLY
	var fabric=g.crop("A",source,Rect2(Vector2.ZERO,disk.size))
	fabric.reparent(disk,false)
	return ring

func _pattern(i:int):
	var settings:Array=v("patterns",[1,0,1]).duplicate()
	settings[i]=(settings[i]+1)%3
	g.state.patterns=settings
	g.fx("button")
	g.refresh()
	if settings!=[0,1,2]: return
	g.busy=true
	await g.get_tree().create_timer(.42).timeout
	g.fx("key")
	g.state.patterns_ok=true
	g.busy=false
	g.open("")

func _barber():
	if g.phase!="play" or g.has_item("key"):
		g.look(Vector2(1275,422),1.095,Color("#d1dfde"),Vector2(1482,350),Color(1.31,1.17,.98),696.)
	elif _drawer():
		g.look(Vector2(881,575),1.14,Color("#a4bbc5"),Vector2(878,571),Color(1.29,1.12,.96),380.)
	elif _revealed():
		g.look(Vector2(1020,314),1.095,Color("#b5c5d2"),Vector2(1099,258),Color(1.25,1.18,1.),627.)
	elif _sprayed():
		g.look(Vector2(827,338),1.11,Color("#91b0c5"),Vector2(826,205),Color(1.17,1.2,1.31),498.)
	else:
		g.look(Vector2(832,468),1.,Color("#d7e3ec"),Vector2(322,228),Color(1.21,1.16,1.05),874.)
	if _sprayed() or g.has_item("spray"): _counter()
	if _revealed(): _reflections(MIRROR)
	elif _sprayed(): _mist(FOG_ZONE,false)
	if _drawer() and not g.has_item("key") and g.phase=="play":
		_drawer_open(false)
		g.pickup("drawer","key",Rect2(811,545,129,45))
	if _sprayed() or g.has_item("spray"):
		if not _drawer():
			g.shape("mirror",[531,359,531,140,540,100,563,76,595,64,1006,64,
				1045,74,1070,102,1079,140,1079,379,1069,408,1040,437,
				1017,443,748,447,728,431,703,436,687,447,604,447,574,435,589,419,587,381,578,363],
				"inspect" if _sprayed() else "action")
	else:
		g.shape("spray",[928,490,949,465,947,429,977,412,1005,418,1015,435,
			1010,454,991,461,975,448,974,463,996,488,996,512,984,532,942,532,929,519],"take")
	if not _revealed() and not g.has_item("towel"):
		if v("linen_open"):
			_drawer_open(true)
			g.pickup("towels","towel",Rect2(1004,538,106,58))
		else:
			# A miniature of the actual pole beside the brass pull is the
			# only marking on the locked linen drawer.
			var outline=POLE_TOP+POLE_BASE
			var emblem=g.cutout("B",outline,Vector2.ZERO,Vector2.ZERO,.205)
			emblem.rotation=-PI/2
			emblem.position=Vector2(984,581)-Vector2(240,36).rotated(emblem.rotation)*.205
			g.spot("linen_drawer",Rect2(976,553,170,41),"inspect")
			var pole_hit=[]
			for i in range(0,outline.size(),2):
				pole_hit.append_array([outline[i]*SCALE.x,outline[i+1]*SCALE.y])
			g.shape("pole",pole_hit,"inspect")
	if _revealed() and not _drawer():
		for i in 3:
			var r=Rect2(FACES[i].position*SCALE,FACES[i].size*SCALE)
			g.spot("face"+str(i),r)
			if i in v("coast_press",[]):
				g.crop("B",FACES[i],r).modulate=Color(1.28,1.17,.89)
	if g.has_item("key"): g.spot("lock",Rect2(1390,461,72,114),"travel")

# The open compartments use their own original front, including the handle.
func _drawer_open(right:bool):
	var src=Rect2(980,556,173,41) if right else Rect2(811,556,142,41)
	var rect=Rect2(src.position*SCALE,src.size*SCALE)
	g.slab(g.canvas,rect,Color("#462814"),Color("#27180e"),1)
	g.crop("B",src,Rect2(rect.position+Vector2(0,37),rect.size))

# Reconstruct the occluded surfaces in source pixels. Stop before the brass
# fastener and the pink atomizer. Preserve the reflected chair to the left.
func _counter():
	if not counter_shader:
		counter_shader=Shader.new()
		counter_shader.code=EMPTY_COUNTER
	var patch=Rect2(925,412,98,129)
	var plate=g.crop("B",patch,Rect2(patch.position*SCALE,patch.size*SCALE))
	var mat=ShaderMaterial.new()
	mat.shader=counter_shader
	plate.material=mat

func _paid(): return v("coast_paid",false)
func _washed(): return v("coast_wash",false)
func _rinsing(): return not _washed() and g.state.has("coast_drums")
func _sprayed(): return v("coast_mist",false)
func _revealed(): return v("coast_clean",false)
func _drawer(): return v("coast_drawer",false)

func act(id:String):
	if id.begins_with("washer"):
		machine=id.right(1).to_int()
		id="washer"
	if g.sel:
		if id=="washer" and g.sel=="coin" and not _paid():
			await g.use_item(Vector2(574,451) if g.detail=="slot" else SLOTS[machine])
			g.state.coast_paid=true
			g.fx("button")
			g.open("cycle")
		elif id=="glass" and g.sel=="towel" and _washed() and not v("glass_clear"):
			await _wipe()
			g.state.glass_clear=true
			g.refresh()
		elif id=="mirror" and g.sel=="spray" and not _sprayed():
			await g.use_item(MIRROR.get_center())
			g.fx("cloth")
			g.state.coast_mist=true
			g.refresh()
			g.appear(mist,0.,.31)
		elif id=="mirror" and g.sel=="towel" and _sprayed() and not _revealed():
			await _wipe()
			g.state.coast_clean=true
			g.open("reflection")
		elif id=="lock" and g.sel=="key" and _drawer():
			await g.use_item(Vector2(1407,540))
			g.fx("key")
			g.win()
		else: g.no()
		return
	match id:
		"change": g.open("change")
		"pattern0","pattern1","pattern2": await _pattern(id.right(1).to_int())
		"coin","tray": g.give("coin",Vector2(1596,554))
		"linen": g.give("towel",CENTERS[0]*SCALE)
		"clock": g.open("clock")
		"washer": g.open("cycle" if _paid() else "slot")
		"rinse": g.open("rinse")
		"drum0","drum1","drum2": await _roll(id.right(1).to_int())
		"glass":
			if v("glass_clear"): g.win()
			else: g.no()
		"spray": g.give("spray",Vector2(962,476))
		"towels": g.give("towel",Vector2(1054,565))
		"linen_drawer","pole":
			held_band=-1
			g.fx("click")
			g.open("pole")
		"band0","band1","band2","band3": await _swap_band(id.right(1).to_int())
		"mirror":
			if _sprayed() and not g.detail: g.open("reflection")
			else: g.no()
		"drawer": g.give("key",Vector2(876,567))
		"face0","face1","face2": _press(id.right(1).to_int())
		"lock": g.no()

func detail(id:String):
	match id:
		"change":
			g.cutout("A",CHANGE,Vector2(1516,251),Vector2(280,103),1.4)
			for i in 3:
				_swatch(i,Vector2(338+49*i,676),43.)
				var center=Vector2(670+252*i,458)
				var ring=_swatch(i,center,206.)
				var b=_circle("pattern"+str(i),center,103.)
				g._accent(b,ring)
				var arrow=g.glyph(g.canvas,"chevron",Rect2(center.x-29,580,58,58))
				arrow.rotation=PI/2
				arrow.pivot_offset=arrow.size/2
				g.spot("pattern"+str(i),Rect2(center.x-70,566,140,90))
		"clock":
			_clock(Vector2(832,465),475,-1)
		"slot":
			# Keep the slot of the washer actually clicked at the same position.
			var x=roundf(SLOTS[machine].x*1672./1664.)-43.
			g.crop("A",Rect2(x,352,292,77),Rect2(467,360,730,192.5))
			g.item("coin",Rect2(526,409,96,96)).modulate.a=.55
			g.spot("washer"+str(machine),Rect2(514,372,121,168))
		"cycle","rinse":
			g.cutout("A",[583,758,583,350,586,344,599,334,605,331,860,330,
				869,333,878,341,885,354,891,342,900,333,910,328,1177,327,
				1187,332,1195,340,1200,354,1208,339,1217,331,1224,328,
				1482,327,1494,331,1503,340,1508,350,1508,756],
				WASH_ORIGIN,WASH_POS,1.5)
			dials.clear()
			turns.clear()
			rotors.clear()
			for i in 3:
				if id=="cycle": _dial(i)
				else:
					var center:Vector2=WASH_POS+(CENTERS[i]-WASH_ORIGIN)*1.5
					rotors.append(_rotor(i,center,1.5,g.state.coast_drums[i]))
					_circle("drum"+str(i),center,184.)
		"pole": _pole()
		"reflection":
			# Only the upper pane carries a clue. Keep the counter, chair and
			# foreground cup out of the close-up and preserve the frame crest.
			var mirror=g.cutout("B",[509,131,512,109,518,91,529,73,543,60,558,50,576,43,597,40,
				724,40,728,30,735,26,741,31,766,30,775,27,787,15,798,9,810,9,822,14,835,28,851,31,
				868,31,875,26,881,31,884,39,1018,40,1041,43,1062,53,1079,66,1094,86,1102,106,1106,130,
				1106,248,1102,272,1094,292,1079,312,1062,325,1041,335,1018,338,597,338,576,335,558,328,
				543,318,529,305,518,287,512,269,509,247],Vector2(509,8),Vector2(295,141),1.8)
			if not rim_shader:
				rim_shader=Shader.new()
				rim_shader.code=BRASS_RIM
			var rim=ShaderMaterial.new()
			rim.shader=rim_shader
			mirror.material=rim
			if _revealed():
				_reflections(Rect2(438,402,806.4,268.2))
			else:
				_mist(Rect2(366,255,914,439),false)
				g.shape("mirror",[340,580,340,368,355,310,404,265,455,240,
					1224,240,1290,285,1326,355,1326,580,1302,640,1236,689,419,689,361,645])

# Keep the two brass end pieces fixed. The glass in between is divided
# into four equal strips. Any pair can be exchanged, in either direction.
func _pole():
	var order:Array=v("pole_bands",POLE_START)
	strips.clear()
	g.cutout("B",POLE_TOP,POLE_ORIGIN,POLE_POS,POLE_SCALE)
	g.cutout("B",POLE_BASE,POLE_ORIGIN,POLE_POS,POLE_SCALE)
	for i in 4:
		var source=Rect2(247,145+38*order[i],54,38)
		var p=POLE_POS+Vector2(-26.,38.*i)*POLE_SCALE
		var dest=Rect2(p,source.size*POLE_SCALE)
		var strip=g.crop("B",source,dest.grow_individual(0,-1.5,0,-1.5))
		if i==held_band: strip.position.x+=26
		strips.append(strip)
		g.spot("band"+str(i),dest)
	# When lifted, the entire strip can still be tapped to put it back.
	if held_band>=0:
		g.spot("band"+str(held_band),Rect2(strips[held_band].position,strips[held_band].size))

func _swap_band(i:int):
	g.fx("button")
	var first=held_band
	held_band=-1
	if first<0 or first==i:
		if first<0: held_band=i
		g.refresh()
		return
	var order:Array=v("pole_bands",POLE_START).duplicate()
	order[first]=order[i]
	order[i]=v("pole_bands",POLE_START)[first]
	g.busy=true
	var a=strips[first]
	var b=strips[i]
	var origin=Vector2(b.position.x,a.position.y)
	var target=b.position
	var across=Vector2(76,0)
	var t=g.canvas.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(a,"position",origin+across,.10)
	t.parallel().tween_property(b,"position",target-across,.10)
	t.tween_property(a,"position",target+across,.19)
	t.parallel().tween_property(b,"position",origin-across,.19)
	t.tween_property(a,"position",target,.10)
	t.parallel().tween_property(b,"position",origin,.10)
	await t.finished
	g.state.pole_bands=order
	if order==[0,1,2,3]:
		g.fx("drawer")
		g.state.linen_open=true
		g.cutout("B",POLE_TOP+POLE_BASE,POLE_ORIGIN,POLE_POS,POLE_SCALE)
		await g.get_tree().create_timer(.25).timeout
		g.busy=false
		g.open("")
	else:
		g.busy=false
		g.refresh()

func _mist(rect:Rect2,daylight:bool):
	if not mist_filter:
		mist_filter=Shader.new()
		mist_filter.code=MIST_LAYER
	var patch=Rect2(539,87,58,57) if daylight else Rect2(1450,163,140,282)
	mist=g.crop(g.room,patch,rect)
	mist.modulate.a=.93
	var mat=ShaderMaterial.new()
	mat.shader=mist_filter
	mat.set_shader_parameter("patch",Vector4(patch.position.x,patch.position.y,patch.size.x,patch.size.y))
	mat.set_shader_parameter("daylight",daylight)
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
		if index!=-1 and g.detail=="cycle" and diameter>250: dials.append(hand)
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
		var center:Vector2=WASH_POS+(CENTERS[i]-WASH_ORIGIN)*1.5
		var window=_rotor(i,center,1.5,0)
		g.canvas.move_child(window,dial.get_index())
		t.tween_property(window,"rotation",TAU+RINSE_START[i]*PI/2.,.64+i*.12).set_delay(.21)
		dial.pivot_offset=dial.size/2
		t.tween_property(dial,"rotation",TAU,.64+i*.12).set_delay(.21)
		t.tween_property(dial,"modulate:a",0.,.35).set_delay(.49+i*.12)
	await t.finished
	g.busy=false
	g.state.coast_drums=RINSE_START.duplicate()
	g.open("rinse")

# Only the glass turns. The original highlights and suds give all three
# windows an unambiguous upright position, even without colour.
func _rotor(i:int,center:Vector2,factor:float,quarters:int) -> Node2D:
	var source:Vector2=CENTERS[i]
	var ring=[]
	for j in 64:
		var p=source+Vector2.from_angle(TAU*j/64.)*99.
		ring.append_array([p.x,p.y])
	var hub=Node2D.new()
	g.canvas.add_child(hub)
	hub.position=center
	g.cutout("A",ring,source,Vector2.ZERO,factor).reparent(hub,false)
	hub.rotation=quarters*PI/2.
	return hub

func _roll(i:int):
	# Each drive turns its neighbour backwards. The sum of the three
	# quarter-turns stays at zero modulo four, so every position is solvable.
	var next=(i+1)%3
	var positions:Array=g.state.coast_drums.duplicate()
	positions[i]=(positions[i]+1)%4
	positions[next]=posmod(positions[next]-1,4)
	g.busy=true
	g.fx("button")
	var t=g.canvas.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(rotors[i],"rotation",PI/2.,.23).as_relative()
	t.tween_property(rotors[next],"rotation",-PI/2.,.23).as_relative().set_delay(.04)
	await t.finished
	g.state.coast_drums=positions
	if positions==[0,0,0]:
		g.fx("accept")
		g.state.coast_wash=true
		await g.get_tree().create_timer(.28).timeout
		g.busy=false
		g.open("")
	else:
		g.busy=false
		g.refresh()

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
