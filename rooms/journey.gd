extends "res://rooms/gallery.gd"
## The world and its hit areas share a camera. Detail panels and inventory
## always stay in viewport coordinates.
const LIGHT = preload("res://rooms/exposure.gdshader")
const EXIT_LIGHT = preload("res://rooms/exit_light.gdshader")
# Handle endpoints and the door seam's x coordinates 200 px above and below
# its centre, measured on each 1672 × 941 painting.
const HARDWARE = {
	"A":[Vector4(412,420,412,518),Vector2(462,462)],
	"B":[Vector4(1412,505,1459,505),Vector2(1393,1394)],
	"C":[Vector4(1588,509,1640,511),Vector2(1639,1643)],
	"D":[Vector4(1511,411,1508,442),Vector2(1480,1482)],
	"E":[Vector4(1454,442,1553,442),Vector2(1443,1443)],
	"F":[Vector4(1582,464,1582,507),Vector2(1572,1574)]
}
const Items = preload("res://rooms/items.gd")
const COAST = preload("res://rooms/coast.gd")
const THEATRE = preload("res://rooms/theatre.gd")
const CINEMA = preload("res://rooms/cinema.gd")
const SUMMER = preload("res://rooms/summer.gd")
const BAG = Vector2(86,845)
const BAG_START = Vector2(249,840)
const ROOMS={"A":COAST,"B":COAST,"C":THEATRE,"D":THEATRE,"E":SUMMER,"F":SUMMER,"G":CINEMA}
var room := ""
var world: Control
var exposure: ShaderMaterial
var exit_light: ShaderMaterial
var camera_move: Tween
var lighting: Dictionary = {}
var phase := ""
var puzzle
var state: Dictionary = {}
var inventory: Array = []
var sel := ""
var expanded := false
var detail := ""
var overlay := ""
var busy := false
var canvas: Control
var pocket: Control
var selected_tile: Control
var zoom_letter: String
var zoom_region: Rect2
var voices: Array[AudioStreamPlayer] = []
var voice := 0

func _ready():
	var status = journal.load(SAVE)
	if status not in [OK, ERR_FILE_NOT_FOUND]:
		push_warning("Cannot load stage progress.")
	for i in 5:
		var channel = AudioStreamPlayer.new()
		add_child(channel)
		voices.append(channel)
	AudioServer.set_bus_mute(0,not preferences.sound)
	chosen.connect(start)
	gallery()

func fx(id: String, db := -4.0):
	if not preferences.sound: return
	var channel = voices[voice]
	voice = (voice+1) % voices.size()
	channel.stream = load("res://audio/"+id+".wav")
	channel.volume_db = db
	channel.play()

func _input(e):
	if busy:
		if e is InputEventMouse or e is InputEventKey or e is InputEventScreenTouch:
			get_viewport().set_input_as_handled()
		return
	if room=="G" and puzzle.view.input(e):
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		_cancel()
		get_viewport().set_input_as_handled()
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE: _cancel()
			KEY_M: _sound()
			KEY_F11: _fullscreen()

func _sound():
	preferences.sound = not preferences.sound
	AudioServer.set_bus_mute(0,not preferences.sound)
	# Retain the cabin's existing volume setting without creating an unfinished cabin save.
	preferences.commit()
	fx("click")
	if overlay=="menu": refresh()

func _fullscreen():
	var full = DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)

# After the premiere the square remains explorable for the hidden postcard.
func exploring() -> bool:
	return phase=="play" or (room=="G" and phase=="done")

func _cancel():
	if not room: return
	if overlay:
		overlay = ""
		refresh()
	elif not exploring():
		_home()
	elif sel or expanded:
		_deselect()
	elif detail:
		open("")
	elif room=="G" and puzzle.cut.field.armed:
		puzzle.cut.board(3)
	else:
		_menu()

func _menu():
	overlay = "menu"
	fx("click")
	refresh()

func _confirm():
	overlay = "confirm"
	refresh()

func _restart():
	start(room,true)

func _home():
	save()
	phase = ""
	room = ""
	overlay = ""
	puzzle = null
	fx("paper")
	gallery()

func save():
	if room.is_empty(): return
	journal.set_value(room,"progress",{"phase":phase,
		"state":state.duplicate(true), "inventory":inventory.duplicate()})
	if journal.save(SAVE)!=OK: push_warning("Cannot save stage progress.")

