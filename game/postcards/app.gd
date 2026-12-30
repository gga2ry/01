extends "stationery.gd"

const Artwork := preload("artwork.gd")
const Sound := preload("res://game/sound.gd")
const SIZE := Vector2(1122,1402)
const FLOWERS := Vector2(76,931)
const Story := preload("story.gd")
const Act := Story.Action
var story := Story.new()
var reward := 0
var reward_since := 0.
var reward_alpha := 1.
var flight_zoom := 1.
var flight_pan := ZERO

var picture := Artwork.new()
var crop := Control.new()
var sound := Sound.new()
var book := ConfigFile.new()
var save_path := "user://postcards.cfg"
var found := 0
var stamped := false
var butterflies := false
var reading := false
var immersive := false
var hint := -1
var hint_end := 0.
var note := ""
var note_time := -20.
var zoom := 1.
var pan := ZERO
var aperture := Rect2()
var down := ZERO
var dragged := false
var contacts := {}
var tween: Tween

func _ready() -> void:
	get_tree().auto_accept_quit = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_restore()
	base.show_behind_parent = true
	base.draw.connect(_backdrop)
	add_child(base)
	crop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crop.show_behind_parent = true
	add_child(crop)
	picture.story = story
	picture.select(deck,deck==0 and butterflies)
	crop.add_child(picture)
	add_child(sound)
	get_viewport().size_changed.connect(_resize)
	_resize()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		sound.toggle(true)
		await get_tree().create_timer(.14).timeout
		get_tree().quit()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and is_inside_tree():
		contacts.clear()
		pressed = ""
		if slide!=0 and not _moving():
			slide = 0
			_layout()

func _restore() -> void:
	if book.load(save_path)!=OK: return
	story.restore(book)
	cards = story.collection()
	# Old gallery indices or stamps cannot grant the new hidden postcards.
	var saved := int(book.get_value("post","index",0))
	deck = saved if saved in cards else 0
	found = int(book.get_value("post","card0",0)) & 7
	stamped = bool(int(book.get_value("post","stamps",0)) & 1) or found==7
	butterflies = bool(int(book.get_value("post","secrets",0)) & 1)
	sound.muted = bool(book.get_value("post","quiet",false))
	sky = SKY[deck]

func _save() -> void:
	story.save(book)
	book.set_value("post","index",deck)
	book.set_value("post","quiet",sound.muted)
	book.set_value("post","card0",found)
	book.set_value("post","stamps",(int(book.get_value("post","stamps",0)) & 6) | int(stamped))
	book.set_value("post","secrets",(int(book.get_value("post","secrets",0)) & 6) | int(butterflies))
	if book.save(save_path)!=OK: push_warning("Cannot save this postcard on this device.")

func _resize() -> void:
	var pixels := get_viewport_rect().size.max(Vector2.ONE)
	var wide := pixels.aspect()>1.22
	ink_scale = minf(pixels.x/414.,pixels.y/(640. if wide else 780.))
	scale = Vector2.ONE*ink_scale
	bounds = pixels/ink_scale
	center = bounds*.5
	spacing = minf(bounds.y,900.)
	side_tray = wide
	zoom = 1.
	pan = ZERO
	contacts.clear()
	pressed = ""
	_layout()

