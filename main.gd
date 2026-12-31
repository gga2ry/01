extends "res://interface.gd"
const Story = preload("res://progress.gd")
const Room = preload("res://room.gd")
const CENTER = HORIZONTAL_ALIGNMENT_CENTER
const LEFT = HORIZONTAL_ALIGNMENT_LEFT
const MARK = Color("#f0c980")
const PAGE_INK = Color("#243450")
const RUBY = Color("#933b2c")
const FADE = Color("#060e23db")

var story = Story.new()
var p: Dictionary
var room = Room.new()
var ui: Control
var screen := ""
var sfx := []
var track=AudioStreamPlayer.new()
var audio_idx:=0
var clock:=0.0
var guide_nodes := []
var toast:Control
var busy:=false
var cursor_tag:Control
var selected=""
var aim:Control
var carry:=false
var drag_delta:=Vector2.ZERO
var dials=[0,0,0]
var code=[]
var note:Label
var readout:Control
var in_case:=false
var failed_case:=false


func _ready():
	p=story.p
	add_child(room)
	room.apply(p)
	ui=box(self,FULL)
	for i in 6:
		var ch=AudioStreamPlayer.new()
		add_child(ch)
		sfx.append(ch)
	add_child(track)
	track.stream=load("res://audio/rail.ogg")
	track.volume_db=-5
	AudioServer.set_bus_mute(0,not story.sound)
	_title()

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

func _wipe(where:String,shade:=0.0):
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	for node in ui.get_children():
		node.hide()
		node.queue_free()
	screen=where
	guide_nodes.clear()
	carry=false
	selected=""
	cursor_tag=null
	toast=null
	if shade>0:
		slab(ui,FULL,Color(0.025,0.055,0.133,shade))
		coin(ui,"close",1588,74,_dismiss)

func _save():
	if not story.commit():
		_notify("이 기기에서는 진행 상황을 저장할 수 없어요.")

func _notify(message:String,duration:=2.7):
	if is_instance_valid(toast):
		toast.hide()
		toast.queue_free()
	var width=clampf(SANS.get_string_size(message,LEFT,-1,29).x+84,290,1590)
	var y=716 if screen=="room" else (88 if screen=="machine" else 796)
	toast=slab(ui,Rect2((W-width)/2,y,width,78),Color("#09132bf7"),Color("#a98c5d"),39,6)
	txt(toast,message,Rect2(0,0,width,78),29,CREAM)
	appear(toast,9,.16)
	var t=toast.create_tween()
	t.tween_interval(duration)
	t.tween_property(toast,"modulate:a",0.0,.30)
	t.tween_callback(toast.queue_free)

func _process(delta):
	clock+=delta
	for i in guide_nodes.size():
		guide_nodes[i].modulate.a=.82+.17*sin(2.5*clock+.66*i)
	if is_instance_valid(cursor_tag):
		var v=get_local_mouse_position()
		cursor_tag.position=Vector2(clampf(v.x-cursor_tag.size.x/2,12,W-cursor_tag.size.x-12),v.y+32 if v.y<100 else v.y-74)

func _input(e):
	if busy:
		if e is InputEventMouseButton or e is InputEventKey: get_viewport().set_input_as_handled()
		return
	if screen=="align":
		if e is InputEventMouseMotion and carry:
			_move_ticket(e.position-drag_delta)
			return
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed and e.position.distance_to(_moon_position())<103:
				_snap()
				get_viewport().set_input_as_handled()
			elif e.pressed and Rect2(aim.position,Vector2(1000,377)).has_point(e.position):
				carry=true
				drag_delta=e.position-aim.position
				get_viewport().set_input_as_handled()
			elif not e.pressed and carry:
				carry=false
				if (aim.position+Vector2(149,188.5)).distance_to(_moon_position())<90: _snap()
				get_viewport().set_input_as_handled()
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:
				if screen=="room": _menu()
				elif screen not in ["title","ending"]: _dismiss()
			KEY_M: _toggle_sound()
			KEY_F11: _full()
			KEY_H:
				if screen=="room": _hint()
			KEY_SPACE,KEY_ENTER:
				if screen=="title": _begin(not p.started or p.finished)
				elif screen=="align": _snap()
				elif screen in ["brief","key","ticket","letter","revealed","memory"]: _dismiss()

