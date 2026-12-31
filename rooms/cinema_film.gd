extends RefCounted
## The five passengers are the five spectators, seen from the other side.
## Both the little projection and the editing table read the same strip.
const FIRST := [2,4,3,0,1]
const ORDER := [0,1,2,3,4]
const CUTS := [0,360,666,1026,1313,1672]
const STRIP := Rect2(132,129,1400,680)
const FRAME := Vector2(264,602)
const PAPER := Vector2(1672,941)
var g
var fronts: Array
var selected := -1

func _init(game):
	g=game

func order() -> Array:
	return g.state.get("sequence", FIRST)

func project():
	var layer=g.box(g.world,g.FULL)
	layer.name="Projection"
	var whole=order()==ORDER
	for i in (1 if whole else 5):
		var slot=order()[i]
		var a=0. if whole else i*.2
		var b=1. if whole else (i+1)*.2
		var x0=0 if whole else CUTS[slot]
		var x1=1672 if whole else CUTS[slot+1]
		var panel=Polygon2D.new()
		panel.texture=g.texture("mariners")
		panel.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		panel.polygon=PackedVector2Array([_corner(a,false),_corner(b,false),_corner(b,true),_corner(a,true)])
		panel.uv=PackedVector2Array([Vector2(x0,0),Vector2(x1,0),Vector2(x1,941),Vector2(x0,941)])
		layer.add_child(panel)
	return layer

func _corner(u:float,bottom:bool):
	var p=Vector2(700,230).lerp(Vector2(986,217),u) if bottom else Vector2(700,74).lerp(Vector2(986,70),u)
	return p*g.FULL.size/PAPER

func detail():
	selected=-1
	fronts.clear()
	if order()==ORDER:
		g._photo(g.canvas,"mariners",Rect2(128,72,1408,792))
		return
	var bed=g.slab(g.canvas,STRIP,Color("#15161a"),Color("#524238"),9,8)
	bed.mouse_filter=Control.MOUSE_FILTER_STOP
	for y in [12,647]:
		for j in 35:
			g.slab(bed,Rect2(9+40*j,y,22,19),Color("#fff2cf"),g.INVISIBLE,4)
	for i in 5:
		var pos=STRIP.position+Vector2(8+280*i,39)
		var eye=g.hotspot(g.canvas,Rect2(pos,FRAME),_choose.bind(i),"Frame"+str(i))
		var backing=g.slab(eye,Rect2(Vector2(-5,-5),FRAME+Vector2(10,10)),Color("#15161a"),g.INVISIBLE,1)
		var index=order()[i]
		var middle=(CUTS[index]+CUTS[index+1])*.5
		var art=g.crop("mariners",Rect2(middle-143,205,286,652),Rect2(pos,FRAME))
		art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		fronts.append([art,backing])
		eye.mouse_entered.connect(art.set_modulate.bind(Color(1.09,1.09,1.09)))
		eye.mouse_exited.connect(art.set_modulate.bind(Color.WHITE))

func _choose(i:int):
	if g.busy: return
	g.fx("button",-7)
	if selected<0 or selected==i:
		selected=-1 if selected==i else i
		var card=fronts[i]
		card[1].get_theme_stylebox("panel").bg_color=Color("#ffb638") if selected>=0 else Color("#15161a")
		card[0].position.y=STRIP.position.y+39+(-15 if selected>=0 else 0)
		return
	g.busy=true
	var row=order().duplicate()
	var j=selected
	var first=fronts[j][0]
	var second=fronts[i][0]
	first.z_index=1
	var t=first.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(first,"position",second.position,.28)
	t.parallel().tween_property(second,"position",first.position+Vector2(0,15),.28)
	await t.finished
	var temp=row[i]
	row[i]=row[j]
	row[j]=temp
	g.state.sequence=row
	selected=-1
	if row==ORDER:
		# Save the completion and the last splice together, even if the
		# player closes the window while the restored film fills the screen.
		g.puzzle.view.reset()
		g.win("film")
		g.fx("applause",-6)
		var reveal=1.35
		var caption=g.puzzle.notice("상영이 끝났습니다","check",reveal+3.)
		await g.get_tree().create_timer(reveal).timeout
		g.open("")
		# Keep the same caption through the cut, then let the next action dismiss it.
		caption.reparent(g.page,false)
	else:
		g.refresh()
	g.busy=false