func _layout() -> void:
	var k := open_amount
	card_width = minf(bounds.x*.615,spacing*.385)
	var home := Vector2(card_width,card_width*SIZE.y/SIZE.x)
	var hp := center+Vector2(slide,-9. if side_tray else -4.)
	var frame := _box(hp,home+Vector2(24,58))
	var top := 15. if side_tray else 84.
	var bottom := 15. if side_tray else (84. if deck!=0 else 127.)
	var side := 127. if side_tray else 13.
	var space := Rect2(side,top,bounds.x-2.*side,bounds.y-top-bottom)
	space = _blend(space,Rect2(ZERO,bounds),fold)
	var fit := SIZE*minf(space.size.x/SIZE.x,space.size.y/SIZE.y)
	var mat_size := fit+Vector2.ONE*12.*(1.-fold)
	mat = _blend(frame,_box(space.get_center(),mat_size),k)
	tilt = (-.036+clampf(slide*.00045,-.26,.26))*(1.-k)
	var area := _box(hp+Vector2(0,-17).rotated(tilt),home)
	aperture = _box(space.get_center(),fit)
	var max_pan := fit*(zoom-1.)*.5
	pan = pan.clamp(-max_pan,max_pan)
	sheet = _blend(area,_box(aperture.get_center()+pan,fit*zoom),k)
	crop.clip_contents = zoom>1. and k>=.999
	crop.position = aperture.position if crop.clip_contents else ZERO
	crop.size = aperture.size if crop.clip_contents else bounds
	picture.scale = sheet.size/SIZE
	picture.rotation = tilt
	picture.position = sheet.get_center()-crop.position-(sheet.size*.5).rotated(tilt)
	base.queue_redraw()
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	if story.action!=Act.NONE:
		var last_action := story.action
		var previous := story.age
		var card := story.tick(delta)
		_follow(last_action,previous)
		if card!=0:
			reward = card
			reward_since = elapsed
			reward_alpha = 1.
			picture.set_running(false)
			sound.fx("finish")
			note = ""
	if elapsed>=hint_end and hint>=0:
		hint = -1
		queue_redraw()
	if reward!=0 or (reading and (hint>=0 or elapsed-note_time<1.85)): queue_redraw()

func _draw() -> void:
	zones.clear()
	if reward!=0:
		var from := Vector2(486,1160) if reward==1 else Story.CLAM_AT
		_special(Artwork.PICTURES[reward],reward,sheet.position+from*sheet.size/SIZE,elapsed-reward_since,reward_alpha)
	elif open_amount<.03:
		_gallery(sound.muted,deck==0 and stamped,deck==0 and found>0 and found<7)
	elif open_amount>.97:
		_play_controls(found,found==7,hint,hint_end-elapsed,note,elapsed-note_time)

func _motion() -> Tween:
	if tween and tween.is_valid(): tween.kill()
	tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return tween

func _moving() -> bool:
	return story.action!=Act.NONE or (tween!=null and tween.is_running())

func _step(direction: int) -> void:
	var next := cards[posmod(cards.find(deck)+direction,cards.size())]
	_shift(next,direction)

func _shift(next: int, direction: int) -> void:
	if _moving() or reading or next==deck or next not in cards: return
	var travel := (bounds.x+mat.size.length())*.5
	sound.fx("paper")
	var t := _motion()
	var old := sky
	t.tween_method(func(x:float):
		slide = x
		sky = old.lerp(SKY[next],.5*absf(x)/travel)
		_layout(),slide,-travel*direction,.17).set_ease(Tween.EASE_IN)
	t.tween_callback(func():
		deck = next
		picture.select(deck,deck==0 and butterflies)
		_save())
	t.tween_method(func(x:float):
		slide = x
		sky = SKY[next].lerp(old,.5*absf(x)/travel)
		_layout(),travel*direction,0.,.24)

func _read(value: bool) -> void:
	if reading==value or _moving(): return
	sound.fx("paper")
	reading = value
	picture.playing = reading and deck==0
	immersive = false
	fold = 0.
	pan = ZERO
	zoom = 1.
	note = ""
	hint = -1
	hover = ""
	_motion().tween_method(func(x:float):
		open_amount = x
		_layout(),open_amount,float(value),.34).set_ease(Tween.EASE_IN_OUT)

func _toggle_fold() -> void:
	if not reading or _moving(): return
	immersive = not immersive
	zoom = 1.
	pan = ZERO
	hint = -1
	note = ""
	sound.fx("paper",-5)
	_motion().tween_method(func(x:float):
		fold = x
		_layout(),fold,float(immersive),.24)

func _show_note(message: String) -> void:
	note = message
	note_time = elapsed
	queue_redraw()

func _reveal(slot: int) -> void:
	if deck!=0 or not reading or immersive or slot<0: return
	if found & (1<<slot):
		_show_note(TARGETS.label(slot))
		return
	if found==7: return
	hint = slot
	hint_end = elapsed+2.4
	pan = ZERO
	zoom = 1.
	_layout()
	note = ""
	sound.fx("hint")

