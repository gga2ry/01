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

func _sample(i:int,r:Rect2):
	var id=SOURCES[i]
	var card=g.slab(g.canvas,r.grow(4),INKS[i],g.INVISIBLE,4)
	var art=g.crop("easel" if i==2 else id,STILLS[i],r)
	art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not g.state.get(id,false):
		var fades=ShaderMaterial.new()
		fades.shader=PRINT
		art.material=fades
	var button=g.hotspot(g.canvas,r,g.open.bind(id),id,"inspect")
	button.mouse_entered.connect(card.set_scale.bind(Vector2(1.04,1.07)))
	button.mouse_exited.connect(card.set_scale.bind(Vector2.ONE))
	card.pivot_offset=card.size*.5
	g._accent(button,art)
	return art

func _sources():
	# Unfinished frames stay monochrome. The same frames reappear on the
	# film strip as each colour returns, without labels over the artwork.
	var rail=g.slab(g.canvas,Rect2(387,733,890,185),Color("#12141c"),g.INVISIBLE,10,5)
	rail.mouse_filter=Control.MOUSE_FILTER_STOP
	g.txt(g.canvas,"색 되찾기",Rect2(169,775,211,94),34,g.CREAM,true).mouse_filter=Control.MOUSE_FILTER_STOP
	for i in 3:
		_sample(i,Rect2(410+i*289,750,267,150))

func receipt(id:String):
	g.slab(g.canvas,Rect2(519,816,452,111),Color("#14151ef8"),g.INVISIBLE,12,3).mouse_filter=Control.MOUSE_FILTER_STOP
	for i in 3:
		var frame=_sample(i,Rect2(535+146*i,835,128,72))
		if id==SOURCES[i]:
			g.appear(frame,10,.28)
	if g.state.get("running",false):
		g.coin(g.page,"arrow",1030,870,g.open.bind("film"),84)

func _controls():
	var lamps=[]
	g.txt(g.canvas,"다섯 명 모두 밝히기",Rect2(491,868,682,60),32,g.CREAM,true).mouse_filter=Control.MOUSE_FILTER_STOP
	for i in 5:
		var x=SHOW.position.x+CAST[i]*SHOW.size.x/PAPER.x
		var button=g.hotspot(g.canvas,Rect2(x-85,752,170,110),_switch.bind(i),"Footlight"+str(i))
		var on=(_lights() & (1<<i))!=0
		var housing=g.slab(button,Rect2(5,2,160,106),Color("#ffce68") if on else g.NAVY,Color("#d8af6d"),31,4)
		g.glyph(housing,"lamp",Rect2(46,19,68,68),g.NAVY if on else g.CREAM)
		housing.pivot_offset=housing.size*.5
		lamps.append(housing)
		# Touching an actor works too. The separation follows the gaps between bodies.
		var left=SHOW.position.x if i==0 else x-(CAST[i]-CAST[i-1])*.5*SHOW.size.x/PAPER.x
		var right=SHOW.end.x if i==4 else x+(CAST[i+1]-CAST[i])*.5*SHOW.size.x/PAPER.x
		var actor=g.hotspot(g.canvas,Rect2(left,224,right-left,420),_switch.bind(i),"Sailor"+str(i))
		for target in [button,actor]:
			target.mouse_entered.connect(_preview.bind(lamps,i))
			target.mouse_exited.connect(_preview.bind(lamps,-1))
			target.button_down.connect(_preview.bind(lamps,i))
	g.coin(g.canvas,"restart",1524,804,_reset,80)

func _preview(lamps:Array,center:int):
	# Raise the entire linked group before release, preserving the current
	# on/off colours. On touch the same preview is visible while holding.
	for j in lamps.size():
		var lamp=lamps[j]
		if not is_instance_valid(lamp): continue
		var affected=center>=0 and absi(j-center)<=1
		lamp.position.y=-11 if affected else 2
		lamp.modulate.a=1. if affected or center<0 else .56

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
