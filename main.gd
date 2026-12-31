extends "res://interface.gd"
const Story = preload("res://progress.gd")
const Room = preload("res://room.gd")
const Dial = preload("res://dial.gd")
var story = Story.new()
var p: Dictionary
var room = Room.new()
var ui: Control
var screen := ""
var sfx := []
var track=AudioStreamPlayer.new()
var audio_idx:=0
const DETAILS = preload("res://art/details.png")
const CASE = preload("res://art/case.png")
const BAG = Vector2(86,845)
const PAGE_RECT = Rect2(445,96,774,738)
const WINDOW_SCALE = 3.10
const WINDOW_POS = Vector2(-204.5,-222.3)
var busy:=false
var selected:=""
var expanded:=false
var bag_ui:Control
var held:Control
var tool_mask:Control
var tool:Control
var approach:Tween
var staged:=""
var floor_key:Control
var return_to:="room"
var aim:Control
var carry:=false
var drag_delta:=Vector2.ZERO
var dials=[0,0,0]
var code=[]
var readout:Control
var machine:Control
var curtains:Array[Button]=[]

func cursor_item() -> String:
	return selected if not busy and screen in ["room","machine"] else ""

func _ready():
	if not story.p.started: story.start()
	p=story.p
	add_child(room)
	room.apply(p)
	floor_key=prop(room,"key",Rect2(1486,808,147,47))
	floor_key.pivot_offset=floor_key.size/2
	floor_key.rotation=-.17
	ui=box(self,FULL)
	for i in 6:
		var ch=AudioStreamPlayer.new()
		add_child(ch)
		sfx.append(ch)
	add_child(track)
	track.stream=load("res://audio/rail.ogg")
	track.volume_db=-5
	AudioServer.set_bus_mute(0,not story.sound)
	if p.finished: _ending()
	else: _room()

func _start_sound():
	if not track.playing and story.sound:
		track.play()

func _fx(name:String,db:=0.0):
	if not story.sound: return
	var ch=sfx[audio_idx]
	audio_idx=(audio_idx+1)%sfx.size()
	ch.stream=load("res://audio/"+name+".wav")
	ch.volume_db=db
	ch.play()

func _save():
	if not story.commit(): push_warning("Cannot save room state on this device.")

func _wipe(where:String,shade:=0.0):
	for node in ui.get_children():
		node.hide()
		node.queue_free()
	screen=where
	carry=false
	tool_mask=null
	tool=null
	staged=""
	held=null
	bag_ui=null
	if shade>0:
		slab(ui,FULL,Color(0.035,0.041,0.067,shade))
		hotspot(ui,FULL,_dismiss,"","default")
		coin(ui,"close",1588,74,_dismiss,90)

func _input(e):
	if busy:
		if e is InputEventMouse or e is InputEventKey: get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseButton and e.pressed:
		_start_sound()
		if e.button_index==MOUSE_BUTTON_RIGHT:
			_cancel()
			return
	if screen=="align":
		if e is InputEventMouseMotion and carry:
			aim.position=(e.position-drag_delta).clamp(Vector2(15,72),Vector2(649,530))
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed and e.position.distance_to(_moon_position())<103:
				_snap()
				get_viewport().set_input_as_handled()
			elif e.pressed and Rect2(aim.position,aim.size).has_point(e.position):
				carry=true
				drag_delta=e.position-aim.position
				get_viewport().set_input_as_handled()
			elif not e.pressed and carry:
				carry=false
				if (aim.position+Vector2(149,188.5)).distance_to(_moon_position())<90: _snap()
				get_viewport().set_input_as_handled()
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE: _cancel()
			KEY_M: _toggle_sound()
			KEY_F11: _full()

func _cancel():
	if screen=="ending": return
	if screen in ["room","machine"] and (selected or expanded):
		selected=""
		expanded=false
		_bag()
	elif screen=="room": _menu()
	else: _dismiss()

func _dismiss():
	if busy: return
	_fx("click",-8)
	if screen=="inspect" and return_to=="machine":
		_machine(false)
		return
	if screen=="confirm":
		if p.finished: _ending()
		else: _menu()
		return
	if screen in ["align","revealed"]:
		busy=true
		_wipe("back")
		room.camera(1.0,Vector2.ZERO,.34)
		await get_tree().create_timer(.36).timeout
		busy=false
	_room()

