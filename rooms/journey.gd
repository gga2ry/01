extends "res://rooms/gallery.gd"
## The gallery and the puzzle controllers share a single, native-size viewport.
## A slot is a solo, a two-room game, or the continuous run with two interludes.
const Items = preload("res://rooms/items.gd")
const COAST = preload("res://rooms/coast.gd")
const THEATRE = preload("res://rooms/theatre.gd")
const SUMMER = preload("res://rooms/summer.gd")
const BAG = Vector2(86,845)
const BAG_START = Vector2(249,840)
const TRAVEL = Rect2(1496,798,144,112)
var slot := ""
var room := ""
var linked := false
var chapter := 0
var phase := ""
var pair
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
	paired = journal.get_value("settings","linked",true)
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
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		_cancel()
		get_viewport().set_input_as_handled()
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE: _cancel()
			KEY_M: _sound()
			KEY_F11: _fullscreen()
			KEY_TAB:
				if linked and phase=="play" and not detail and not overlay: travel()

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

func _cancel():
	if not slot: return
	if overlay:
		overlay = ""
		refresh()
	elif phase!="play":
		_home()
	elif sel or expanded:
		_deselect()
	elif detail:
		open("")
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
	start(slot,true)

func _home():
	save()
	phase = ""
	slot = ""
	overlay = ""
	pair = null
	linked = false
	fx("paper")
	gallery()

func save():
	if slot.is_empty(): return
	journal.set_value(slot,"progress",{
		"chapter":chapter, "room":room, "phase":phase,
		"state":state.duplicate(true), "inventory":inventory.duplicate()})
	if journal.save(SAVE)!=OK: push_warning("Cannot save stage progress.")

func start(id: String, reset := false):
	slot = id
	linked = id.length() > 1
	var progress: Dictionary = {} if reset else journal.get_value(id,"progress",{})
	phase = progress.get("phase","play")
	room = progress.get("room",id[0])
	chapter = progress.get("chapter",floori(RUN.find(room)/2.0))
	inventory = progress.get("inventory",[]).duplicate()
	state = progress.get("state",{}).duplicate(true)
	_enter()

func _enter():
	sel = ""
	expanded = false
	detail = ""
	overlay = ""
	pair = [COAST,THEATRE,SUMMER][chapter].new(self)
	fx("paper")
	refresh()
	appear(page,0,.24)

func _other() -> String:
	return DUOS[chapter][1] if room == DUOS[chapter][0] else DUOS[chapter][0]

func travel():
	if not linked or busy or phase!="play": return
	busy = true
	detail = ""
	expanded = false
	fx("door",-8)
	var old = page
	# Slide the entire image and HUD together. Nothing inside the painting changes plane.
	var side = 1 if room == DUOS[chapter][0] else -1
	room = _other()
	page = null
	refresh()
	page.position.x = W*side
	var t = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(old,"position:x",-W*side,.42)
	t.tween_property(page,"position:x",0.0,.42)
	await t.finished
	old.queue_free()
	busy = false

func win():
	if phase!="play": return
	phase = "passage" if slot==RUN and chapter<2 else "done"
	detail = ""
	sel = ""
	expanded = false
	fx("accept")
	refresh()
	appear(page,0,.55)

func _continue():
	if phase!="passage" or busy: return
	busy = true
	fx("paper")
	var t = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(page,"scale",Vector2.ONE*1.35,.52)
	t.tween_property(page,"position",-FULL.size*.175,.52)
	t.tween_property(page,"modulate:a",0.0,.34).set_delay(.18)
	await t.finished
	chapter += 1
	room = DUOS[chapter][0]
	# A ticket found in the towel admits the fox. Pulling the thread out
	# of the developed print brings that very reel to the sewing table.
	state = {} if chapter==1 else {"thread":true}
	var carry = "pass" if chapter==1 else "spool"
	inventory = [carry]
	phase = "play"
	_enter()
	var arrival = _prop_at(carry,Vector2(832,467))
	arrival.scale = Vector2.ONE*1.8
	var fly = arrival.create_tween().set_trans(Tween.TRANS_SINE)
	fly.tween_property(arrival,"position",BAG-arrival.pivot_offset,.53)
	fly.parallel().tween_property(arrival,"scale",Vector2.ONE*.35,.53)
	await fly.finished
	arrival.queue_free()
	busy = false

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