func start(id:String, reset:=false):
	if not ROOMS.has(id): return
	room = id
	var progress: Dictionary = {} if reset else journal.get_value(id,"progress",{})
	phase = progress.get("phase","play")
	inventory = progress.get("inventory",[]).duplicate()
	state = progress.get("state",{}).duplicate(true)
	sel = ""
	expanded = false
	detail = ""
	overlay = ""
	lighting = {}
	exit_light = null
	puzzle = ROOMS[room].new(self)
	fx("paper")
	refresh()
	appear(page,0,.24)

func win(reveal:=""):
	if phase!="play": return
	phase = "done"
	detail = reveal
	sel = ""
	expanded = false
	fx("accept")
	refresh()
	appear(page,0,.55)

func open(id: String):
	detail = id
	expanded = false
	refresh()
	if detail: appear(canvas,6,.13)

func zoom(letter:String, region:Rect2):
	zoom_letter = letter
	zoom_region = region
	fx("paper",-8)
	open("zoom")

func crop(letter: String, source: Rect2, dest: Rect2) -> TextureRect:
	var atlas = AtlasTexture.new()
	atlas.atlas = texture(letter)
	atlas.region = source
	atlas.filter_clip = true
	return picture(canvas,atlas,dest)

# Preserve the printed silhouette on isolated props and close-ups.
func cutout(letter:String,points:Array,origin:Vector2,dest:Vector2,factor:float):
	var art=Polygon2D.new()
	var shape=PackedVector2Array()
	for i in range(0,points.size(),2):
		shape.append(Vector2(points[i],points[i+1]))
	art.texture=texture(letter)
	art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.polygon=shape
	art.uv=shape
	art.position=dest-origin*factor
	art.scale=Vector2.ONE*factor
	art.antialiased=true
	canvas.add_child(art)
	return art

func item(id: String, dest: Rect2) -> Control:
	return Items.place(self,canvas,id,dest)

func pickup(id:String,item_id:String,dest:Rect2) -> TextureRect:
	var art = Items.place(self,canvas,item_id,dest)
	if exploring():
		var fit=art.texture.get_size()
		fit*=minf(dest.size.x/fit.x,dest.size.y/fit.y)
		var hit=spot(id,Rect2(dest.get_center()-fit*.5,fit),"take")
		hit.mask=Items.mask_for(room,item_id,art.texture)
	return art

func cinema_effects() -> bool:
	return room=="G"

func cursor_item() -> String:
	return sel if room and exploring() and not busy and not overlay and detail!="zoom" else ""

func spot(id: String, r: Rect2, kind:="action"):
	if not exploring(): return null
	return hotspot(canvas,r,_act.bind(id),id,kind)

func shape(id: String, points:Array, kind:="action"):
	if not exploring(): return null
	return shaped(canvas,points,_act.bind(id),id,kind)

func _act(id: String):
	if busy or overlay or not exploring(): return
	if expanded: _toggle()
	await puzzle.act(id)
	if not busy: save()

func _empty():
	if expanded: _toggle()

func refresh():
	_new_page()
	if exploring():
		hotspot(page,FULL,_empty,"","default")
		_paint_world(page)
		if detail:
			_show_detail()
		else:
			coin(page,"menu",75,100 if room=="G" else 71,_menu,90)
		if room=="G":
			puzzle.view.mount()
			if puzzle.show_bag(): _bag()
		elif detail not in ["zoom","clock","cycle","change","pole","rinse","ropes","proof","wings","collection","cabinet"]: _bag()
	else:
		_end_page()
	if overlay: _overlay()
	save()

func _paint_world(frame:Control):
	var restoring=lighting.is_empty()
	if camera_move and camera_move.is_valid(): camera_move.kill()
	world=box(frame,FULL)
	canvas=world
	var scene=_photo(world,room,FULL)
	if room=="G":
		puzzle.town(scene)
		return
	exposure=ShaderMaterial.new()
	exposure.shader=LIGHT
	puzzle.paint()
	var light=add_view(world,ColorRect.new(),FULL)
	light.name="Illumination"
	light.material=exposure
	# Use the same gate as the exit cursor. No separate puzzle flags or
	# save data, and no glint on the completed room's postcard.
	for target in world.get_children():
		if target is Target and target.kind=="travel":
			_light_exit(restoring)
			break