func _toggle_sound():
	story.sound=not story.sound
	AudioServer.set_bus_mute(0,not story.sound)
	if story.sound:
		_start_sound()
		_fx("click")
	_save()
	if screen=="menu": _menu()

func _full():
	if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _menu():
	_wipe("menu",.55)
	coin(ui,"sound" if story.sound else "mute",692,468,_toggle_sound,110)
	coin(ui,"fullscreen",832,468,_full,110)
	coin(ui,"restart",972,468,_confirm,110)
	coin(ui,"stages",832,622,_to_gallery,100)

func _confirm():
	_wipe("confirm",.75)
	glyph(ui,"restart",Rect2(762,255,140,140))
	coin(ui,"close",748,544,_dismiss,120)
	coin(ui,"check",916,544,_restart,120,true)

func _restart():
	story.start()
	p=story.p
	room.apply(p)
	room.camera(1,Vector2.ZERO,.01)
	track.volume_db=-5
	selected=""
	expanded=false
	dials=[0,0,0]
	code.clear()
	_room()

func _items():
	var list=[]
	if p.key and not p.unlocked: list.append("key")
	if p.joined:
		if not p.inserted: list.append("ticket")
	else:
		if p.paper: list.append("paper")
		if p.letter: list.append("stub")
	if p.letter: list.append("note")
	if p.photo: list.append("photo")
	return list

func _toggle_bag():
	expanded=not expanded
	_fx("cloth",-6)
	_bag()
	if expanded: appear(bag_ui,8,.11)

func _fold_bag():
	if expanded:
		expanded=false
		_bag()

func _bag():
	if is_instance_valid(bag_ui):
		bag_ui.hide()
		bag_ui.queue_free()
	bag_ui=box(ui,FULL)
	held=null
	var items=_items()
	if not selected in items: selected=""
	var bag=bag_button(bag_ui,_toggle_bag,items.size(),expanded,not expanded and not selected.is_empty())
	if not expanded:
		if selected:
			held=thumb(bag,selected,Rect2(7,9,92,85))
		_stage_tool()
		return
	var n=maxi(items.size(),3)
	var tray=slab(bag_ui,Rect2(161,754,n*166+22,166),Color("#15151ef2"),INVISIBLE,25,5)
	tray.mouse_filter=MOUSE_FILTER_STOP
	for i in n:
		var x=255+i*166
		var cell=Rect2(x-76,770,152,134)
		var active=i<items.size() and selected==items[i]
		var slot=slab(bag_ui,cell,Color("#544235") if active else Color("#282932"),Color("#f3d5a1") if active else INVISIBLE,16)
		if i>=items.size():
			continue
		thumb(slot,items[i],Rect2(4,11,144,112))
		var b=hotspot(bag_ui,cell,_choose.bind(items[i]),items[i])
		_accent(b,slot)
		if active:
			held=slot
			coin(bag_ui,"inspect",x,715,_inspect.bind(selected),84)
	_stage_tool()

func _stage_tool():
	# The selected item rests just outside the opening. Only the next press
	# commits it. Both the item and the original target accept that press.
	var id=""
	if screen=="room" and selected=="key": id="key"
	if screen=="machine" and selected=="ticket": id="ticket"
	if staged==id: return
	if is_instance_valid(tool_mask):
		tool_mask.hide()
		tool_mask.queue_free()
		tool_mask=null
		tool=null
	staged=id
	if id.is_empty(): return
	var start=held.get_global_rect().get_center()
	var target:Vector2
	var angle:float
	var zoom:Vector2
	if id=="key":
		# Clip the shaft at the actual keyhole on the drawer face.
		tool_mask=box(ui,Rect2(0,0,974,H))
		tool=box(tool_mask,Rect2(0,0,224,72))
		tool.pivot_offset=Vector2(187,32)
		prop(tool,"key",Rect2(1,6,224,72)).self_modulate=Color("#150c226e")
		prop(tool,"key",Rect2(0,0,224,72))
		shaped(tool,[0,42,47,21,72,17,89,0,105,0,127,18,224,18,224,60,184,60,184,45,
			122,45,101,66,82,64,61,45,43,44,20,72,0,72],_touch.bind("drawer"),"UseKey","action")
		target=Vector2(759,631)
		angle=-.12
		zoom=Vector2.ONE*.65
	else:
		# The lip sits inside the dark opening of the painted brass slot.
		tool_mask=box(ui,Rect2(0,442,W,H-442))
		tool=box(tool_mask,Rect2(0,0,320,121))
		tool.pivot_offset=Vector2(160,0)
		picture(tool,PASS,Rect2(0,8,320,121),Color("#13091a85"))
		ticket(tool,Rect2(0,0,320,0),true,Story.ROUTE if p.read else [],p.read)
		hotspot(tool,Rect2(0,0,320,121),_slot,"FeedTicket")
		target=Vector2(672,26)
		angle=-.045
		zoom=Vector2(1,.85)
	tool_mask.clip_contents=true
	tool.position=start-tool_mask.position-tool.pivot_offset
	tool.scale=Vector2.ONE*.45
	tool.rotation=-.21
	approach=tool.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	approach.tween_property(tool,"position",target,.33)
	approach.tween_property(tool,"rotation",angle,.33)
	approach.tween_property(tool,"scale",zoom,.33)

