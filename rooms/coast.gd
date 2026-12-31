extends "res://rooms/pair.gd"
## The barbershop's loose change pays for a wash. The striped linen comes
## back across the street to clear the barber's mirror.

const CENTERS = [Vector2(372,456),Vector2(837,456),Vector2(1310,456)]
const CLOCKS = [Vector2(736,559),Vector2(1044,558),Vector2(1359,558)]
const FACES = [Rect2(1160,31,156,149),Rect2(1161,195,156,151),Rect2(1161,363,156,151)]
const ORDER = [2,0,1]
const PORT = Rect2(93,138,310,437)
const FROST = Rect2(1450,163,140,282)
const MIRROR = Rect2(588,117,448,149)
const FOG_ZONE = Rect2(548,72,508,244)
const VIEW_FOG_ZONE = Rect2(436,143.5,762,366)
const DARK = Color("#152344")
const RUST = Color("#ab3924")

# All clock pixels come from the printed clock at the top of A. The lower
# right quadrant provides a clean face. Turn one of its original hands over
# that face, preserving the irregular ink and the central metal pin.
const CLOCK_LAYER = """
shader_type canvas_item;
uniform float angle;
uniform vec2 axis;
void fragment(){
    vec2 center = vec2(1566.,111.);
    vec2 p = UV / TEXTURE_PIXEL_SIZE - center;
    float r = length(p);
    vec2 hand = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle))) * p;
    vec2 source = abs(p);
    if(dot(axis,hand)>0. && abs(dot(vec2(-axis.y,axis.x),hand))<9. && r<81.) source=hand;
    if(r<9.) source=p;
    vec4 ink = texture(TEXTURE,(center+source)*TEXTURE_PIXEL_SIZE);
    COLOR = vec4(ink.rgb,ink.a*COLOR.a*(1.-smoothstep(97.,99.,r)));
}
"""
const HAND_ANGLES = [-60.0,60.0,207.0]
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
var clock_filter:Shader
var mist_filter:Shader
var mist:TextureRect
var dials := []
var turns := {}

func paint():
	if g.room == "A":
		_laundry()
	else:
		_barber()

func _laundry():
	if g.linked:
		# The foreign newspaper in the coin window also identifies the
		# partner room when the player enters the laundromat first.
		if not _paid() and not g.has_item("coin"):
			g.crop("B",Rect2(43,646,216,76),Rect2(1558,408,65,24))
	elif g.phase=="play":
		_mist(PORT,.91)
	if _paid() and not _washed():
		for i in 3:
			_clock(i,CLOCKS[i],190)
	g.spot("washer",Rect2(575,318,925,440))
	g.spot("change",Rect2(1503,225,160,536))
	g.spot("clock",Rect2(1452,5,211,209))
	g.spot("glass",Rect2(54,119,405,592))
	g.spot("laundry",Rect2(219,739,326,195))
	g.spot("socks",Rect2(850,22,446,277))
	g.spot("bubbles",Rect2(504,56,223,271))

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
	g.spot("bell",Rect2(1378,26,286,815))
	g.spot("mirror",Rect2(520,36,580,379))
	if not _sprayed() and not g.has_item("spray"):
		g.spot("spray",Rect2(923,413,92,121))
	g.spot("towels",Rect2(993,237,80,72))
	g.spot("towels",Rect2(954,540,201,75))
	g.spot("drawer",Rect2(791,540,167,97))
	g.spot("news",Rect2(38,624,238,108))
	g.spot("chair",Rect2(423,432,359,324))
	for i in 3:
		var r:Rect2=FACES[i]
		r.position-=Vector2(6,2)
		g.spot("face"+str(i),r)
		if i in v("coast_press",[]):
			g.glyph(g.canvas,"check",Rect2(r.end.x-42,r.end.y-55,36,36),RUST)

# Reveal the mirror surround, wood and wall under the perfume bottle using
# the adjacent, unoccluded canvas at the same heights.
func _counter(closeup:=false):
	var scale=Vector2(1.5,1.5) if closeup else Vector2(1664./1672.,936./941.)
	var offset=Vector2(367,73)-Vector2(502,25)*scale if closeup else Vector2.ZERO
	for strip in [
		[Rect2(946,413,74,4),Rect2(946,417,74,33)],
		[Rect2(891,450,61,28),Rect2(942,450,78,28)],
		[Rect2(910,478,20,60),Rect2(929,478,91,60)]
	]:
		var source:Rect2=strip[0]
		var dest:Rect2=strip[1]
		if closeup:
			dest.size.y=minf(dest.size.y,488.-dest.position.y)
			source.size.y=minf(source.size.y,dest.size.y)
		g.crop("B",source,Rect2(dest.position*scale+offset,dest.size*scale))

func _paid(): return v("coast_paid",false)
func _washed(): return v("coast_wash",false)
func _sprayed(): return v("coast_mist",false)
func _revealed(): return v("coast_clean",false)
func _drawer(): return v("coast_drawer",false)

