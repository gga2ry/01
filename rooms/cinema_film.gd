extends RefCounted
## The town screen and the close-up are two projections of the same print.
const PRINT = preload("res://rooms/cinema_print.gdshader")
const SOURCES := ["spyglass","coffee","painter"]
const INKS := [Color("#48bafa"),Color("#ef5033"),Color("#ffbf32")]
const STILLS := [Rect2(482,58,638,417),Rect2(318,98,1040,678),Rect2(8,26,890,578)]
const PAPER := Vector2(1672,941)
const SHOW := Rect2(220,32,1224,688)
const CAST := [161,511,852,1187,1490]
const START := 14
const ALL := 31
var g
var print_mat:ShaderMaterial

func _init(game):
	g=game

func _colors() -> Vector3:
	return Vector3(float(g.state.get("spyglass",false)),float(g.state.get("coffee",false)),
		float(g.state.get("painter",false)))

func _lights() -> int:
	return g.state.get("footlights",START) if _colors()==Vector3.ONE else ALL

func _print() -> ShaderMaterial:
	var mat=ShaderMaterial.new()
	mat.shader=PRINT
	mat.set_shader_parameter("ink",_colors())
	mat.set_shader_parameter("lit",_lights())
	return mat

func project():
	var layer=g.box(g.world,g.FULL)
	layer.name="Projection"
	var panel=Polygon2D.new()
	panel.texture=g.texture("mariners")
	panel.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	panel.polygon=Transform2D.IDENTITY.scaled(g.FULL.size/PAPER)*PackedVector2Array([
		Vector2(700,74),Vector2(986,70),Vector2(986,217),Vector2(700,230)])
	panel.uv=PackedVector2Array([Vector2.ZERO,Vector2(PAPER.x,0),PAPER,Vector2(0,PAPER.y)])
	panel.material=_print()
	layer.add_child(panel)
	return layer

func detail():
	if g.phase=="done" or g.state.get("footlights",0)==ALL:
		g._photo(g.canvas,"mariners",Rect2(128,72,1408,792))
		return
	var art=g._photo(g.canvas,"mariners",SHOW)
	art.mouse_filter=Control.MOUSE_FILTER_STOP
	print_mat=_print()
	art.material=print_mat
	if _colors()!=Vector3.ONE:
		_sources()
	else:
		_controls()

func _sources():
	# The three film samples double as shortcuts. Only the matching pigment
	# comes back on the big screen, independently of the order of discovery.
	var rail=g.slab(g.canvas,Rect2(387,733,890,185),Color("#12141c"),g.INVISIBLE,10,5)
	rail.mouse_filter=Control.MOUSE_FILTER_STOP
	for i in 3:
		var x=410+i*289
		var id=SOURCES[i]
		var found=g.state.get(id,false)
		var r=Rect2(x,750,267,150)
		var card=g.slab(g.canvas,r.grow(4),INKS[i],g.INVISIBLE,4)
		var art=g.crop("easel" if i==2 else id,STILLS[i],r)
		art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if not found:
			var fades=ShaderMaterial.new()
			fades.shader=PRINT
			art.material=fades
		var button=g.hotspot(g.canvas,r,g.open.bind(id),id,"inspect")
		var seal=g.slab(button,Rect2(8,86,58,56),INKS[i],g.INK,28)
		g.glyph(seal,"check" if found else "inspect",Rect2(10,9,38,38),g.INK)
		button.mouse_entered.connect(card.set_scale.bind(Vector2(1.04,1.07)))
		button.mouse_exited.connect(card.set_scale.bind(Vector2.ONE))
		card.pivot_offset=card.size*.5

func receipt(id:String):
	var ink=INKS[SOURCES.find(id)]
	var card=g.slab(g.page,Rect2(700,822,264,94),Color("#14151ef8"),ink,18,3)
	g.glyph(card,"check",Rect2(17,25,44,44),ink)
	for i in 3:
		var dot=g.slab(card,Rect2(77+i*56,27,40,40),INKS[i] if _colors()[i]>0. else g.INVISIBLE,INKS[i],20)
		if id==SOURCES[i]:
			dot.pivot_offset=dot.size*.5
			dot.scale=Vector2.ONE*1.85
			dot.create_tween().tween_property(dot,"scale",Vector2.ONE,.33).set_trans(Tween.TRANS_BACK)
	if g.state.get("running",false):
		g.coin(g.page,"arrow",1030,870,g.open.bind("film"),84)
	g.appear(card,20,.18)

func _controls():
	for i in 5:
		var x=SHOW.position.x+CAST[i]*SHOW.size.x/PAPER.x
		var button=g.hotspot(g.canvas,Rect2(x-85,752,170,110),_switch.bind(i),"Footlight"+str(i))
		var on=(_lights() & (1<<i))!=0
		var housing=g.slab(button,Rect2(5,2,160,106),g.NAVY,Color("#d8af6d"),31,4)
		g.glyph(housing,"lamp",Rect2(58,9,44,44),Color("#ffdb7d") if on else g.CREAM)
		for j in range(maxi(0,i-1),mini(5,i+2)):
			var lit=_lights() & (1<<j)
			g.slab(housing,Rect2(67+37*(j-i),61,26,26),Color("#ffce68") if lit else g.INVISIBLE,g.CREAM,13)
		g._accent(button,housing)
		# Touching an actor works too. The separation follows the gaps between bodies.
		var left=SHOW.position.x if i==0 else x-(CAST[i]-CAST[i-1])*.5*SHOW.size.x/PAPER.x
		var right=SHOW.end.x if i==4 else x+(CAST[i+1]-CAST[i])*.5*SHOW.size.x/PAPER.x
		g.hotspot(g.canvas,Rect2(left,224,right-left,420),_switch.bind(i),"Sailor"+str(i))
	g.coin(g.canvas,"restart",1524,804,_reset,80)

func _reset():
	g.state.erase("footlights")
	g.fx("click")
	g.refresh()

func _switch(i:int):
	if g.busy or g.phase=="done": return
	g.busy=true
	var group=(7<<i)>>1
	var lights=(_lights() ^ group) & ALL
	g.state.footlights=lights
	g.fx("lamp")
	print_mat.set_shader_parameter("lit",lights)
	if lights!=ALL:
		g.refresh()
		g.busy=false
		return
	# Completing the light test unlocks the sound booth. The screening
	# ends only after the actual movie has played with the right effects.
	g.save()
	g.fx("accept")
	g.puzzle.view.reset()
	await g.get_tree().create_timer(.53).timeout
	g.puzzle.cut.solved("lamps")