func _light_exit(restoring:bool):
	var handle:Vector4=HARDWARE[room][0]
	if not exit_light:
		exit_light=ShaderMaterial.new()
		exit_light.shader=EXIT_LIGHT
		exit_light.set_shader_parameter("handle",handle)
		exit_light.set_shader_parameter("jamb",HARDWARE[room][1])
		# Keep the animation across page rebuilds, including closing an
		# inspection panel immediately after retrieving a key.
		exit_light.set_shader_parameter("progress",1. if restoring else 0.)
		if not restoring:
			create_tween().tween_property(exit_light,"shader_parameter/progress",1.,1.06)
	var middle=Vector2(handle.x+handle.z,handle.y+handle.w)*.5
	var art_size=texture(room).get_size()
	var rect=Rect2(middle-Vector2(176,202),Vector2(352,404)).intersection(Rect2(Vector2.ZERO,art_size))
	var patch=crop(room,rect,Rect2(rect.position*FULL.size/art_size,rect.size*FULL.size/art_size))
	patch.name="ExitLight"
	patch.material=exit_light

func look(center:Vector2, magnification:float, tint:Color, light:Vector2, glow:Color, radius:float):
	var z=maxf(1.,magnification)
	var pos=(FULL.size*.5-center*z).clamp(FULL.size*(1.-z),Vector2.ZERO)
	var target={"pos":pos,"z":z,"tint":tint,"light":light,"glow":glow,"radius":radius}
	if lighting.is_empty() or target==lighting or phase!="play":
		_shot(1.,target,target)
		return
	camera_move=world.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_shot(0.,lighting,target)
	camera_move.tween_method(_shot.bind(lighting,target),0.,1.,.62)

func _shot(t:float,old:Dictionary,target:Dictionary):
	var current={}
	for k in target:
		current[k]=lerp(old[k],target[k],t) if t<1. else target[k]
	lighting=current
	world.position=current.pos
	world.scale=Vector2.ONE*current.z
	exposure.set_shader_parameter("ambient",Vector3(current.tint.r,current.tint.g,current.tint.b))
	exposure.set_shader_parameter("key_color",Vector3(current.glow.r,current.glow.g,current.glow.b))
	exposure.set_shader_parameter("lamp",current.light)
	exposure.set_shader_parameter("radius",current.radius)

func rect_on_screen(r:Rect2) -> Rect2:
	return canvas.get_global_transform_with_canvas()*r

func _show_detail():
	slab(page,FULL,Color("#0b0d15c5"))
	hotspot(page,FULL,open.bind(""),"","default")
	canvas = box(page,FULL)
	if detail=="zoom":
		var fit = zoom_region.size * minf(2.0,minf(1190/zoom_region.size.x,730/zoom_region.size.y))
		crop(zoom_letter,zoom_region,Rect2((FULL.size-fit)/2,fit))
	else:
		puzzle.detail(detail)
	coin(page,"close",1588,74,open.bind(""),90)

func _end_page():
	slab(page,FULL,PAPER)
	var card = slab(page,Rect2(240,46,1184,700),MILK,INVISIBLE,2,6)
	var frame = box(card,Rect2(16,16,W,H))
	frame.scale = Vector2.ONE*(1152.0/W)
	frame.clip_contents = true
	_paint_world(frame)
	var medallion = slab(card,Rect2(549,636,86,86),ACCENT,MILK,43)
	glyph(medallion,"check",Rect2(18,18,50,50),MILK)
	coin(page,"stages",763,833,_home,100)
	coin(page,"restart",901,833,_confirm,100)

func _overlay():
	slab(page,FULL,Color("#11101abf"))
	hotspot(page,FULL,_cancel,"","default")
	coin(page,"close",1588,74,_cancel,90)
	if overlay=="menu":
		coin(page,"stages",622,468,_home,110,true)
		coin(page,"sound" if preferences.sound else "mute",762,468,_sound,110)
		coin(page,"fullscreen",902,468,_fullscreen,110)
		coin(page,"restart",1042,468,_confirm,110)
	elif overlay=="confirm":
		glyph(page,"restart",Rect2(775,250,114,114))
		txt(page,NAMES[room]+"  /  처음부터",Rect2(290,393,1084,60),30)
		coin(page,"close",748,558,_cancel,120)
		coin(page,"check",916,558,_restart,120,true)
	elif overlay=="inspect":
		Items.place(self,page,sel,Rect2(477,152,710,632))

func has_item(id:String) -> bool:
	return inventory.has(id)

func _toggle():
	expanded = not expanded
	fx("cloth")
	_bag()
	if expanded: appear(pocket,8,.1)

func _deselect():
	sel = ""
	expanded = false
	_bag()

func _inspect():
	overlay = "inspect"
	refresh()