func _title():
	_wipe("title")
	track.volume_db=-12
	room.apply(Story.BLANK)
	room.camera(1,Vector2.ZERO,0)
	wash(ui,FULL,[Color("#061027f7"),Color("#101733df"),Color("#0e152c4d"),Color("#0c142501")],[0,.235,.485,.72])
	wash(ui,FULL,[Color("#0a0f2000"),Color("#090f264d")],[.61,1],true)
	var group=box(ui,Rect2(37,0,680,H))
	glyph(group,"logo",Rect2(237,129,198,66),GOLD)
	txt(group,"제  1  화     ·     0 7 호   객 실",Rect2(0,211,672,52),25,GOLD)
	txt(group,"심야열차",Rect2(0,251,672,181),124,CREAM,true)
	txt(group,"마 지 막   승 차 권",Rect2(0,440,672,66),38,FOIL,true)
	slab(group,Rect2(222,542,228,2),Color("#c6a263a6"))
	var resume=p.started and not p.finished
	bar(group,"이어하기" if resume else ("다시 타기" if p.finished else "승차하기"),Rect2(156,612,360,94),func(): _begin(not resume),true,"arrow",34)
	if resume:
		bar(group,"처음부터",Rect2(205,735,262,70),_confirm,false,"restart",25)
	elif p.finished:
		bar(group,"마지막 장면",Rect2(184,735,304,70),_ending,false,"photo",25)
	else:
		txt(group,"클릭하거나 터치해서 살펴보세요",Rect2(2,731,668,48),25,MIST)
	coin(ui,"sound" if story.sound else "mute",1585,76,_toggle_sound)
	coin(ui,"fullscreen",1490,76,_full)
	appear(group,10,.38)

func _begin(new:bool):
	track.volume_db=-5
	_start_sound()
	_fx("knock" if new else "click")
	if new:
		story.start()
		p=story.p
		dials=[0,0,0]
		failed_case=false
	room.apply(p)
	if new:
		_wipe("brief")
		wash(ui,FULL,[Color("#050d2200"),Color("#050d22cc"),Color("#050d22fa")],[.31,.60,.88],true)
		var a=box(ui,Rect2(0,550,W,386))
		txt(a,"객실 밖에서 차장이 노크했다",Rect2(0,8,W,58),26,GOLD)
		txt(a,"“곧 별호수역입니다. 내리실 분은 승차권을 검표해 주세요.”",Rect2(0,77,W,86),41,CREAM,true)
		txt(a,"문이 잠겨 있다. 잠들기 전에 표를 어디에 두었더라?",Rect2(0,167,W,64),29,MIST)
		bar(a,"객실 살펴보기",Rect2(652,249,360,82),_dismiss,true,"eye")
		appear(a)
	else: _room()

func _dismiss():
	if busy: return
	if screen=="journal" and in_case:
		_case()
		return
	if screen=="confirm":
		if selected=="title": _title()
		else: _menu()
		return
	if screen=="align": room.camera(1,Vector2.ZERO,.32)
	if screen=="revealed": room.camera(1,Vector2.ZERO,.30)
	if screen=="brief":
		_room()
		_notify("물건을 눌러 조사해 보자. 눈 모양을 누르면 살펴볼 곳이 보인다.",4)
		return
	_fx("click",-5)
	_room()

func _toggle_sound():
	story.sound=not story.sound
	AudioServer.set_bus_mute(0,not story.sound)
	story.commit()
	if story.sound:
		_start_sound()
		_fx("click")
	if screen=="title": _title()
	elif screen=="menu": _menu()
	else: _notify("소리 켜짐" if story.sound else "소리 꺼짐")

func _full():
	if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _menu():
	_wipe("menu",.83)
	glyph(ui,"logo",Rect2(748,100,168,56),GOLD)
	txt(ui,"07호 객실",Rect2(0,153,W,90),56,CREAM,true)
	txt(ui,"진행 상황은 자동으로 저장됩니다",Rect2(0,253,W,55),26,MIST)
	bar(ui,"계속하기",Rect2(582,349,500,82),_dismiss,true,"arrow")
	bar(ui,"소리 켜짐" if story.sound else "소리 꺼짐",Rect2(582,451,244,77),_toggle_sound,false,"sound" if story.sound else "mute",25)
	bar(ui,"전체 화면",Rect2(838,451,244,77),_full,false,"fullscreen",25)
	bar(ui,"처음부터",Rect2(582,548,500,77),_confirm,false,"restart")
	bar(ui,"제목 화면",Rect2(582,645,500,77),_title,false,"back")
	txt(ui,"H    힌트      ·      M    소리      ·      Esc    닫기",Rect2(0,774,W,58),23,MIST)