func act(id:String):
	if g.sel != "":
		if id=="washer" and g.sel=="coin" and not _paid():
			var index=clampi(floori((g.canvas.get_local_mouse_position().x-575.)/310.),0,2)
			var slot=Vector2(524,225) if g.detail=="slot" else Vector2(624+index*310,390)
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
			if not g.linked and not _paid() and not g.has_item("coin"):
				g.give("coin",Vector2(1590,571))
			elif g.linked and not _paid() and not g.has_item("coin"):
				g.open("change")
			else: g.no()
		"clock": g.zoom("A",Rect2(1454,0,218,224))
		"washer":
			if _washed(): g.zoom("A",Rect2(598,423,903,280))
			elif _paid(): g.open("cycle")
			else: g.open("slot")
		"glass":
			if g.linked: g.travel()
			else: g.no()
		"socks": g.zoom("A",Rect2(843,7,473,303))
		"laundry": g.zoom("A",Rect2(232,737,324,204))
		"bubbles": g.zoom("A",Rect2(506,62,241,272))
		"news":
			if g.linked and not _paid() and not g.has_item("coin"):
				g.give("coin",Vector2(166,681))
			else: g.zoom("B",Rect2(25,628,255,124))
		"spray":
			if not _sprayed() and not g.has_item("spray"):
				g.give("spray",Vector2(954,469))
			else: g.zoom("B",Rect2(915,395,222,149))
		"towels":
			if not g.linked and not _revealed() and not g.has_item("towel"):
				g.give("towel",Vector2(1054,547))
			else: g.zoom("B",Rect2(968,221,116,169))
		"mirror":
			if g.detail=="reflection": g.open("")
			elif _sprayed() or g.has_item("spray"): g.open("reflection")
			else: g.zoom("B",Rect2(503,17,627,467))
		"drawer":
			if _drawer() and not g.has_item("key"):
				g.give("key",Vector2(876,567))
			else: g.no()
		"chair": g.zoom("B",Rect2(433,348,180,104))
		"face0","face1","face2": _press(id.right(1).to_int())
		"bell": g.no()

func detail(id:String):
	match id:
		"change":
			g.crop("A",Rect2(1505,236,167,532),Rect2(518,72,240,765))
			g.crop("B",Rect2(31,614,243,198),Rect2(794,260,486,396))
			g.item("coin",Rect2(987,422,80,80))
			g.spot("glass",Rect2(794,260,486,396))
		"slot":
			g.crop("A",Rect2(582,327,302,238),Rect2(387,82,890,701))
			g.item("coin",Rect2(459,271,158,158)).modulate.a=.64
			g.spot("washer",Rect2(387,82,890,701))
		"cycle":
			g.crop("A",Rect2(582,326,928,432),Rect2(136,100,1392,648))
			dials.clear()
			turns.clear()
			for i in 3: _dial(i)
		"reflection":
			g.crop("B",Rect2(502,25,620,463),Rect2(367,73,930,694.5))
			_counter(true)
			var area=Rect2(496,211,672,223.5)
			if _revealed(): _reflections(area)
			elif _sprayed(): _mist(VIEW_FOG_ZONE,.91)
			g.spot("mirror",Rect2(367,73,930,694.5))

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
	if not _revealed() or _drawer():
		g.zoom("B",FACES[i])
		return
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

func _clock(i:int,center:Vector2,diameter:float):
	if not clock_filter:
		clock_filter=Shader.new()
		clock_filter.code=CLOCK_LAYER
	var size=Vector2.ONE*diameter
	var face=g.crop("A",Rect2(1466,11,200,200),Rect2(center-size/2,size))
	var material=ShaderMaterial.new()
	material.shader=clock_filter
	var angle=deg_to_rad(HAND_ANGLES[i])
	material.set_shader_parameter("angle",angle-deg_to_rad(v("coast_hands",[0,0,0])[i]*30.))
	material.set_shader_parameter("axis",Vector2.UP.rotated(angle))
	face.material=material
	return face

func _dial(i:int):
	var center:Vector2=CENTERS[i]
	var face=_clock(i,center,310)
	dials.append(face)
	var hit=g.hotspot(g.canvas,Rect2(center-Vector2(157,157),Vector2(314,314)),_check_cycle,"Hand"+str(i))
	hit.mouse_force_pass_scroll_events=false
	hit.gui_input.connect(_drag.bind(i,hit))
	for d in [-1,1]:
		var x=center.x+84*d
		var button=g.hotspot(g.canvas,Rect2(x-64,621,128,109),_step.bind(i,d))
		var bg=g.slab(button,Rect2(18,15,92,74),Color("#fff0d7ec"),DARK,24)
		var mark=g.glyph(bg,"chevron",Rect2(20,11,52,52),DARK)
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
	var displayed=dial.material.get_shader_parameter("angle")
	var angle=deg_to_rad(HAND_ANGLES[i]-hour*30.)
	if turns.has(i) and turns[i].is_valid(): turns[i].kill()
	turns[i]=dial.create_tween().set_trans(Tween.TRANS_SINE)
	turns[i].tween_property(dial,"material:shader_parameter/angle",displayed+angle_difference(displayed,angle),.13)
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
		var dial=dials[i]
		dial.pivot_offset=dial.size/2
		t.tween_property(dial,"rotation",TAU,.64+i*.12).set_delay(.21)
		t.tween_property(dial,"modulate:a",0.,.35).set_delay(.49+i*.12)
	await t.finished
	g.busy=false
	g.state.coast_wash=true
	g.open("")
	g.give("towel",CLOCKS[0])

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