func item(id: String, dest: Rect2) -> Control:
	return Items.place(self,canvas,id,dest)

func cursor_item() -> String:
	return sel if slot and phase=="play" and not busy and not overlay and detail!="zoom" else ""

func spot(id: String, r: Rect2, kind:="action"):
	if phase!="play": return null
	return hotspot(canvas,r,_act.bind(id),id,kind)

func shape(id: String, points:Array, kind:="action"):
	if phase!="play": return null
	return shaped(canvas,points,_act.bind(id),id,kind)

func _act(id: String):
	if busy or overlay or phase!="play": return
	if expanded: _toggle()
	await pair.act(id)
	if not busy: save()

func _empty():
	if expanded: _toggle()

func refresh():
	_new_page()
	canvas = page
	if phase=="play":
		_photo(page,room,FULL)
		hotspot(page,FULL,_empty,"","default")
		pair.paint()
		if detail:
			_show_detail()
		else:
			coin(page,"menu",75,71,_menu,90)
			if linked: _travel_button()
		if detail not in ["zoom","clock","cycle","change"]: _bag()
	else:
		_end_page()
	if overlay: _overlay()
	save()

func _travel_button():
	var b = hotspot(page,TRAVEL,travel,"Travel","travel")
	b.set_meta("reverse",room!=DUOS[chapter][0])
	var tile = slab(b,Rect2(0,0,144,112),Color("#171820f2"),INVISIBLE,14,4)
	_photo(tile,_other(),Rect2(8,8,128,72))
	var tip = slab(tile,Rect2(42,65,60,46),Color("#171820"),INVISIBLE,20)
	glyph(tip,"arrow" if room==DUOS[chapter][0] else "back",Rect2(12,4,36,36))
	_accent(b,tile)

func _show_detail():
	slab(page,FULL,Color("#0b0d15c5"))
	hotspot(page,FULL,open.bind(""),"","default")
	canvas = box(page,FULL)
	if detail=="zoom":
		var fit = zoom_region.size * minf(2.0,minf(1190/zoom_region.size.x,730/zoom_region.size.y))
		crop(zoom_letter,zoom_region,Rect2((FULL.size-fit)/2,fit))
	else:
		pair.detail(detail)
	coin(page,"close",1588,74,open.bind(""),90)

func _end_page():
	if phase=="passage":
		_photo(page,"passage_bc" if chapter==0 else "passage_de",FULL)
		hotspot(page,Rect2(230,100,1200,740),_continue,"Passage","travel")
		coin(page,"arrow",1562,832,_continue,104,false,"travel")
		coin(page,"stages",75,71,_home,90)
		return
	if linked:
		_photo(page,["passage_bc","passage_de","reunion"][chapter],FULL)
	else:
		# Frame the solved room, including its changed props, not its initial state.
		slab(page,FULL,PAPER)
		var card = slab(page,Rect2(240,46,1184,700),MILK,INVISIBLE,2,6)
		canvas = box(card,Rect2(16,16,W,H))
		canvas.scale = Vector2.ONE*(1152.0/W)
		canvas.clip_contents = true
		_photo(canvas,room,FULL)
		pair.paint()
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
		if slot==RUN:
			for i in 3:
				slab(page,Rect2(748+60*i,583,48,5),CREAM if i<=chapter else Color("#ffffff4d"),INVISIBLE,2)
	elif overlay=="confirm":
		glyph(page,"restart",Rect2(775,250,114,114))
		var label = "여섯 방" if slot==RUN else NAMES[room]
		if slot.length()==2: label = NAMES[slot[0]]+" · "+NAMES[slot[1]]
		txt(page,label+"  /  처음부터",Rect2(290,393,1084,60),30)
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
		var product = pair.combine(sel,id)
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

func give(id:String, origin:Vector2):
	if has_item(id): return
	busy = true
	inventory.append(id)
	sel = ""
	expanded = false
	save()
	fx("key" if id in ["key","coin"] else "cloth")
	var art = _prop_at(id,origin)
	var t = art.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(art,"position:y",art.position.y-56,.14)
	t.tween_property(art,"position",BAG-art.pivot_offset,.34)
	t.parallel().tween_property(art,"scale",Vector2.ONE*.28,.34)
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
	t.tween_property(art,"position",target-art.pivot_offset,.30)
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