func _confirm():
	var prev=screen
	_wipe("confirm",.86)
	selected=prev
	txt(ui,"새로 승차할까?",Rect2(0,282,W,100),57,CREAM,true)
	txt(ui,"현재 객실의 진행 상황과 수집한 물건이 초기화돼.",Rect2(0,400,W,62),31,MIST)
	bar(ui,"취소",Rect2(530,541,278,83),_dismiss)
	bar(ui,"처음부터",Rect2(846,541,278,83),func():_begin(true),true)

func _hint(deep:=false):
	_wipe("hint",.81)
	var g=story.goal()
	glyph(ui,"hint",Rect2(797,173,70,70),GOLD)
	txt(ui,"차장의 힌트",Rect2(0,260,W,78),51,CREAM,true)
	txt(ui,g[1],Rect2(0,383,W,75),35,CREAM)
	if deep: txt(ui,g[2],Rect2(0,464,W,73),32,GOLD,true)
	else: bar(ui,"조금 더 알려 줘",Rect2(660,497,344,72),_hint.bind(true),false,"",26)
	bar(ui,"돌아가기",Rect2(665,653,334,85),_dismiss,true,"back")


func _room():
	_wipe("room")
	_spot("curtain","커튼",Rect2(0,116,122,500),Vector2(55,406))
	_spot("window","창밖",Rect2(122,100,346,389),Vector2(292,296))
	_spot("curtain","커튼",Rect2(469,139,108,347),Vector2(524,379))
	_spot("bed","별자리 침구",Rect2(110,611,700,304),Vector2(474,741))
	_spot("bed","베개",Rect2(529,486,291,125),Vector2(700,523),false)
	_spot("frame","호수 풍경화",Rect2(735,213,195,162),Vector2(844,292))
	_spot("case","여행 가방",Rect2(625,26,389,180),Vector2(825,120))
	_spot("lamp","독서등",Rect2(912,376,179,143),Vector2(999,418))
	_spot("book","여행 일지" if p.paper else "일지에 끼운 종이",Rect2(826,512,170,111),Vector2(900,571))
	_spot("tea","찻잔",Rect2(997,520,120,103),Vector2(1055,556))
	_spot("drawer","서랍 속 편지" if p.drawer and not p.letter else "서랍",Rect2(835,624,280,175),Vector2(972,663))
	_spot("coat","코트 주머니",Rect2(1490,196,174,561),Vector2(1575,505))
	if p.opened:
		_spot("exit","복도로 나가기",Rect2(1132,69,345,719),Vector2(1308,411))
	else:
		_spot("machine","검표기",Rect2(1185,204,216,240),Vector2(1289,313))
		_spot("handle","미닫이문",Rect2(1404,279,85,384),Vector2(1453,445))
		_spot("handle","미닫이문",Rect2(1132,446,272,334),Vector2(1310,603),false)
		_spot("handle","07호",Rect2(1180,68,223,136),Vector2(1303,147),false)
	coin(ui,"menu",75,71,_menu)
	coin(ui,"eye",1492,71,_guide,76,story.assist)
	coin(ui,"hint",1586,71,_hint)
	var bag=[]
	if p.key and not p.drawer and not p.letter: bag.append(["key",_key])
	if p.paper: bag.append(["ticket",_show_pass])
	if p.letter: bag.append(["mail",_letter])
	if p.photo: bag.append(["photo",_memory])
	for i in bag.size():
		coin(ui,bag[i][0],1568-(bag.size()-i-1)*106,850,bag[i][1],94)
	if p.accepted:
		guide_nodes.append(bar(ui,"복도로 나가기" if p.opened else "문 열기",Rect2(663,811,338,83),_leave if p.opened else _handle,true,"arrow"))

func _guide():
	story.assist=not story.assist
	_fx("click")
	story.commit()
	_room()