func _hit(p: Vector2) -> void:
	if immersive:
		_toggle_fold()
		return
	if deck!=0 or not aperture.has_point(p): return
	var spot := (p-sheet.position)*SIZE/sheet.size
	var radius := clampf(14.*SIZE.x/sheet.size.x,10.,51.)
	if found==7 and not butterflies and spot.distance_to(FLOWERS)<120.:
		butterflies = true
		picture.reveal_secret()
		sound.fx("leaves")
		_save()
		return
	var slot := TARGETS.hit(spot,radius)
	var action := story.tap(spot,slot,radius,picture.time)
	# The skater and cat count for the normal search even when they act.
	if action!=Act.NONE:
		_start_action(action)
		if action==Act.RETURN: return
	if slot<0: return
	var bit := 1<<slot
	if action==Act.NONE: picture.react(TARGETS.point(slot))
	if found&bit:
		if action==Act.NONE: sound.fx("tap",-6)
		return
	hint = -1
	found |= bit
	if found==7:
		stamped = true
		sound.fx("finish")
		_show_note("모두 찾았어요!")
	elif action==Act.NONE:
		sound.fx("stamp")
		_show_note(TARGETS.label(slot))
	_save()

func _activate(id: String,p: Vector2) -> void:
	if _moving(): return
	if reward!=0:
		if id in ["keep","keepsake"]: _keep()
		return
	match id:
		"prev": _step(-1)
		"next": _step(1)
		"open","picture": _read(true)
		"back": _read(false)
		"sound":
			sound.toggle(not sound.muted)
			sound.fx("tap")
			_save()
		"fold": _toggle_fold()
		"hint":
			for j in 3:
				if not (found & (1<<j)):
					_reveal(j)
					break
		"reset":
			found = 0
			zoom = 1.
			pan = ZERO
			sound.fx("paper")
			_layout()
			_save()
			_show_note("다시 찾아볼까요?")
		_:
			if id.begins_with("dot"):
				var idx := int(id.right(1))
				_shift(idx,signi(idx-deck))
			elif id.begins_with("slot"): _reveal(int(id.right(1)))
			elif reading: _hit(p)
	queue_redraw()

func _magnify(anchor: Vector2, factor: float) -> void:
	if reward!=0 or not reading or _moving() or not aperture.has_point(anchor): return
	var now := clampf(zoom*factor,1.,4.)
	if now<1.02: now = 1.
	var offset := anchor-aperture.get_center()
	pan = offset-(offset-pan)*(now/zoom)
	zoom = now
	hint = -1
	_layout()

func _touch(id:int, p:Vector2, on:bool) -> void:
	if on:
		sound.begin()
		if _moving(): return
		contacts[id]=p
		if contacts.size()==1:
			pressed = _name_at(p)
			down = p
			dragged = false
		else:
			dragged = true
			pressed = ""
	elif contacts.has(id):
		contacts.erase(id)
		if not contacts.is_empty(): return
		var key := pressed
		pressed = ""
		if not reading and cards.size()>1 and absf(p.x-down.x)>42. and absf(p.x-down.x)>absf(p.y-down.y):
			_step(-1 if p.x>down.x else 1)
		elif not reading and slide!=0:
			_motion().tween_method(func(x:float):
				slide = x
				_layout(),slide,0.,.14)
		elif not dragged and down.distance_to(p)<16 and key==_name_at(p):
			_activate(key,p)
	queue_redraw()

