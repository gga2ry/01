extends Control
## A small, common set of controls for the room and its close-ups.
const W := 1664.0
const H := 936.0
const FULL := Rect2(0,0,W,H)
const CREAM := Color("#fff0cb")
const GOLD := Color("#efc47d")
const INK := Color("#14213c")
const NAVY := Color("#0b142c")
const FOIL := Color("#ffe0a0")
const MIST := Color("#d2d6e6")
const WHITE := Color.WHITE
const BLACK := Color.BLACK
const INVISIBLE := Color.TRANSPARENT
const SERIF = preload("res://fonts/SerifCJK-Bold.otf")
const SANS = preload("res://fonts/SansCJK-Regular.otf")
const PROPS = preload("res://art/props.png")
const PASS = preload("res://art/ticket.png")
const ALBUM = preload("res://art/lake.png")
const VAL = preload("res://art/validator.png")
const STAMPS = ["moon","star","mountain","pine","house","lake"]

func add_view(parent: Node, c: Control, r: Rect2):
	parent.add_child(c)
	c.position=r.position
	c.size=r.size
	c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return c

func box(parent,r: Rect2) -> Control:
	return add_view(parent,Control.new(),r)

func slab(parent,r: Rect2,hue: Color,edge:=INVISIBLE,rad:=0.0,shadow:=0) -> Panel:
	var c = add_view(parent,Panel.new(),r)
	var style=StyleBoxFlat.new()
	style.bg_color=hue
	style.set_corner_radius_all(roundi(rad))
	if edge.a>0:
		style.set_border_width_all(2)
		style.border_color=edge
	if shadow:
		style.shadow_color=Color(0,0,0,.42)
		style.shadow_size=shadow
		style.shadow_offset=Vector2(1,5)
	c.add_theme_stylebox_override("panel",style)
	return c

func wash(parent,r: Rect2,colors: Array,offsets: Array,vertical:=false):
	var tex = GradientTexture2D.new()
	tex.width=256
	tex.height=256 if vertical else 2
	tex.gradient=Gradient.new()
	tex.gradient.colors=PackedColorArray(colors)
	tex.gradient.offsets=PackedFloat32Array(offsets)
	tex.fill_to=Vector2(0,1) if vertical else Vector2(1,0)
	return picture(parent,tex,r)

func picture(parent,texture: Texture2D,r: Rect2,tint:=WHITE) -> TextureRect:
	var c=TextureRect.new()
	c.texture=texture
	c.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	c.self_modulate=tint
	return add_view(parent,c,r)

func prop(parent,which:String,r:Rect2):
	var region=AtlasTexture.new()
	region.atlas=PROPS
	region.region=Rect2(140,26,976,930) if which=="note" else Rect2(171,976,866,278)
	return picture(parent,region,r)

func glyph(parent,id:String,r:Rect2,hue:=CREAM):
	return picture(parent,load("res://icons/"+id+".svg"),r,hue)

func txt(parent,msg:String,r:Rect2,px:int,hue:=CREAM,serif:=false,align:=HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l=Label.new()
	l.text=msg
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment=align
	l.add_theme_font_override("font", SERIF if serif else SANS)
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",hue)
	l.add_theme_constant_override("line_spacing",5)
	return add_view(parent,l,r)

func hotspot(parent,r:Rect2,action:Callable,tag:="") -> Button:
	var b=Button.new()
	b.name=tag if tag else "Action"
	b.flat=true
	b.focus_mode=Control.FOCUS_NONE
	for state in ["normal","pressed","hover","focus","disabled"]:
		b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	add_view(parent,b,r)
	b.mouse_filter=Control.MOUSE_FILTER_STOP
	b.pressed.connect(action)
	return b

func _accent(b:Button,c:Control):
	c.pivot_offset=c.size*.5
	b.mouse_entered.connect(func(): c.modulate=Color(1.14,1.14,1.14))
	b.mouse_exited.connect(func():
		c.modulate=Color.WHITE
		c.scale=Vector2.ONE)
	b.button_down.connect(func(): c.scale=Vector2.ONE*.95)
	b.button_up.connect(func(): c.scale=Vector2.ONE)

func bar(parent,msg:String,r:Rect2,fn:Callable,solid:=false,ico:="",px:=29):
	var b=hotspot(parent,r,fn,msg)
	var a=slab(b,Rect2(Vector2.ZERO,r.size),FOIL if solid else Color("#101d35f5"),
			Color("#ffecc2") if solid else Color("#b59664"),r.size.y*.5,5)
	var col=INK if solid else CREAM
	var off=48 if ico else 0
	var text_width = (SERIF if solid else SANS).get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if ico:
		glyph(a,ico,Rect2((r.size.x-text_width-off)*.5,(r.size.y-35)*.5,35,35),col)
	txt(a,msg,Rect2(off,0,r.size.x-off,r.size.y),px,col,solid)
	_accent(b,a)
	return b

func coin(parent,id:String,x:float,y:float,cb:Callable,d:=76.0,lit:=false) -> Button:
	var b=hotspot(parent,Rect2(x-d/2,y-d/2,d,d),cb,id)
	var a=slab(b,Rect2(1,1,d-2,d-2),FOIL if lit else Color("#0a122ae8"),Color("#deba7e"),d*.5,4)
	glyph(a,id,Rect2(d*.24,d*.24,d*.5,d*.5),INK if lit else CREAM)
	_accent(b,a)
	return b

func appear(c:Control, rise:=16.0,time:=0.22):
	var end=c.position
	c.position.y+=rise
	c.modulate.a=0
	var t=c.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(c,"modulate:a",1.0,time)
	t.tween_property(c,"position",end,time)

func ticket(parent,r:Rect2,complete:bool,route:Array,lit:=false,punch:=false) -> Control:
	# Fixed 1000-unit registration makes the punched target line up at every scale.
	var c=box(parent,Rect2(r.position,Vector2(1000,377)))
	c.scale=Vector2.ONE*(r.size.x/1000.0)
	var cut=box(c,Rect2(0,0,1000 if complete else 789,377))
	cut.clip_contents=true
	var stock=picture(cut,PASS,Rect2(0,0,1000,377))
	if punch:
		var sh=Shader.new()
		sh.code="shader_type canvas_item; void fragment(){vec2 v=(UV-vec2(0.149,0.5))*vec2(1000.,377.); COLOR.a*=smoothstep(93.,95.,length(v));}"
		var mat=ShaderMaterial.new()
		mat.shader=sh
		stock.material=mat
	if lit:
		stock.self_modulate=Color("#c6ddff")
	var ink=Color("#263453")
	var red=Color("#913924")
	txt(c,"심 야 철 도     /     편 도 승 차 권",Rect2(215,67,489,47),24,red,true)
	txt(c,"별호수행",Rect2(224,110,470,79),51,ink,true)
	if not punch:
		if route.is_empty():
			glyph(c,"moon",Rect2(99,139,100,100),ink)
		else:
			glyph(c,"logo",Rect2(82,159,143,47),red)
	if route.is_empty():
		txt(c,"제  7  호차      ·      침대 객실",Rect2(230,208,460,52),27,ink,true)
	else:
		for k in 4:
			glyph(c,route[k],Rect2(250+121*k,199,64,64),ink)
			if k<3:
				glyph(c,"arrow",Rect2(326+121*k,219,28,28),red)
	txt(c,"N °   0 7    —    M I D N I G H T     E X P R E S S",Rect2(186,269,551,40),17,red)
	return c