func _spot(id:String,caption:String,r:Rect2,where:Vector2,marked:=true):
	var b=hotspot(ui,r,_touch.bind(id),id)
	if story.assist and marked:
		var v=slab(ui,Rect2(where.x-15,where.y-15,30,30),Color("#132142ab"),FOIL,15,4)
		slab(v,Rect2(9,9,12,12),CREAM,INVISIBLE,6)
		guide_nodes.append(v)
	b.mouse_entered.connect(_hover.bind(caption))
	b.mouse_exited.connect(_unhover)

func _unhover():
	if is_instance_valid(cursor_tag):
		cursor_tag.hide()
		cursor_tag.queue_free()
	cursor_tag=null

func _hover(caption:String):
	if screen!="room" or busy or DisplayServer.is_touchscreen_available(): return
	_unhover()
	var w=SANS.get_string_size(caption,LEFT,-1,24).x+44
	cursor_tag=slab(ui,Rect2(-500,0,w,55),Color("#0c192ff5"),Color("#d6ad6f"),28)
	txt(cursor_tag,caption,Rect2(0,0,w,55),24)

func _touch(id:String):
	if busy or screen!="room":return
	_unhover()
	_start_sound()
	match id:
		"lamp":
			_fx("lamp")
			room.react("lamp")
			busy=true
			await get_tree().create_timer(.16).timeout
			p.dark=not p.dark
			room.light()
			busy=false
			if p.dark and p.letter and p.paper and not p.read:
				_notify("이제 달빛이 보인다." if p.curtain else "커튼을 조금 더 걷어 볼까?")
		"curtain":
			p.curtain=not p.curtain
			_fx("cloth")
			room.slide("curtain",p.curtain)
			if p.curtain and p.letter and p.paper and p.dark and not p.read: _notify("이제 표를 창문에 대 볼 수 있겠다.")
		"window":
			if not p.curtain:
				_touch("curtain")
				_notify("커튼을 걷었다. 창밖이 한눈에 들어온다.")
			elif p.read: _show_pass()
			elif not p.dark: _notify("유리에 독서등이 비친다. 달빛만 남기려면…")
			elif not p.paper: _notify("유리창에 초승달이 걸렸다. 승차권부터 찾아보자.")
			elif not p.letter: _notify("표 한쪽이 비어 있다. 나머지 조각도 찾아야겠다.")
			else: _align()
		"book":
			if p.paper:
				_fx("paper")
				_journal(false)
			else:
				p.paper=true
				_fx("paper")
				room.react("book")
				_save()
				busy=true
				await get_tree().create_timer(.34).timeout
				busy=false
				_show_pass(true)
		"coat":
			room.react("coat")
			_fx("cloth")
			if not p.key:
				p.key=true
				_save()
				busy=true
				await get_tree().create_timer(.32).timeout
				busy=false
				_key()
			else: _notify("주머니에는 이제 보풀만 남았다.")
		"drawer":
			if not p.key:
				_fx("reject",-3)
				_notify("잠겨 있다. 코트를 벗을 때 작은 열쇠 소리가 났는데…")
			elif not p.drawer and p.letter:
				p.drawer=true
				room.slide("drawer",true)
				_fx("drawer")
				_room()
			elif not p.drawer:
				_fx("key")
				p.drawer=true
				_save()
				busy=true
				await get_tree().create_timer(.37).timeout
				room.slide("drawer",true)
				_fx("drawer")
				await get_tree().create_timer(.45).timeout
				busy=false
				_room()
				_notify("서랍 안쪽에 편지가 있다.")
			elif not p.letter:
				p.letter=true
				room.react("letter")
				_fx("paper")
				_save()
				busy=true
				await get_tree().create_timer(.34).timeout
				busy=false
				_letter()
			else:
				p.drawer=false
				room.slide("drawer",false)
				_fx("drawer")
				_room()
		"tea","frame","bed":
			room.react(id)
			p[id]=true
			_fx({"tea":"cup","bed":"cloth","frame":"click"}[id])
			_save()
			busy=true
			await get_tree().create_timer(.25).timeout
			busy=false
			_mark(id)
		"case":
			room.react("case")
			_fx("cloth")
			if p.photo: _memory()
			else: _case()
		"machine":
			if p.accepted: _notify("검표가 끝났다. 이제 문을 열 수 있다.")
			else: _machine()
		"handle": _handle()
		"exit": _leave()
	_save()