func _drag(id:int, p:Vector2) -> void:
	if not contacts.has(id):
		if id<0:
			var item := _name_at(p)
			if item!=hover:
				hover = item
				Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if item!="" else Input.CURSOR_ARROW)
				queue_redraw()
		return
	var old: Vector2 = contacts[id]
	contacts[id] = p
	if contacts.size()>1:
		if reading:
			for other in contacts:
				if id==other: continue
				var loc: Vector2 = contacts[other]
				_magnify((loc+p)*.5,p.distance_to(loc)/maxf(old.distance_to(loc),1.))
				break
		return
	if down.distance_to(p)>9.: dragged=true
	if not dragged or reward!=0: return
	pressed = ""
	if reading:
		pan += p-old
	elif cards.size()>1:
		slide = clampf((p.x-down.x)*.65,-.56*bounds.x,.56*bounds.x)
	_layout()

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var at := to_local(e.position)
		if e.button_index==MOUSE_BUTTON_LEFT:
			_touch(-1,at,e.pressed)
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_magnify(at,1.22 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.22)
	elif e is InputEventMouseMotion: _drag(-1,to_local(e.position))
	elif e is InputEventScreenTouch:
		if e.canceled:
			contacts.clear()
			dragged = true
			pressed = ""
			slide = 0.
			_layout()
		else: _touch(e.index,to_local(e.position),e.pressed)
	elif e is InputEventScreenDrag: _drag(e.index,to_local(e.position))
	elif e is InputEventMagnifyGesture: _magnify(to_local(e.position),e.factor)
	elif e is InputEventKey and e.pressed and not e.echo and not _moving():
		sound.begin()
		if reward!=0:
			if e.keycode in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE]: _keep()
			return
		match e.keycode:
			KEY_RIGHT: _step(1)
			KEY_LEFT: _step(-1)
			KEY_ENTER,KEY_SPACE: _read(true)
			KEY_ESCAPE,KEY_BACKSPACE:
				if immersive: _toggle_fold()
				else: _read(false)
			KEY_M: _activate("sound",ZERO)
			KEY_H:
				if deck==0 and reading and not immersive: _activate("hint",ZERO)
			KEY_V: _toggle_fold()
			KEY_F11:
				var win := get_window()
				win.mode = Window.MODE_FULLSCREEN if win.mode==Window.MODE_WINDOWED else Window.MODE_WINDOWED

func _blend(a: Rect2,b: Rect2,k: float) -> Rect2:
	return Rect2(a.position.lerp(b.position,k),a.size.lerp(b.size,k))

func _start_action(action: int) -> void:
	hint = -1
	hover = ""
	flight_zoom = zoom
	flight_pan = pan
	match action:
		Act.READ:
			sound.fx("paper")
			_show_note("빵을 훔친 건 누구지?")
		Act.CAUGHT:
			sound.fx("bun")
			_show_note("딱 걸렸네!")
		Act.SPILL:
			sound.fx("bun")
			_show_note("앗, 내 진주!")
		Act.SWAT:
			sound.fx("tap")
			_show_note("툭!")
		Act.RETURN:
			sound.fx("hint")
			_show_note("다시 조개 품으로")
	cards = story.collection()
	_save()

# All framing stays in illustration coordinates, including when a clue was
# tapped from a manually enlarged view. Do not move the character hitboxes.
func _aim(point: Vector2, factor: float, weight: float) -> void:
	zoom = lerpf(flight_zoom,factor,weight)
	var target := (.5*SIZE-point)*aperture.size*factor/SIZE
	pan = flight_pan.lerp(target,weight)
	_layout()

func _follow(action: int, previous: float) -> void:
	var t := story.age
	match action:
		Act.READ:
			var focal := smoothstep(0.,.47,t)-smoothstep(1.98,2.65,t)
			_aim(Story.PAPER_AT,1.+2.18*focal,smoothstep(0.,.47,t))
		Act.CAUGHT:
			var glide := smoothstep(1.55,2.41,t)
			var factor := 2.32+glide*.89-1.03*sin(PI*glide)
			var pos := Vector2(645,400).lerp(Story.PAPER_AT,glide)
			_aim(pos,factor,smoothstep(0.,.32,t))
			if previous<.99 and t>=.99: sound.fx("tap",-4)
			if previous<Story.TURN_AT and t>=Story.TURN_AT: sound.fx("paper")
		Act.SPILL:
			var route := smoothstep(.26,1.78,t)
			_aim(Vector2(735,1160).lerp(Vector2(378,1248),route),1.95,smoothstep(0.,.46,t))
		Act.SWAT:
			_aim(Vector2(535,1190),1.78,smoothstep(0.,.78,t))
		Act.RETURN:
			_aim(Vector2(742,1169),2.82,smoothstep(0.,.94,t))
			if previous<.75 and t>=.75: sound.fx("paper")

func _keep() -> void:
	if elapsed-reward_since<.73 or _moving(): return
	sound.fx("stamp")
	flight_zoom = zoom
	flight_pan = pan
	_motion().tween_method(func(x:float):
		reward_alpha = 1.-x
		_aim(SIZE*.5,1.,x),0.,1.,.42).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func():
		reward = 0
		hover = ""
		picture.set_running(true)
		queue_redraw())