func _choose(id:String):
	if busy: return
	if sel and sel != id:
		var product = puzzle.combine(sel,id)
		if product:
			await _join(sel,id,product)
			return
	sel = "" if sel==id else id
	expanded = false
	fx("click")
	_bag()

func _bag():
	if is_instance_valid(pocket):
		pocket.hide()
		pocket.queue_free()
	pocket = box(page,FULL)
	selected_tile = null
	if sel not in inventory: sel = ""
	var bag = bag_button(pocket,_toggle,inventory.size(),expanded,not expanded and not sel.is_empty())
	if not expanded:
		if sel: selected_tile = Items.place(self,bag,sel,Rect2(7,9,92,85))
		return
	var count = maxi(3,inventory.size())
	var tray = slab(pocket,Rect2(155,759,158*count+28,162),Color("#161820f2"),INVISIBLE,26,4)
	tray.mouse_filter=MOUSE_FILTER_STOP
	for i in count:
		var r = Rect2(BAG_START+Vector2(i*158-72,-67),Vector2(144,134))
		var id = inventory[i] if i<inventory.size() else ""
		var on = id and id==sel
		var tile = slab(pocket,r,Color("#75533a") if on else Color("#34333a"),CREAM if on else INVISIBLE,18)
		if not id: continue
		Items.place(self,tile,id,Rect2(9,10,126,114))
		var b = hotspot(pocket,r,_choose.bind(id),id)
		_accent(b,tile)
		if on:
			selected_tile = tile
			coin(pocket,"inspect",r.get_center().x,717,_inspect,80)

func no():
	fx("knock")
	if not is_instance_valid(selected_tile): return
	var tile = selected_tile
	if tile.has_meta("shaking"): return
	tile.set_meta("shaking",true)
	var start_x = tile.position.x
	var t = tile.create_tween()
	for x in [-7,6,-3,0]: t.tween_property(tile,"position:x",start_x+x,.05)
	t.tween_callback(tile.remove_meta.bind("shaking"))

func _prop_at(id:String, center:Vector2) -> Control:
	var art = Items.place(self,page,id,Rect2(center-Vector2(88,73),Vector2(176,146)))
	art.pivot_offset=art.size/2
	return art

# A multi-item tray accepts its next click while the first item flies to
# the bag. Its live slots and inventory are redrawn before the decoration.
func give(id:String, origin:Vector2, from_tray:=false):
	if has_item(id): return
	var start=canvas.get_global_transform_with_canvas()*origin
	busy = not from_tray
	inventory.append(id)
	sel = ""
	expanded = false
	if from_tray: refresh()
	else: save()
	fx("key" if id in ["key","door_key","coin"] else "cloth")
	var art = _prop_at(id,start)
	var t = art.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(art,"position:y",art.position.y-56,.14)
	t.tween_property(art,"position",BAG-art.pivot_offset,.34)
	t.parallel().tween_property(art,"scale",Vector2.ONE*.28,.34)
	if from_tray:
		t.tween_callback(art.queue_free)
		return
	await t.finished
	busy = false
	refresh()

func take(id:String):
	inventory.erase(id)
	if sel==id: sel=""

func use_item(target:Vector2):
	if not sel: return
	busy = true
	var id = sel
	var start = selected_tile.get_global_rect().get_center() if is_instance_valid(selected_tile) else BAG
	var art = _prop_at(id,start)
	if is_instance_valid(selected_tile): selected_tile.hide()
	var t = art.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(art,"position",canvas.get_global_transform_with_canvas()*target-art.pivot_offset,.30)
	t.tween_callback(fx.bind("click"))
	t.tween_property(art,"scale",Vector2.ONE*.61,.14)
	t.parallel().tween_property(art,"modulate:a",0.,.14)
	await t.finished
	art.queue_free()
	take(id)
	expanded = false
	busy = false

func _join(a:String,b:String,product:String):
	busy = true
	var mask = slab(page,FULL,Color("#151620bb"))
	var t = mask.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for id in [a,b]:
		var art = _prop_at(id,Vector2(538 if id==a else 1126,468))
		t.tween_property(art,"position:x",744.,.34)
		t.tween_property(art,"modulate:a",0.,.11).set_delay(.23)
	await t.finished
	fx("accept")
	take(a)
	take(b)
	inventory.append(product)
	sel = product
	expanded = false
	save()
	var joined = _prop_at(product,Vector2(832,468))
	joined.scale = Vector2.ONE*2.1
	appear(joined,8,.13)
	await get_tree().create_timer(.48).timeout
	busy = false
	refresh()