func _key():
	_wipe("key",.78)
	_fx("key")
	txt(ui,"코트 주머니에서 찾은 것",Rect2(0,109,W,65),29,GOLD)
	var k=prop(ui,"key",Rect2(441,225,782,251))
	appear(k,65,.38)
	txt(ui,"작은 황동 열쇠",Rect2(0,504,W,87),54,CREAM,true)
	txt(ui,"푸른 리본이 달려 있다. 협탁 서랍에 맞을 것 같다.",Rect2(0,616,W,56),30,MIST)
	bar(ui,"간직하기",Rect2(660,748,344,84),_dismiss,true,"key")

func _show_pass(found:=false):
	_wipe("ticket",.81)
	var together=p.paper and p.letter
	var title="달빛에 나타난 문양" if p.read else ("온전한 승차권" if together else "일지에 끼워 둔 승차권")
	txt(ui,title,Rect2(0,94,W,85),51,CREAM,true)
	var w=1130.0
	var t=ticket(ui,Rect2((W-w*(1.0 if together else .79))/2,199,w,0),together,Story.ROUTE if p.read else [],p.read)
	appear(t,40,.32)
	var line="오른쪽 끝이 찢겨 있다. 남은 조각은 서랍에 넣어 뒀을까?"
	if together: line="표가 딱 맞는다. 편지에 적힌 대로 달빛에 비춰 보자."
	if p.read: line="이 순서로 검표기의 단추를 누르면 된다."
	if p.accepted: line="검표 완료    ·    다음 역은 별호수입니다."
	txt(ui,line,Rect2(0,651,W,67),30,MIST)
	bar(ui,"간직하기" if found else "돌아가기",Rect2(658,765,348,83),_dismiss,true,"ticket" if found else "back")

func _page(where:String):
	_wipe(where,.77)
	var group=box(ui,Rect2(430,34,804,864))
	prop(group,"note",Rect2(0,0,804,768))
	appear(group,24)
	bar(group,"접어 두기",Rect2(258,781,288,78),_dismiss,true,"mail",27)
	_fx("paper",-3)
	return group

func _letter():
	var a=_page("letter")
	txt(a,"먼저 내린 누나가",Rect2(80,63,650,75),43,PAGE_INK,true,LEFT)
	txt(a,"또 책갈피로 쓰다가 표를 찢었지?\n작은 쪽은 편지에 넣어 뒀어.\n나머지는 네 빨간 일지에 있을 거야.",Rect2(80,149,677,189),32,PAGE_INK,false,LEFT)
	txt(a,"불을 끄고 커튼을 걷어 봐.\n표의 동그라미에 달을 담으면\n문을 여는 순서가 보일 거야.",Rect2(80,388,660,185),32,PAGE_INK,true,LEFT)
	txt(a,"늘 그 자리에서 기다릴게.",Rect2(80,589,623,61),28,RUBY,true,LEFT)
	txt(a,"별호수에서",Rect2(80,653,310,46),24,PAGE_INK,false,LEFT)
	var stub=box(ui,Rect2(1202,329,173,308))
	stub.clip_contents=true
	ticket(stub,Rect2(-622,0,787,0),true,[])
	stub.rotation=0.105
	appear(stub,60,.50)
	txt(ui,"표 조각",Rect2(1245,647,154,57),25,FOIL)

func _journal(from_case:=false):
	in_case=from_case
	var a=_page("journal")
	txt(a,"여행 일지",Rect2(80,71,650,72),48,PAGE_INK,true,LEFT)
	txt(a,"누나의 가방 암호는 그날 밤의 순서.\n차를 다 마신 뒤에야 그림을 걸었다.\n그림을 걸고 나서 이불을 덮었다.",Rect2(80,166,660,184),32,PAGE_INK,false,LEFT)
	txt(a,"찾아낸 숫자를 순서에 맞게 돌려 보자.",Rect2(80,417,689,74),31,RUBY,true,LEFT)
	_numbers(a,Vector2(108,505),PAGE_INK)