func _finish_approach():
	if approach and approach.is_running():
		await approach.finished

func _clear_selection():
	selected=""
	_bag()

func _choose(id:String):
	if selected in ["stub","paper"] and id in ["stub","paper"] and id!=selected:
		_join()
		return
	_fx("key" if id=="key" else "paper",-6)
	selected="" if selected==id else id
	expanded=false
	_bag()

func _join():
	busy=true
	p.joined=true
	selected="ticket"
	expanded=false
	_save()
	return_to=screen
	_wipe("join",.72)
	_fx("paper")
	var left=ticket(ui,Rect2(248,280,1000,377),false,[])
	var right=stub(ui,Rect2(1200,280,211,377))
	var t=create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(left,"position:x",332.0,.45)
	t.tween_property(right,"position:x",1121.0,.45)
	await t.finished
	_fx("click",-6)
	busy=false
	_inspect("ticket")

func _jostle(what:Control):
	if not is_instance_valid(what) or what.get_meta("shaking",false): return
	what.set_meta("shaking",true)
	var x=what.position.x
	var t=what.create_tween()
	for d in [-7,6,-3,0]:
		t.tween_property(what,"position:x",x+d,.052)
	t.tween_callback(what.set_meta.bind("shaking",false))

func _wrong():
	_fx("knock",-6)
	_jostle(held)

func _collect(id:String,from:Vector2):
	busy=true
	var item=box(ui,Rect2(from-Vector2(90,70),Vector2(180,140)))
	item.pivot_offset=item.size/2
	thumb(item,id,Rect2(0,0,180,140))
	var t=item.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(item,"position:y",item.position.y-50,.16)
	t.tween_property(item,"position",BAG-item.size/2,.44)
	t.parallel().tween_property(item,"scale",Vector2.ONE*.35,.44)
	t.parallel().tween_property(item,"modulate:a",0.0,.16).set_delay(.28)
	await t.finished
	busy=false
	_room()


func _room():
	_wipe("room")
	floor_key.visible=p.dropped and not p.key
	floor_key.self_modulate=Color("#c4cdff") if p.dark else WHITE
	hotspot(ui,FULL,_fold_bag,"","default")
	# Follow the painted edges in layer order. The bedding clue is on the
	# pillow, not the quilt, and the curtains cover parts of the window.
	_shape("window",[44,34,162,55,431,143,463,175,463,421,440,460,67,528,41,506])
	curtains.clear()
	curtains.append(_shape("curtain",[0,0,190,0,135,216,59,404,125,635,0,703]))
	curtains.append(_shape("curtain",[475,118,579,166,548,391,568,536,530,545,475,524,509,393,483,280]))
	_track_curtains()
	_shape("bed",[506,573,572,468,614,459,694,470,800,462,852,474,815,550,813,609,754,582,545,573],"inspect")
	_spot("frame",Rect2(765,230,184,128),"inspect")
	_shape("case",[670,154,670,100,689,79,773,73,790,49,822,44,855,49,876,73,960,73,984,97,984,154],"inspect")
	_shape("lamp",[916,440,971,353,996,340,1022,353,1074,440,1009,454,1009,515,1032,537,1024,562,
		965,562,962,537,982,517,982,454,975,450,975,491,953,491,953,450])
	_shape("book",[844,575,875,532,980,541,980,564,948,605,844,598],"inspect" if p.paper else "take")
	if not p.paper: _shape("book",[882,574,935,582,916,617,865,610],"take")
	_shape("tea",[1027,534,1055,529,1098,536,1101,556,1090,563,1099,577,1082,589,1035,589,1013,577,1017,564,1030,559],"inspect")
	_spot("drawer",Rect2(863,628,221,57),"take" if p.drawer and not p.letter else "action")
	_shape("coat",[1591,182,1612,192,1643,282,1664,454,1664,645,1635,723,1599,723,1596,761,
		1531,757,1526,708,1505,694,1513,604,1490,583,1529,422,1514,373,1546,293,1529,277])
	if floor_key.visible:
		_shape("key",[1481,820,1550,797,1636,796,1640,848,1540,864,1486,873],"take")
	if p.opened:
		_spot("exit",Rect2(1132,69,337,714),"travel")
	else:
		_shape("machine",[1220,236,1263,229,1294,214,1328,229,1367,236,1367,415,1220,415],"inspect")
		_spot("handle",Rect2(1424,391,51,102))
	coin(ui,"menu",75,71,_menu,90)
	_bag()

