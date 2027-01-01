extends RefCounted
## Neither guest has a four-measure cup. Transfer until the pouring jug
## empties or the receiving jug fills. The two red marks are the order.
const POUR = preload("res://rooms/cinema_coffee.gdshader")
const CAP := [8,5,3]
const GOAL := [4,4,0]
const MID := [318,839,1344]
const RIMS := [247,358,508]
const BASE := 734.
const PLATE := Rect2(160,90,1344,756)
const RED := Color("#c83118")
const DARK := Color("#32201b")
var g
var source:=-1
var amounts:Array
var indicators:Array
var liquid:ShaderMaterial
var prompt:Label

func _init(game):
	g=game

func detail():
	if g.state.get("coffee",false) or not g.state.get("order_seen",false):
		var art=g._photo(g.canvas,"coffee",Rect2(240,137,1184,662))
		art.mouse_filter=Control.MOUSE_FILTER_STOP
		if not g.state.get("coffee",false):
			g.shaped(g.canvas,[337,337,491,195,685,198,771,357,785,468,807,519,768,572,
				701,571,667,489,558,476,417,464],_take_order,"Moka","inspect")
			g.shaped(g.canvas,[724,643,754,591,810,584,878,608,1017,618,1051,659,757,697],
				_take_order,"Cups","inspect")
			g.coin(g.canvas,"cup",832,835,_take_order,90)
		return
	_table()

func _take_order():
	g.state.order_seen=true
	g.fx("cup")
	g.open("coffee")

func _table():
	g.puzzle._plate("carafes",PLATE).material=_setup_liquid()
	source=-1
	indicators.clear()
	for i in 3:
		var x=MID[i]
		var level=RIMS[i]
		for n in range(1,CAP[i]+1):
			var y=lerpf(BASE,level,float(n)/CAP[i])
			# A red index at the same quantity on both serving glasses.
			if n==4:
				for side in [-1,1]:
					g.slab(g.canvas,Rect2(x+(90 if side>0 else -158),y-5,68,10),RED,g.CREAM,3)
			else:
				g.slab(g.canvas,Rect2(x-142,y-3,35,6),DARK,g.CREAM,3)
		var label=g.slab(g.canvas,Rect2(x-95,793,190,77),DARK,g.CREAM,35)
		var count=g.txt(label,str(amounts[i])+" / "+str(CAP[i]),Rect2(0,-3,190,77),43,g.CREAM,true)
		indicators.append(count)
		var jug=g.hotspot(g.canvas,Rect2(x-195,level-68,455,946-level),_select.bind(i),"Jug"+str(i))
		g._accent(jug,label)
	prompt=g.txt(g.canvas,"",Rect2(536,949,600,96),43,g.CREAM,true)
	prompt.mouse_filter=Control.MOUSE_FILTER_STOP
	_choices()
	# A picture order slip above the pitchers, with each guest's share.
	g.slab(g.canvas,Rect2(624,86,579,165),Color("#fff5d9"),DARK,18,5)
	for i in 2:
		var x=649+282*i
		var face=g.crop("coffee",Rect2(242,159,439,362) if i==0 else Rect2(973,319,403,332),
			Rect2(x,104,153,126))
		face.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		g.txt(g.canvas,"4",Rect2(x+160,102,72,116),68,RED,true)
		g.glyph(g.canvas,"cup",Rect2(x+182,197,35,35),DARK)
	g.coin(g.canvas,"restart",1540,141,_reset,100)

func _choices():
	prompt.text="따를 주전자" if source<0 else "받을 주전자"
	for i in 3:
		var selected=i==source
		var available=amounts[i]>0 if source<0 else amounts[i]<CAP[i]
		var label=indicators[i].get_parent()
		var style=label.get_theme_stylebox("panel")
		style.bg_color=Color("#ffcd68") if selected else DARK
		style.border_color=g.CREAM if selected or available else Color("#b69b84")
		indicators[i].add_theme_color_override("font_color",DARK if selected else g.CREAM)
		label.self_modulate.a=1. if selected or available else .6
		indicators[i].text=str(amounts[i])+" / "+str(CAP[i])

func _reject(i:int):
	g.fx("knock")
	var label=indicators[i]
	var t=label.create_tween()
	for dx in [-8.,8.,0.]: t.tween_property(label,"position:x",dx,.08)

func _levels():
	return Vector3(amounts[0]/8.,amounts[1]/5.,amounts[2]/3.)

func _setup_liquid():
	amounts=g.state.get("measures",[8,0,0]).duplicate()
	liquid=ShaderMaterial.new()
	liquid.shader=POUR
	liquid.set_shader_parameter("levels",_levels())
	return liquid

func _reset():
	g.state.erase("measures")
	g.fx("paper")
	g.refresh()

func _select(i:int):
	if g.busy: return
	if source<0 or source==i:
		if amounts[i]==0:
			_reject(i)
			return
		source=i if source<0 else -1
		liquid.set_shader_parameter("chosen",source)
		_choices()
		g.fx("click")
		return
	var qty=mini(amounts[source],CAP[i]-amounts[i])
	if qty==0:
		_reject(i)
		return
	g.busy=true
	g.fx("cup")
	amounts[source]-=qty
	amounts[i]+=qty
	liquid.set_shader_parameter("chosen",-1)
	source=-1
	var t=g.canvas.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(liquid,"shader_parameter/levels",_levels(),.23+.039*qty)
	await t.finished
	_choices()
	g.state.measures=amounts.duplicate()
	if amounts==GOAL:
		await g.get_tree().create_timer(.38).timeout
		g.puzzle.restore_color("coffee")
	else: g.save()
	g.busy=false