func _numbers(a,pos:Vector2,hue:Color):
	for i in 3:
		var j=[1,2,0][i]
		var value=str(Story.DIGITS[j]) if p[Story.STATIONS[j]] else "?"
		txt(a,Story.PLACE[j]+"  "+value,Rect2(pos+Vector2(i*187,0),Vector2(158,64)),33,hue,true)

func _mark(id:String):
	var i=Story.STATIONS.find(id)
	_wipe("mark",.72)
	var heading=["잔을 들자 받침에","액자 뒷면에","베개 아래의 천 조각에"][i]
	var line=["찻잎 한 조각이 꽃잎 사이에 앉아 있다.","낡은 사진을 끼웠던 자국이 남아 있다.","어릴 때처럼 꼼꼼한 누나의 바느질이다."][i]
	txt(ui,"여행 가방   /   작은 단서",Rect2(0,137,W,58),28,GOLD)
	txt(ui,heading+" 새겨진 숫자",Rect2(0,215,W,87),45,CREAM,true)
	var token=slab(ui,Rect2(719,337,226,226),INK,GOLD,113,9)
	slab(token,Rect2(10,10,206,206),INVISIBLE,GOLD,103)
	txt(token,str(Story.DIGITS[i]),Rect2(0,-5,226,226),120,FOIL,true)
	appear(token)
	txt(ui,line,Rect2(0,621,W,58),31,CREAM)
	bar(ui,"기억해 두기",Rect2(666,741,332,83),_dismiss,true,"check")


func _case():
	_wipe("case",.86)
	txt(ui,"여행 가방",Rect2(0,75,W,92),56,CREAM,true)
	txt(ui,"세 자리 암호의 순서는 여행 일지에 적어 뒀다.",Rect2(0,186,W,52),27,MIST)
	_dial_panel()
	note=txt(ui,"숫자를 누르면 한 칸씩 돌아간다. 가방을 열지 않아도 내릴 수 있다.",Rect2(0,657,W,60),27,MIST)
	bar(ui,"일지 보기",Rect2(486,751,298,85),_journal.bind(true),false,"mail")
	bar(ui,"잠금쇠 당기기",Rect2(816,751,374,85),_unlock_case,true,"key")

func _dial_panel():
	if is_instance_valid(readout) and not readout.is_queued_for_deletion():
		readout.queue_free()
	readout=box(ui,Rect2(396,263,872,375))
	slab(readout,Rect2(0,0,872,375),Color("#221928"),Color("#bd9659"),40,16)
	slab(readout,Rect2(11,11,850,353),INVISIBLE,Color("#7b543c"),31)
	for i in 3:
		var x=66+i*258
		txt(readout,["I","II","III"][i],Rect2(x,29,220,65),31,CREAM,true)
		var b=hotspot(readout,Rect2(x+6,110,208,151),_rotate.bind(i),"Dial")
		var pad=slab(b,Rect2(0,0,208,151),Color("#151323"),GOLD,20,4)
		txt(pad,str(dials[i]),Rect2(0,-6,208,151),79,FOIL,true)
		_accent(b,pad)
	_numbers(readout,Vector2(160,271),GOLD)

func _rotate(i:int):
	_fx("button",-2)
	dials[i]=(dials[i]+1)%10
	_dial_panel()

func _unlock_case():
	if dials==Story.DIGITS:
		p.photo=true
		_save()
		_fx("accept")
		_memory()
	else:
		_fx("reject")
		note.text="잠금쇠가 걸렸다. 일지에서 세 물건의 순서를 다시 확인해 보자."
		if failed_case: note.text="가장 먼저 차를 마셨다. 첫 자리는 찻잔의 숫자다."
		failed_case=true
		var t=readout.create_tween()
		for x in [386,404,390,396]: t.tween_property(readout,"position:x",float(x),.065)

func _memory():
	_wipe("memory",.91)
	var a=slab(ui,Rect2(352,43,960,752),Color("#ffedc7"),CREAM,3,18)
	a.pivot_offset=a.size/2
	a.rotation=-.025
	picture(a,ALBUM,Rect2(20,20,920,613))
	txt(a,"처음 별호수에 갔던 여름, 누나와 나.",Rect2(16,646,928,80),32,INK,true)
	appear(a,32,.43)
	bar(ui,"사진 간직하기",Rect2(658,823,348,79),_dismiss,true,"photo",27)