func _spot(id:String,r:Rect2,kind:="action"):
	hotspot(ui,r,_touch.bind(id),id,kind)

func _shape(id:String,points:Array,kind:="action") -> Button:
	return shaped(ui,points,_touch.bind(id),id,kind)

func _circle(parent:Control,center:Vector2,radius:float,action:Callable,tag:String) -> Button:
	var rim=PackedVector2Array()
	for j in 24:
		rim.append(center+Vector2.from_angle(TAU*j/24)*radius)
	return hotspot(parent,Rect2(center,Vector2.ZERO).grow(radius),action,tag,"action",rim)

func _process(_delta:float):
	if screen=="room": _track_curtains()

func _track_curtains():
	var art=room.art["Moon" if p.dark else "Amber"]
	for i in curtains.size():
		var sprite:Sprite2D=art["14" if i==0 else "16"]
		curtains[i].position.x=sprite.position.x+sprite.offset.x

func _touch(id:String):
	if busy or screen!="room": return
	_fold_bag()
	if selected and id not in ["lamp","curtain","machine","exit"]:
		if not ((selected=="key" and id=="drawer") or (selected=="ticket" and id=="window")):
			_wrong()
			return
	match id:
		"lamp":
			_fx("lamp")
			room.react("lamp")
			busy=true
			await get_tree().create_timer(.16).timeout
			p.dark=not p.dark
			room.light()
			floor_key.self_modulate=Color("#c4cdff") if p.dark else WHITE
			busy=false
		"curtain":
			p.curtain=not p.curtain
			_fx("cloth")
			room.slide("curtain",p.curtain)
		"window":
			if not p.curtain: _touch("curtain")
			elif selected=="ticket":
				if p.read: _inspect("ticket")
				else: _align()
			else: _fx("knock",-8)
		"book":
			_fx("paper")
			if p.paper: _page("book")
			else:
				p.paper=true
				room.react("book")
				_collect("paper",Vector2(915,552))
		"coat":
			room.react("coat")
			_fx("cloth")
			if not p.dropped: _drop()
		"key":
			p.key=true
			_fx("key")
			floor_key.hide()
			_collect("key",Vector2(1550,824))
		"drawer": _drawer()
		"tea","frame","bed":
			room.react(id)
			_fx({"tea":"cup","bed":"cloth","frame":"click"}[id])
			busy=true
			await get_tree().create_timer(.22).timeout
			busy=false
			_detail(id)
		"case":
			room.react("case")
			_fx("cloth")
			if p.photo: _inspect("photo")
			else: _case()
		"machine": _machine()
		"handle": _handle()
		"exit":
			expanded=false
			selected=""
			_leave()
	_save()

