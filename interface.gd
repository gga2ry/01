extends Control
## A small, common set of controls for the room and its close-ups.
const CINEMA_GLOW = preload("res://rooms/cinema_glow.gd")
const W := 1664.0
const H := 936.0
const FULL := Rect2(0,0,W,H)
const CREAM := Color("#fff0cb")
const INK := Color("#14213c")
const NAVY := Color("#0b142c")
const WHITE := Color.WHITE
const INVISIBLE := Color.TRANSPARENT
const SERIF = preload("res://fonts/SerifCJK-Bold.otf")
const SANS = preload("res://fonts/SansCJK-Regular.otf")
const PROPS = preload("res://art/props.png")
const MOONBEAM = preload("res://art/moonbeam.png")
const PASS = preload("res://art/ticket.png")
const ALBUM = preload("res://art/lake.png")
const VAL = preload("res://art/validator.png")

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

func letter(parent,r:Rect2) -> Control:
	# Register the same ink layer on the stationery at both inventory and reading sizes.
	var paper=prop(parent,"note",r)
	var scale_factor=r.size.x/774.0
	var print_area=Rect2(Vector2(52,42)*scale_factor,Vector2(652,652)*scale_factor)
	var illustration=picture(paper,MOONBEAM,print_area)
	illustration.name="ClueIllustration"
	illustration.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	illustration.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return paper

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

# Input and cursor feedback share the exact same contour, including when
# the parent artwork moves, scales or disappears behind a modal.
class Target extends Button:
	# Unlike the node name, this stays the same for disjoint parts of one object.
	var tag: String
	var kind: String
	var outline: PackedVector2Array
	var mask: BitMap
	var item_target := true
	var cinema := false
	var border: Node2D

	func _has_point(point:Vector2) -> bool:
		if not Rect2(Vector2.ZERO,size).has_point(point): return false
		if mask:
			return mask.get_bitv(Vector2i(point/size*Vector2(mask.get_size())))
		return outline.is_empty() or Geometry2D.is_point_in_polygon(point,outline)

	func _contours() -> Array:
		if mask:
			var pixels=mask.get_size()
			var paths=mask.opaque_to_polygons(Rect2i(Vector2i.ZERO,pixels),1.5)
			var fit=Transform2D.IDENTITY.scaled(size/Vector2(pixels))
			for i in paths.size(): paths[i]=fit*paths[i]
			return paths
		if not outline.is_empty(): return [outline]
		return [PackedVector2Array([Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)])]

	func highlight(on:bool):
		if on and cinema:
			if not border:
				border=CINEMA_GLOW.new(self)
				add_child(border)
			border.visible=true
			border.reveal()
			return
		# Trace only once, on first hover. Local geometry follows the actual
		# button through camera moves, clipped tools and puppet joint rotations.
		if on and not border:
			border=Node2D.new()
			add_child(border)
			var paths=_contours()
			for outer in [true,false]:
				for path in paths:
					if path.size()<3: continue
					var stroke=Line2D.new()
					stroke.points=path
					stroke.closed=true
					stroke.joint_mode=Line2D.LINE_JOINT_ROUND
					stroke.antialiased=true
					stroke.width=8.0 if outer else 4.5
					stroke.default_color=Color("#201a2cc9") if outer else Color("#fff3be")
					border.add_child(stroke)
		if border: border.visible=on

func cinema_effects() -> bool:
	return false

func cursor_item() -> String:
	return ""

func hotspot(parent,r:Rect2,action:Callable,tag:="",kind:="action",outline:=PackedVector2Array()) -> Button:
	var b=Target.new()
	b.kind=kind
	b.tag=tag
	for p in outline:
		b.outline.append(p-r.position)
	b.name=tag if tag else "Action"
	b.flat=true
	b.focus_mode=Control.FOCUS_NONE
	for state in ["normal","pressed","hover","focus","disabled"]:
		b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	add_view(parent,b,r)
	b.mouse_filter=Control.MOUSE_FILTER_STOP
	if kind!="default" and cinema_effects():
		b.cinema=true
		b.pressed.connect(CINEMA_GLOW.contact.bind(get_node("Pointer"),b))
	b.pressed.connect(action)
	return b

func shaped(parent,points:Array,action:Callable,tag:String,kind:String) -> Button:
	assert(points.size()>=6 and points.size()%2==0)
	var outline=PackedVector2Array()
	var bounds=Rect2(points[0],points[1],0,0)
	for i in range(0,points.size(),2):
		var p=Vector2(points[i],points[i+1])
		outline.append(p)
		bounds=bounds.expand(p)
	return hotspot(parent,bounds,action,tag,kind,outline)