const WINDOW_SCALE = 3.10
const WINDOW_POS = Vector2(-204.5,-222.3)
func _moon_position():
	return Room.MOON*WINDOW_SCALE+WINDOW_POS

func _align():
	_wipe("align")
	room.camera(WINDOW_SCALE,WINDOW_POS,.50)
	_fx("paper")
	wash(ui,FULL,[Color("#060b1c00"),Color("#060b1ce0")],[.51,1],true)
	coin(ui,"close",1588,74,_dismiss)
	aim=ticket(ui,Rect2(446,450,1000,0),true,[],true,true)
	appear(aim,55,.42)
	var label=slab(ui,Rect2(264,836,1136,74),Color("#09132be8"),Color("#967c58"),38,6)
	txt(label,"승차권을 끌어 둥근 구멍에 달을 담아 보자. 달을 눌러도 된다.",Rect2(0,0,1136,74),29)
	Input.set_default_cursor_shape(Input.CURSOR_DRAG)

func _move_ticket(where: Vector2):
	aim.position=where.clamp(Vector2(15,72),Vector2(649,530))

func _snap():
	if busy or screen!="align": return
	busy=true
	carry=false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	var t=aim.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(aim,"position",_moon_position()-Vector2(149,188.5),.29)
	await t.finished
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
	wash(ui,FULL,[Color("#08112500"),Color("#081125e8")],[.38,.64],true)
	ticket(ui,Rect2(_moon_position()-Vector2(149,188.5),Vector2(1000,377)),true,Story.ROUTE,true,true)
	txt(ui,"달빛에 네 개의 문양이 떠올랐다.",Rect2(0,545,W,70),40,CREAM,true)
	txt(ui,"왼쪽부터 검표기에 입력하자. 표를 다시 펼치면 순서를 볼 수 있다.",Rect2(0,646,W,54),29,MIST)
	bar(ui,"표 챙기기",Rect2(667,769,330,83),_dismiss,true,"ticket")

func _machine():
	_wipe("machine",.86)
	_fx("click",-5)
	code.clear()
	var a=box(ui,Rect2(66,58,820,818))
	var enter=p.read and not p.inserted
	txt(a,"7 호 차     /     침 대 객 실",Rect2(0,43,820,53),25,GOLD)
	txt(a,"황동 검표기",Rect2(0,105,820,93),57,CREAM,true)
	picture(ui,VAL,Rect2(911,39,572,858))
	if p.paper:
		ticket(a,Rect2(18 if p.letter else 97,223,784,0),p.letter,Story.ROUTE if p.read else [],p.read)
	else:
		glyph(a,"ticket",Rect2(325,272,170,170),MARK)
	if not p.read:
		var what="표가 필요하다. 빨간 일지를 살펴보자."
		if p.paper: what="찢어진 표는 넣을 수 없다.\n서랍 속에 남은 조각이 있을까?"
		if p.paper and p.letter: what="검표 순서가 보이지 않는다.\n편지를 다시 읽고 표를 달빛에 비춰 보자."
		txt(a,what,Rect2(0,540,820,139),31,CREAM,true)
		bar(a,"돌아가기",Rect2(254,698,312,82),_dismiss,false,"back")
	elif enter:
		txt(a,"승차권의 문양이 단추와 같다.",Rect2(0,557,820,72),32,CREAM,true)
		bar(a,"승차권 넣기",Rect2(208,669,404,87),_insert,true,"ticket")
		hotspot(a,Rect2(18,224,784,289),_insert,"Ticket")
	else:
		txt(a,"표에 찍힌 순서대로 단추를 누르자.",Rect2(0,495,820,59),29,CREAM)
		readout=box(a,Rect2(0,570,820,98))
		_code_row()
		note=txt(a,"",Rect2(0,672,820,60),27,GOLD)
		bar(a,"한 칸 지우기",Rect2(259,740,302,72),_undo,false,"back",26)
	hotspot(ui,Rect2(999,392,393,99),_slot,"Slot")
	for i in 6:
		var x=911+((267.0+244*(i%3))/1024.0)*572
		var y=39+((969.0+253*floori(i/3.0))/1536.0)*858
		var b=hotspot(ui,Rect2(x-65,y-65,130,130),_push.bind(i),"Stamp"+str(i))
		var stamp=glyph(b,story.buttons()[i],Rect2(32,32,66,66),Color("#492418"))
		_accent(b,stamp)