func _drop():
	busy=true
	p.dropped=true
	var target=floor_key.position
	floor_key.position=Vector2(1500,479)
	floor_key.rotation=-1.9
	floor_key.show()
	var t=floor_key.create_tween()
	t.tween_property(floor_key,"position",target,.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(floor_key,"rotation",.12,.46)
	t.tween_callback(_fx.bind("key"))
	t.tween_property(floor_key,"rotation",-.17,.22)
	t.parallel().tween_property(floor_key,"position:y",target.y-18,.09)
	t.tween_property(floor_key,"position:y",target.y,.11)
	await t.finished
	busy=false
	_room()

func _drawer():
	if not p.unlocked:
		if selected!="key":
			_fx("knock")
			for st in room.art.values():
				var t=st.drawer.create_tween()
				t.tween_property(st.drawer,"position:y",4.0,.07)
				t.tween_property(st.drawer,"position:y",0.0,.12)
			return
		busy=true
		await _finish_approach()
		var t=tool.create_tween().set_trans(Tween.TRANS_SINE)
		t.tween_property(tool,"position",Vector2(787,634),.19)
		t.parallel().tween_property(tool,"rotation",0.0,.16)
		t.tween_callback(_fx.bind("key"))
		t.tween_property(tool,"rotation",.24,.17)
		t.parallel().tween_property(tool,"scale:y",.48,.17)
		t.tween_property(tool,"modulate:a",0.0,.12)
		await t.finished
		p.unlocked=true
		expanded=false
		_clear_selection()
	if p.drawer and not p.letter:
		room.react("letter")
		_fx("paper")
		p.letter=true
		_save()
		await _collect("stub",Vector2(973,651))
		_page("note")
		return
	busy=true
	p.drawer=not p.drawer
	room.slide("drawer",p.drawer)
	_fx("drawer")
	_save()
	await get_tree().create_timer(.5).timeout
	busy=false
	_room()

func _detail(id:String):
	_wipe("detail",.70)
	var i=Story.STATIONS.find(id)
	var a=AtlasTexture.new()
	a.atlas=DETAILS
	a.region=[Rect2(186,20,634,476),Rect2(112,518,798,484),Rect2(72,1028,872,500)][i]
	var size_on_screen=a.region.size*minf(1.36,995.0/a.region.size.x)
	appear(picture(ui,a,Rect2((FULL.size-size_on_screen)/2,size_on_screen)),20)

func _journal(parent) -> Control:
	var page=prop(parent,"note",PAGE_RECT)
	for i in 3:
		glyph(page,["cup","landscape","quilt"][i],Rect2(126+188*i,147,128,128),INK)
	for i in 2:
		glyph(page,"arrow",Rect2(264+188*i,192,39,39),Color("#8c432f"))
	glyph(page,"bag",Rect2(119,447,124,124),INK)
	glyph(page,"lock",Rect2(234,486,66,66),Color("#8c432f"))
	return page

func _page(id:String):
	_wipe("page",.72)
	var sheet=_journal(ui) if id=="book" else letter(ui,PAGE_RECT)
	appear(sheet,36)

func _inspect(id:String,back:=false,turning:=false):
	if screen not in ["inspect","join"]:
		return_to="machine" if screen=="machine" else "room"
	_wipe("inspect",.73)
	var pane=box(ui,FULL)
	match id:
		"photo": picture(pane,ALBUM,Rect2(300,113,1064,710))
		"key": prop(pane,"key",Rect2(390,326,884,284))
		"paper": ticket(pane,Rect2(437,280,1000,377),false,[])
		"stub": stub(pane,Rect2(692,218,280,500))
		"note": letter(pane,PAGE_RECT)
		"ticket":
			if back:
				var sheet=box(pane,Rect2(332,280,1000,377))
				picture(sheet,PASS,Rect2(0,0,1000,377),Color("#faede3")).flip_h=true
				glyph(sheet,"lamp",Rect2(368,113,150,150),INK)
				glyph(sheet,"close",Rect2(470,97,72,72),Color("#943925"))
				glyph(sheet,"moon",Rect2(785,123,131,131),INK)
			else:
				ticket(pane,Rect2(332,280,1000,377),true,Story.ROUTE if p.read else [],p.read)
			coin(ui,"flip",832,828,_flip.bind(pane,id,not back),92)
	if turning:
		pane.pivot_offset=FULL.size/2
		pane.scale.x=.02
		var t=pane.create_tween().set_trans(Tween.TRANS_SINE)
		t.tween_property(pane,"scale:x",1.0,.16)
		await t.finished
	else: appear(pane,18,.16)

func _flip(pane:Control,id:String,back:bool):
	busy=true
	_fx("paper")
	pane.pivot_offset=FULL.size/2
	var t=pane.create_tween()
	t.tween_property(pane,"scale:x",.02,.15)
	await t.finished
	await _inspect(id,back,true)
	busy=false


func _case():
	_wipe("case",.76)
	var bag=box(ui,Rect2(256,63,1152,768))
	picture(bag,CASE,Rect2(0,0,1152,768))
	hotspot(bag,Rect2(60,165,1032,567),_try_case.bind(bag),"","default")
	for i in 3:
		var drum=Dial.new(dials[i])
		drum.name="Dial"+str(i)
		drum.position=Vector2(343+168*i,388)
		drum.changed.connect(_turn.bind(i))
		bag.add_child(drum)
	appear(bag)

func _turn(value:int,i:int):
	if busy: return
	_fx("button",-4)
	dials[i]=value
	if dials==Story.DIGITS:
		busy=true
		await get_tree().create_timer(.12).timeout
		_fx("accept")
		p.photo=true
		_save()
		await get_tree().create_timer(.43).timeout
		_inspect("photo")
		busy=false

func _try_case(bag:Control):
	_fx("knock",-3)
	_jostle(bag)

func _moon_position():
	return Room.MOON*WINDOW_SCALE+WINDOW_POS

func _align():
	expanded=false
	selected=""
	_wipe("align")
	room.camera(WINDOW_SCALE,WINDOW_POS,.5)
	_fx("paper")
	wash(ui,FULL,[Color("#060b1c00"),Color("#060b1cb8")],[.55,1],true)
	coin(ui,"close",1588,74,_dismiss,90)
	_circle(ui,_moon_position(),103,_snap,"Moon")
	aim=ticket(ui,Rect2(446,450,1000,0),true,[],p.dark,true)
	aim.mouse_filter=MOUSE_FILTER_STOP
	aim.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	aim.modulate.a=0.0
	aim.create_tween().tween_property(aim,"modulate:a",1.0,.44)

func _snap():
	if busy or screen!="align": return
	busy=true
	carry=false
	var t=aim.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(aim,"position",_moon_position()-Vector2(149,188.5),.29)
	await t.finished
	if not p.dark:
		_fx("paper")
		var glare=picture(aim,PASS,Rect2(0,0,1000,377),Color("#fff8bd88"))
		var back=aim.create_tween()
		back.tween_property(glare,"modulate:a",0.0,.4)
		back.tween_property(aim,"position",Vector2(446,450),.31)
		await back.finished
		glare.queue_free()
		busy=false
		return
	_fx("accept",-2)
	p.read=true
	_save()
	for i in 4:
		var mark=glyph(aim,Story.ROUTE[i],Rect2(250+121*i,199,64,64),INK)
		appear(mark,6,.16)
		_fx("button",-9)
		await get_tree().create_timer(.18).timeout
	busy=false
	_wipe("revealed")
	hotspot(ui,FULL,_dismiss,"","default")
	ticket(ui,Rect2(_moon_position()-Vector2(149,188.5),Vector2(1000,377)),true,Story.ROUTE,true,true)
	coin(ui,"close",1588,74,_dismiss,90)

func _machine(clear:=true):
	_wipe("machine",.74)
	_fx("click",-5)
	if clear: code.clear()
	if selected: expanded=false
	machine=box(ui,Rect2(546,39,572,858))
	picture(machine,VAL,Rect2(0,0,572,858))
	if not p.inserted:
		glyph(machine,"ticket",Rect2(257,375,58,58),Color("#d8ac6899"))
	hotspot(machine,Rect2(23,70,525,754),_fold_bag,"","default")
	hotspot(machine,Rect2(94,354,384,100),_slot,"Slot","inspect" if p.inserted else "action")
	for i in 6:
		var x=149+136*(i%3)
		var y=541+141*floori(i/3.0)
		var stamp=glyph(machine,story.buttons()[i],Rect2(x-33,y-33,66,66),Color("#492418"))
		if p.inserted and not p.accepted:
			var b=_circle(machine,Vector2(x,y),58,_push.bind(i),"Stamp"+str(i))
			_accent(b,stamp)
	_code_row()
	if not p.inserted: _bag()

func _slot():
	_fold_bag()
	if p.inserted:
		_inspect("ticket")
		return
	if selected!="ticket":
		_wrong()
		_jostle(machine)
		return
	busy=true
	await _finish_approach()
	_fx("paper")
	var t=tool.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(tool,"rotation",0.0,.13)
	t.parallel().tween_property(tool,"position:y",-24.0,.22)
	t.parallel().tween_property(tool,"scale:y",.77,.22)
	t.tween_interval(.09)
	if not p.read:
		t.tween_callback(_fx.bind("reject",-5))
		t.tween_property(tool,"position:y",26.0,.19)
		t.parallel().tween_property(tool,"scale:y",.85,.19)
		t.parallel().tween_property(tool,"rotation",-.045,.19)
		await t.finished
		busy=false
		return
	t.tween_callback(_fx.bind("button",-4))
	t.tween_property(tool,"position:y",-60.0,.17)
	t.tween_interval(.08)
	t.tween_property(tool,"position:y",-104.0,.19)
	await t.finished
	expanded=false
	selected=""
	p.inserted=true
	_save()
	_fx("key",-6)
	busy=false
	_machine()

func _code_row():
	if is_instance_valid(readout):
		readout.hide()
		readout.queue_free()
	readout=box(machine,Rect2(91,145,390,188))
	if not p.inserted: return
	var display=Story.ROUTE if p.accepted else code
	slab(readout,Rect2(0,0,390,156),Color("#12162bc9"),INVISIBLE,18)
	for i in 4:
		if i<display.size():
			glyph(readout,display[i],Rect2(20+i*92,44,70,70),CREAM)
		else:
			slab(readout,Rect2(31+i*92,107,46,5),Color("#f9ebce99"))
	if p.accepted:
		glyph(readout,"unlocked",Rect2(166,225,58,58),Color("#a1e3c4"))
	else:
		glyph(readout,"ticket",Rect2(161,221,68,65),Color("#eed8ad"))
		if code.size()>0:
			coin(readout,"back",539,239,_undo,88)

func _undo():
	code.pop_back()
	_fx("click")
	_code_row()

func _push(i:int):
	if busy or not p.inserted or p.accepted: return
	_fx("button")
	code.append(story.buttons()[i])
	_code_row()
	if code.size()<4: return
	busy=true
	await get_tree().create_timer(.23).timeout
	if code!=Story.ROUTE:
		_fx("reject")
		_jostle(readout)
		await get_tree().create_timer(.27).timeout
		code.clear()
		_code_row()
		busy=false
		return
	p.accepted=true
	_save()
	_fx("accept")
	_code_row()
	await get_tree().create_timer(.85).timeout
	busy=false
	_room()

func _handle():
	if not p.accepted:
		room.react("handle")
		_fx("reject")
		return
	if busy or p.opened:return
	busy=true
	p.opened=true
	_save()
	_fx("door")
	room.slide("door",true)
	await get_tree().create_timer(1.0).timeout
	busy=false
	_room()

func _leave():
	if busy or not p.opened:return
	busy=true
	p.finished=true
	_save()
	_fx("arrive",-1)
	_wipe("leaving")
	room.camera(2.7,Vector2(-2829,-632),1.54)
	var fog=slab(ui,FULL,NAVY)
	fog.modulate.a=0
	var t=fog.create_tween()
	t.parallel().tween_property(track,"volume_db",-25.0,1.6)
	t.set_parallel().tween_property(fog,"modulate:a",1.0,1.1).set_delay(.6)
	await t.finished
	busy=false
	_ending()

func _ending():
	_wipe("ending")
	track.volume_db=-25
	var g=box(ui,FULL)
	if p.photo:
		picture(g,ALBUM,Rect2(0,-85,1664,1109))
	else:
		room.camera(1,Vector2.ZERO,0)
		slab(g,FULL,Color("#14132298"))
		glyph(g,"check",Rect2(770,378,124,124))
	coin(g,"return",766,831,_return_to_room,98)
	coin(g,"restart",898,831,_confirm,98)
	coin(g,"stages",74,71,_to_gallery,90)
	appear(g,0,.56)

func _return_to_room():
	track.volume_db=-5
	p.finished=false
	_save()
	room.apply(p)
	room.camera(1,Vector2.ZERO,0)
	expanded=false
	selected=""
	_room()

func _to_gallery():
	_save()
	get_tree().change_scene_to_file("res://rooms/stages.tscn")
