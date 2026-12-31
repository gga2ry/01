extends RefCounted
## The two wings form one trail. Only the shoulder and the bend of the
## longer wing have odd degree, so either can be the first star.
const PHOTO := Rect2(112,63,1440,810)
const LIGHT = preload("res://rooms/dream_glow.gdshader")
const STARS := [
	Vector2(660,466), Vector2(674,339), Vector2(785,212), Vector2(819,331),
	Vector2(1000,248), Vector2(1246,186), Vector2(1176,329), Vector2(1042,432),
	Vector2(878,520), Vector2(746,539), Vector2(969,364)
]
const LINKS := [
	Vector2i(0,1), Vector2i(1,2), Vector2i(2,3), Vector2i(3,4), Vector2i(4,5),
	Vector2i(5,6), Vector2i(6,7), Vector2i(7,8), Vector2i(8,9), Vector2i(0,9),
	Vector2i(0,3), Vector2i(3,10), Vector2i(6,10)
]
const GOLD := Color("#ffda62")
const ICE := Color("#95cfff")
var g
var path: Array
var traced: Array[Vector2i]
var markers: Array[Control]
var ribbons: Array[ShaderMaterial]
var undo: Button
var reset: Button
var contact := -1

func _init(game):
	g=game

func detail():
	var done:bool=g.state.get("dream",false)
	var art=g._photo(g.canvas,"dream_wings" if done else "dream",PHOTO)
	art.mouse_filter=Control.MOUSE_FILTER_STOP
	if done: return
	markers.clear()
	ribbons.clear()
	contact=-1
	path=g.state.get("dream_path",[])
	traced.clear()
	for i in range(1,path.size()):
		traced.append(_link(path[i-1],path[i]))
	for edge in LINKS:
		var delta:Vector2=STARS[edge.y]-STARS[edge.x]
		var ribbon=_light(g.canvas,Rect2(STARS[edge.x]-Vector2(0,14), Vector2(delta.length(),28)))
		ribbon.pivot_offset=Vector2(0,14)
		ribbon.rotation=delta.angle()
		ribbon.material.set_shader_parameter("span",delta.length())
		ribbons.append(ribbon.material)
	for i in STARS.size():
		var target:Control=g.box(g.canvas,Rect2(STARS[i]-Vector2(43,43),Vector2(86,86)))
		target.name="DreamStar"+str(i)
		target.mouse_filter=Control.MOUSE_FILTER_STOP
		target.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		target.gui_input.connect(_input.bind(i))
		var marker:Control=g.box(target,Rect2(0,0,86,86))
		marker.pivot_offset=Vector2(43,43)
		_light(marker,Rect2(-20,-20,126,126)).name="Halo"
		g.glyph(marker,"star",Rect2(15,15,56,56),g.INK)
		g.glyph(marker,"star",Rect2(19,19,48,48)).name="Star"
		target.mouse_entered.connect(marker.set_scale.bind(Vector2.ONE*1.15))
		target.mouse_exited.connect(marker.set_scale.bind(Vector2.ONE))
		markers.append(marker)
	undo=g.coin(g.canvas,"return",1330,803,_undo,84)
	reset=g.coin(g.canvas,"restart",1445,803,_reset,84)
	_update()

func _light(parent:Control,r:Rect2) -> ColorRect:
	var light=g.add_view(parent,ColorRect.new(),r)
	light.material=ShaderMaterial.new()
	light.material.shader=LIGHT
	return light

func _link(a:int,b:int) -> Vector2i:
	return Vector2i(mini(a,b),maxi(a,b))

func _available(i:int) -> bool:
	if path.is_empty(): return i==0 or i==6
	var edge=_link(path.back(),i)
	return edge in LINKS and edge not in traced

func _update():
	for i in LINKS.size():
		ribbons[i].set_shader_parameter("ink",LINKS[i] in traced)
	var complete=traced.size()==LINKS.size()
	var stuck=not complete and not path.is_empty()
	for i in markers.size():
		var next=_available(i)
		if next: stuck=false
		var current=next if path.is_empty() else path.back()==i
		var tint=GOLD if current or i in path else (Color.WHITE if next else ICE)
		var star=markers[i]
		var halo=star.get_node("Halo").material
		halo.set_shader_parameter("beacon",current)
		halo.set_shader_parameter("hue",tint)
		star.get_node("Star").self_modulate=tint
	for button in [undo,reset]:
		button.visible=not complete and not path.is_empty()
	undo.modulate=GOLD if stuck else Color.WHITE
	if stuck:
		markers[path.back()].get_node("Star").self_modulate=Color("#ff875d")

func _input(event:InputEvent,origin:int):
	# Godot captures the press on its first star. The motion remains local
	# to that control even after crossing another star or leaving the card.
	if g.busy or g.state.get("dream",false): return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		contact=origin if event.pressed else -1
		if event.pressed: _visit(origin)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		var p:Vector2=STARS[origin]+event.position-Vector2(43,43)
		for i in STARS.size():
			if p.distance_to(STARS[i])<43.:
				if contact!=i:
					contact=i
					_visit(i)
				break

func _visit(i:int):
	if not path.is_empty() and i==path.back(): return
	if not _available(i):
		g.fx("knock",-9)
		var star=markers[i]
		star.modulate=Color("#ff684f")
		star.create_tween().tween_property(star,"modulate",Color.WHITE,.38)
		return
	if not path.is_empty(): traced.append(_link(path.back(),i))
	path.append(i)
	if traced.size()==LINKS.size():
		g.state.erase("dream_path")
		g.state.dream=true
		g.save()
		g.fx("accept")
		# Illuminate the final edge too. Leaving during the dissolve is safe:
		# the reward is already saved and this tween belongs to the close-up.
		_update()
		var reward=g._photo(g.canvas,"dream_wings",PHOTO)
		reward.mouse_filter=Control.MOUSE_FILTER_STOP
		reward.modulate.a=0.
		var fade=reward.create_tween().set_trans(Tween.TRANS_SINE)
		fade.tween_property(reward,"modulate:a",1.,.72).set_delay(.18)
		fade.tween_callback(g.refresh)
		return
	g.fx("button",-8)
	_commit()

func _undo():
	if path.is_empty(): return
	path.pop_back()
	if not traced.is_empty(): traced.pop_back()
	g.fx("click")
	_commit()

func _reset():
	path.clear()
	traced.clear()
	g.fx("click")
	_commit()

func _commit():
	g.state.dream_path=path
	g.save()
	_update()