func _slot():
	if not p.read: _fx("reject",-4)
	elif p.inserted: _fx("button",-4)
	else: _insert()

func _insert():
	if busy or p.inserted: return
	busy=true
	_fx("paper")
	var clip=box(ui,Rect2(1026,428,340,232))
	clip.clip_contents=true
	var train=ticket(clip,Rect2(14,0,312,0),true,Story.ROUTE,true)
	var t=clip.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(train,"position:y",-120.0,.62)
	await t.finished
	p.inserted=true
	_save()
	busy=false
	_machine()

func _code_row():
	for node in readout.get_children(): node.queue_free()
	for i in 4:
		var filled=i<code.size()
		var x=177+121*i
		slab(readout,Rect2(x,1,95,95),FOIL if filled else NAVY,GOLD if i<=code.size() else Color("#625641"),48)
		if filled: glyph(readout,code[i],Rect2(x+17,18,61,61),INK)

func _undo():
	if busy or code.is_empty():return
	code.pop_back()
	_fx("click")
	_code_row()
	note.text=""

func _push(i:int):
	if busy:return
	if not p.inserted:
		_fx("reject",-5)
		_notify("먼저 투입구에 승차권을 넣자." if p.read else "아직 검표할 수 없다.")
		return
	_fx("button")
	note.text=""
	code.append(story.buttons()[i])
	_code_row()
	if code.size()<4: return
	busy=true
	await get_tree().create_timer(.23).timeout
	if code!=Story.ROUTE:
		_fx("reject")
		note.text="순서가 다르다. 왼쪽부터 다시 눌러 보자."
		var t=readout.create_tween()
		for x in [-12,11,-6,0]: t.tween_property(readout,"position:x",float(x),.06)
		await t.finished
		code.clear()
		_code_row()
		busy=false
		return
	p.accepted=true
	_save()
	note.text="검표 완료    ·    잠금이 풀렸다."
	_fx("accept")
	await get_tree().create_timer(.95).timeout
	busy=false
	_room()
	_notify("철컥. 미닫이문의 잠금이 풀렸다.")

func _handle():
	if not p.accepted:
		room.react("handle")
		_fx("reject")
		_notify("문이 잠겼다. 황동 검표기에 먼저 표를 넣어야 한다.")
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
	room.apply(p)
	_wipe("ending")
	track.volume_db=-25
	var g=box(ui,FULL)
	if p.photo:
		picture(g,ALBUM,Rect2(0,-85,1664,1109))
		wash(g,FULL,[Color("#080f2200"),Color("#071123c4"),Color("#071123f5")],[.29,.57,.83],true)
	else:
		room.camera(1,Vector2.ZERO,0)
		wash(g,FULL,[Color("#0a0e2133"),Color("#071123f8")],[.24,.9],true)
	txt(g,"제  1  화    ·    객 실  탈 출",Rect2(0,449,W,54),27,FOIL)
	txt(g,"별호수역에 도착했다",Rect2(0,504,W,120),64,CREAM,true)
	var line="사진 속 그 자리에서 누나가 손을 흔든다. 이번엔 내가 종이배를 접어야지." if p.photo else "저 멀리 선착장에서 누나가 손을 흔든다. 손에는 작은 종이배가 들려 있다."
	txt(g,line,Rect2(0,634,W,68),31,CREAM)
	txt(g,"숨은 추억   1 / 1" if p.photo else "숨은 추억   0 / 1     ·     여행 가방에 무언가 남겨 두었다.",Rect2(0,711,W,53),25,GOLD)
	bar(g,"제목 화면",Rect2(458,800,336,84),_title,false,"back")
	if p.photo:
		bar(g,"다시 타기",Rect2(831,800,382,84),func(): _begin(true),true,"restart")
	else:
		bar(g,"가방 살펴보기",Rect2(831,800,382,84),_return_for_case,true,"photo")
	appear(g,0,.6)

func _return_for_case():
	track.volume_db=-5
	p.finished=false
	room.apply(p)
	room.camera(1,Vector2.ZERO,0)
	_room()
	_case()