func control_kind(c:Control) -> String:
	if c is Target: return c.kind
	if c and c.mouse_default_cursor_shape in [CURSOR_POINTING_HAND,CURSOR_DRAG]: return "action"
	return "default"

# Viewport-space probe for regression tests, including modal backdrops.
func pointer_at(point:Vector2) -> String:
	var controls=find_children("*","Control",true,false)
	controls.reverse()
	for c in controls:
		if not c.is_visible_in_tree() or c.mouse_filter==MOUSE_FILTER_IGNORE: continue
		var local=c.get_global_transform_with_canvas().affine_inverse()*point
		if c is Target:
			if c._has_point(local): return control_kind(c)
		elif Rect2(Vector2.ZERO,c.size).has_point(local):
			return control_kind(c)
	return "default"

func _accent(b:Button,c:Control):
	c.pivot_offset=c.size*.5
	b.mouse_entered.connect(func(): c.modulate=Color(1.14,1.14,1.14))
	b.mouse_exited.connect(func():
		c.modulate=Color.WHITE
		c.scale=Vector2.ONE)
	b.button_down.connect(func(): c.scale=Vector2.ONE*.95)
	b.button_up.connect(func(): c.scale=Vector2.ONE)

func coin(parent,id:String,x:float,y:float,cb:Callable,d:=76.0,lit:=false,kind:="action") -> Button:
	if id=="inspect": kind="inspect"
	if id=="stages": kind="travel"
	var b=hotspot(parent,Rect2(x-d/2,y-d/2,d,d),cb,id,kind)
	b.item_target=false
	var a=slab(b,Rect2(1,1,d-2,d-2),Color("#ebe2d1") if lit else Color("#14151eef"),INVISIBLE,d*.29,3)
	glyph(a,id,Rect2(d*.22,d*.22,d*.56,d*.56),INK if lit else CREAM)
	_accent(b,a)
	return b

func bag_button(parent,cb:Callable,count:int,active:bool,has_selected:=false) -> Button:
	var b=hotspot(parent,Rect2(33,792,106,106),cb,"bag")
	b.item_target=false
	var base=slab(b,Rect2(1,1,104,104),Color("#ebe2d1") if active else Color("#14151eef"),
		CREAM if has_selected else INVISIBLE,30,3)
	if not has_selected:
		glyph(base,"bag",Rect2(22,22,60,60),INK if active else CREAM)
	_accent(b,base)
	if count>0:
		var badge=slab(b,Rect2(73,-10,43,43),CREAM,INK,22,1)
		badge.z_index=1
		var number=txt(b,str(count),Rect2(73,-12,43,43),26,INK,true)
		number.name="BagCount"
		number.z_index=2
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
	txt(c,"승  차  권",Rect2(230,66,468,78),47,ink,true)
	txt(c,"07     /     침대 객실",Rect2(230,141,468,45),24,red,true)
	if not punch:
		glyph(c,"moon",Rect2(97,137,104,104),ink)
	if not route.is_empty():
		for k in 4:
			glyph(c,route[k],Rect2(250+121*k,199,64,64),ink)
			if k<3:
				glyph(c,"arrow",Rect2(326+121*k,219,28,28),red)
	txt(c,"No.  0 0 7 2 1     ·     편 도",Rect2(208,269,510,40),19,red)
	return c

func stub(parent,r:Rect2):
	var stock=AtlasTexture.new()
	stock.atlas=PASS
	stock.region=Rect2(1610,0,431,770)
	return picture(parent,stock,r)

func thumb(parent,id:String,r:Rect2):
	var a=box(parent,r)
	var fit=Vector2(144,112)
	a.scale=Vector2.ONE*minf(r.size.x/fit.x,r.size.y/fit.y)
	a.position+=(r.size-fit*a.scale)/2
	match id:
		"key": prop(a,"key",Rect2(2,34,140,45))
		"note": letter(a,Rect2(21,8,102,97))
		"photo": picture(a,ALBUM,Rect2(6,12,132,88))
		"paper":
			var cut=box(a,Rect2(4,24,136,65))
			cut.clip_contents=true
			picture(cut,PASS,Rect2(0,0,172,65))
			glyph(cut,"moon",Rect2(16,23,20,20),INK)
		"stub": stub(a,Rect2(43,4,58,104))
		"ticket":
			picture(a,PASS,Rect2(0,29,144,54))
			glyph(a,"moon",Rect2(13,47,17,17),INK)
	return a
