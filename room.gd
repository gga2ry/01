extends Control
## Native paper coordinates. A clip on the jamb lets the door slide into the wall.
const W := Vector2(1664, 936)
const MOON := Vector2(235, 163)
var art := {}
var p: Dictionary
var sheet: Node2D
var clock := 0.0
var moves := {}

func _init():
	size = W
	mouse_filter = MOUSE_FILTER_IGNORE
	var doc = JSON.parse_string(FileAccess.get_file_as_string("res://art/manifest.json"))
	for bank in doc.layers:
		var stage = Node2D.new()
		add_child(stage)
		art[bank.id] = {"root": stage}
		_load_stack(bank.layers, stage, art[bank.id])

		var lock = Sprite2D.new()
		lock.texture = preload("res://icons/keyhole.svg")
		lock.position = Vector2(106,39)
		lock.scale = Vector2.ONE * 0.18
		lock.self_modulate = Color("#291626")
		art[bank.id].drawer.add_child(lock)

func _clip(stage: Node, r: Rect2) -> Node2D:
	var gate = Control.new()
	gate.mouse_filter = MOUSE_FILTER_IGNORE
	gate.position = r.position
	gate.size = r.size
	gate.clip_contents = true
	stage.add_child(gate)
	var inner = Node2D.new()
	gate.add_child(inner)
	return inner

func _load_stack(stack: Array, parent: Node, store: Dictionary, origin := Vector2.ZERO):
	for part in stack:
		if part.has("layers"):
			var tag = part.id.get_slice("_",1)
			if tag == "12" or tag == "08a":
				var rect = Rect2(1130,67,342,720) if tag == "12" else Rect2(868,627,212,56)
				var carrier = _clip(parent,rect)
				store["door" if tag=="12" else "drawer"] = carrier
				_load_stack(part.layers,carrier,store,rect.position)
			else:
				_load_stack(part.layers,parent,store,origin)
			continue
		var s = Sprite2D.new()
		var code = part.id.get_slice("_",1).get_slice("-",0)
		s.texture = load("res://art/"+part.path)
		s.name = part.name
		var pivot = Vector2(part.x,part.y)+s.texture.get_size()/2.0
		if part.has("anchor"):
			pivot = Vector2(part.anchor[0],part.anchor[1])
		s.position = pivot-origin
		s.centered = false
		s.offset = Vector2(part.x,part.y)-pivot
		s.set_meta("home",s.position)
		parent.add_child(s)
		store[code] = s

func apply(data: Dictionary):
	for anim in moves.values():
		if anim.is_valid(): anim.kill()
	moves.clear()
	p = data
	for key in art:
		var st = art[key]
		st.root.modulate = Color.WHITE
		for i in 6:
			st[str(53+i)].self_modulate=Color.WHITE
		st.root.visible = (key=="Moon") == p.dark
		for code in ["36","37"]:
			st[code].visible = not p.paper
		st["27"].visible = not p.letter
		st.drawer.position.y = 55.0 if p.drawer else 0.0
		st.door.position.x = -345.0 if p.opened else 0.0
		for code in ["14","15","16","17"]:
			st[code].position = st[code].get_meta("home")
			if p.curtain:
				st[code].position.x += -131 if code in ["14","15"] else 45
	sheet = art["Moon" if p.dark else "Amber"].root

func _glide(who: Node, prop: String, target, duration: float):
	if moves.has(who) and moves[who].is_valid():
		moves[who].kill()
	var tween = create_tween().set_trans(Tween.TRANS_SINE)
	moves[who] = tween
	tween.tween_property(who,prop,target,duration)

func slide(what: String, opened: bool):
	for st in art.values():
		match what:
			"door": _glide(st.door,"position:x",-345.0 if opened else 0.0,0.94)
			"drawer": _glide(st.drawer,"position:y",55.0 if opened else 0.0,0.47)
			"curtain":
				for id in ["14","15","16","17"]:
					var s = st[id]
					var dx = -131 if id in ["14","15"] else 45
					_glide(s,"position:x",s.get_meta("home").x+(dx if opened else 0),0.52)

func light():
	for key in art:
		art[key].root.visible = (key=="Moon") == p.dark
	art["Moon" if p.dark else "Amber"].root.modulate = Color(0.71,0.72,0.85)
	sheet = art["Moon" if p.dark else "Amber"].root
	_glide(sheet,"modulate", Color.WHITE,0.36)

func react(id: String):
	var st = art["Moon" if p.dark else "Amber"]
	for code in {"coat":["62"],"book":["36","37"],"letter":["27"],"tea":["41","42","63"],
			"lamp":["32"],"case":["21"],"frame":["24","25"],"bed":["18"],"handle":["47"]}.get(id,[]):
		var s: Sprite2D = st[code]
		if moves.has(s) and moves[s].is_valid():
			moves[s].kill()
		var t = create_tween().set_trans(Tween.TRANS_SINE)
		moves[s] = t
		var src: Vector2 = s.get_meta("home")
		match id:
			"coat","frame":
				t.tween_property(s,"rotation",0.056 if id=="coat" else -0.064,0.21)
				t.tween_property(s,"rotation",-0.023 if id=="coat" else 0.024,0.36)
				t.tween_property(s,"rotation",0.0,0.46)
			"book","letter":
				t.tween_property(s,"position",src+(Vector2(-22,24) if id=="book" else Vector2(3,15)),0.22)
				t.tween_property(s,"modulate:a",0.0,0.12)
				t.tween_callback(func():
					s.visible = false
					s.position = src
					s.modulate.a = 1.0)
			_:
				var offset = {"lamp":Vector2(0,12),"tea":Vector2(1,-24),"bed":Vector2(1,-15),"case":Vector2(-2,-6),"handle":Vector2(-5,0)}[id]
				t.tween_property(s,"position",src+offset,0.19)
				if id=="tea": t.tween_interval(0.74)
				t.tween_property(s,"position",src,0.29)
	if id in ["book","letter"]:
		for id2 in (["36","37"] if id=="book" else ["27"]):
			art["Amber" if p.dark else "Moon"][id2].visible=false

func camera(magnify: float, where: Vector2, duration:=0.4):
	if moves.has(self) and moves[self].is_valid():
		moves[self].kill()
	var t=create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	moves[self]=t
	t.tween_property(self,"position",where,duration)
	t.tween_property(self,"scale",Vector2.ONE*magnify,duration)

func _process(delta):
	if p.is_empty(): return
	clock+=delta
	var st = art["Moon" if p.dark else "Amber"]
	var vapor = st["63"]
	vapor.rotation = 0.105*sin(2.2*clock)
	vapor.scale.y = 0.93 + 0.13*sin(2.0*clock)
	vapor.modulate.a = 0.76+0.22*sin(2.0*clock-1.5)
	st["15"].rotation = 0.024*sin(1.55*clock)
	st["17"].rotation = 0.035*sin(1.55*clock-0.7)
	st["06a"].modulate.a = 0.86+0.14*sin(2.2*clock)
	st["03"].modulate.a = 0.76+0.23*sin(1.18*clock)
	st["07"].position.x = st["07"].get_meta("home").x-4.0+4.0*cos(clock*0.40)
	st["32"].rotation = 0.036*sin(1.65*clock+0.2)
	if p.accepted:
		for i in 6:
			st[str(53+i)].self_modulate=Color(1.0,1.55,1.32)
