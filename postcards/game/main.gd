extends "res://game/paper.gd"

const Bakery = preload("res://game/bakery.gd")
const Journal = preload("res://game/journal.gd")
const Sound = preload("res://game/sound.gd")
const SAVE_FILE := "user://journal.cfg"
enum View { COVER, JOURNEY, BAKERY }

var stage := Bakery.new()
var journal := Journal.new()
var audio := Sound.new()
var view := View.COVER
var view_since := 0.0
var elapsed := 0.0
var progress := 0
var memories := 0
var complete_since := -20.0
var award_pending := false
var clean := false
var touch_id := -1
var down_at := ZERO
var last_mouse := Vector2(-300,-300)
var last_miss := -1.0
var last_miss_at := ZERO
var alt_hint := false
var save_file := SAVE_FILE
var wide := true

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	get_tree().auto_accept_quit = false
	for child in [stage,journal,audio]:
		add_child(child)
	stage.show_behind_parent = true
	stage.hide()
	journal.hide()
	get_viewport().size_changed.connect(_resize)
	_resize()
	_load_journal()
	for key in ["cover","island","idle","jump","yawn","book","volume","bakery","map","star",
	"trip","dash","step","caught","happy","up","cloud","run","bread","glass","plant","basket",
	"pot","lid","feet","dough","shock","morak","knead","home","eye","sticker","retry"]:
		tex(key)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		# Give the mixer a chance to release playing streams before the window closes.
		audio.toggle(true)
		await get_tree().create_timer(.12).timeout
		get_tree().quit()

func _resize() -> void:
	var space := get_viewport_rect().size
	wide = space.x >= space.y
	var avail := space if wide else Vector2(space.y,space.x)
	var ratio := minf(avail.x/1280.0,avail.y/720.0)
	rotation = 0.0 if wide else PI*.5
	scale = Vector2.ONE*ratio
	position = space*.5 - (MID*ratio).rotated(rotation)
	queue_redraw()

func _load_journal() -> void:
	var book := ConfigFile.new()
	if book.load(save_file) == OK:
		progress = int(book.get_value("bakery","found",0)) & 3
		memories = int(book.get_value("bakery","actions",0)) & 63
		audio.muted = bool(book.get_value("game","quiet",false))

func _save_journal() -> void:
	var book := ConfigFile.new()
	book.set_value("bakery","found",progress)
	book.set_value("bakery","actions",memories)
	book.set_value("game","quiet",audio.muted)
	if book.save(save_file) != OK:
		push_warning("This session could not save the travel journal.")

func _switch(new_view: View) -> void:
	view = new_view
	view_since = time
	elapsed = 0.0
	clean = false
	pressed = ""
	hover = ""
	zones.clear()
	journal.hide()
	stage.visible = view == View.BAKERY
	if stage.visible:
		stage.enter(progress)
		alt_hint = false
		award_pending = false
		complete_since = -20
	queue_redraw()

func _process(delta: float) -> void:
	var prev := elapsed
	time += delta
	elapsed = time-view_since
	if view == View.JOURNEY:
		if prev < 1.7 and elapsed >= 1.7:
			audio.fx("bun",-3)
		if elapsed >= 2.53:
			_arrive()
	if award_pending and time-complete_since > 1.12:
		award_pending = false
		if view == View.BAKERY and not journal.visible:
			audio.fx("finish")
	queue_redraw()
	if last_mouse.x>=0:
		rollover(last_mouse)

func _arrive() -> void:
	audio.fx("paper",-3)
	_switch(View.BAKERY)

func _start() -> void:
	if progress==3:
		progress = 0
		_save_journal()
	audio.fx("paper")
	audio.begin()
	if progress:
		_switch(View.BAKERY)
	else:
		_switch(View.JOURNEY)

func spot(p: Vector2) -> String:
	if journal.visible:
		return journal.target((p-journal.position)/journal.scale)
	if not CANVAS.has_point(p):
		return ""
	if view==View.JOURNEY: return "skip"
	if clean: return "show"
	var key := target(p)
	if not key and view==View.BAKERY: key = stage.target(p)
	return key

func rollover(p: Vector2) -> void:
	hover = spot(p)
	journal.hover = hover
	var interactive := hover not in ["","blank","dismiss_bg","show"]
	var shape := Input.CURSOR_POINTING_HAND if interactive else Input.CURSOR_ARROW
	if Input.get_current_cursor_shape()!=shape:
		Input.set_default_cursor_shape(shape)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE,KEY_BACKSPACE:
				if journal.visible: _dispatch("dismiss")
				elif clean: _dispatch("show")
				elif view==View.JOURNEY: _dispatch("skip")
				elif view==View.BAKERY: _dispatch("home")
			KEY_ENTER,KEY_SPACE:
				if journal.visible: _dispatch("dismiss")
				elif view==View.JOURNEY: _dispatch("skip")
				elif view==View.COVER: _dispatch("start")
				elif clean: _dispatch("show")
			KEY_M: _dispatch("sound")
			KEY_H:
				if view==View.BAKERY and not journal.visible and not clean: _dispatch("hint")
			KEY_TAB:
				if journal.visible: _dispatch("dismiss")
				elif view!=View.JOURNEY: _dispatch("book")
			KEY_V:
				if view==View.BAKERY and not journal.visible: _dispatch("show" if clean else "clean")
			KEY_F11:
				if not OS.has_feature("web"):
					var full := DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if event is InputEventMouseMotion:
		last_mouse = to_local(event.position)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and touch_id < 0:
		last_mouse = to_local(event.position)
		_click(last_mouse,event.pressed)
	elif event is InputEventScreenTouch:
		if event.pressed and touch_id<0:
			touch_id = event.index
			last_mouse = Vector2(-300,-300)
			hover = ""
			journal.hover = ""
			_click(to_local(event.position),true)
		elif not event.pressed and event.index==touch_id:
			touch_id = -1
			if not event.canceled:
				_click(to_local(event.position),false)
			pressed = ""
			journal.pressed = ""

func _click(p: Vector2, down: bool) -> void:
	if down:
		down_at = p
		pressed = spot(p)
		journal.pressed = pressed
		return
	var was := pressed
	pressed = ""
	journal.pressed = ""
	if p.distance_to(down_at)>34 or not CANVAS.has_point(p): return
	if was != "" and (was==spot(p) or was in ["bun","galpi"]):
		_dispatch(was)
	elif view==View.BAKERY and not journal.visible and not clean:
		stage.misses = p
		stage.act("miss")
	elif view==View.COVER and not journal.visible:
		last_miss = time
		last_miss_at = p

func _dispatch(key: String) -> void:
	match key:
		"sound":
			audio.toggle(not audio.muted)
			audio.fx("tap")
			_save_journal()
		"start": _start()
		"skip": _arrive()
		"home":
			audio.fx("paper")
			_switch(View.COVER)
		"book","guide","cloud_card","galpi_card":
			audio.fx("paper")
			var page := -1
			if key=="guide" or key=="cloud_card": page = 0
			if key=="galpi_card": page = 1
			journal.open(page,memories,progress,view==View.BAKERY)
		"dismiss":
			journal.hide()
			audio.fx("paper",-3)
		"friends","atlas","friend0","friend1","friend2":
			var next := -1 if key=="atlas" else (0 if key=="friends" else int(key.right(1)))
			journal.spread(next)
			audio.fx("paper",-4)
		"act0","act1":
			journal.play(int(key.right(1)))
			audio.fx(["bun","galpi","baker"][journal.page])
		"undiscovered":
			journal.play(-2)
			audio.fx("hint",-3)
		"visit":
			journal.hide()
			if view==View.COVER: _start()
			else: audio.fx("paper")
		"clean","show":
			clean = key=="clean"
			stage.hint = ""
			zones.clear()
			audio.fx("tap",-4)
		"hint","hint_bun","hint_galpi":
			if progress==3: return
			var who := "bun" if not (progress&1) else "galpi"
			if key=="hint_galpi" or (progress==0 and key=="hint" and alt_hint): who="galpi"
			stage.focus(who)
			alt_hint = who=="bun"
			audio.fx("hint")
		"restart":
			progress = 0
			_save_journal()
			audio.fx("paper")
			_switch(View.BAKERY)
		"bun","galpi","baker","leaves","steam":
			_visit(key)
		_:
			if key.begins_with("bread"):
				stage.act(key)
				audio.fx("tap",-2)
	queue_redraw()

func _visit(key: String) -> void:
	if stage.age(key)<.29: return
	var old := progress
	var before := memories
	stage.act(key)
	audio.fx(key)
	progress = stage.found
	match key:
		"bun": memories |= 2 if old&1 else 1
		"galpi": memories |= 8 if old&2 else 4
		"baker": memories |= 48
	if progress!=old:
		memories |= 16
		audio.fx("stamp",-4)
		if progress == 3:
			complete_since = time
			award_pending = true
	if old!=progress or before!=memories:
		_save_journal()

func _draw() -> void:
	zones.clear()
	match view:
		View.COVER: _cover()
		View.JOURNEY: _travel()
		View.BAKERY:
			if not clean:
				_hud()
			if elapsed<.34:
				draw_rect(CANVAS,Color(IVORY,.84*(1-smoothstep(0,.34,elapsed))))
	_margins()

func _margins() -> void:
	# Extend the journal cloth into optional side bands on wider phones / tablets.
	var dims := get_viewport_rect().size/scale.x
	if not wide: dims = Vector2(dims.y,dims.x)
	var ex := maxf(0,(dims.x-1280)/2)
	var ey := maxf(0,(dims.y-720)/2)
	for i: int in [-1,1]:
		var w: float = 1280. if i==1 else -ex
		var h: float = 720. if i==1 else -ey
		var cloth := Color("305c56")
		var thread := Color("a0b394")
		if ex>1:
			draw_rect(Rect2(w,-1,ex+1,722),cloth)
			if ex>21:
				var x := 640+(640+11)*i
				draw_dashed_line(Vector2(x,0),Vector2(x,720),thread,1.7,7)
		if ey>1:
			draw_rect(Rect2(-1,h,1282,ey+1),cloth)
			if ey>21:
				var y := 360+(360+11)*i
				draw_dashed_line(Vector2(0,y),Vector2(1280,y),thread,1.7,7)

func _cover() -> void:
	draw_texture_rect(tex("cover"),CANVAS,false)
	hit("start",Rect2(588,167,624,535))
	for i in 8:
		var v := Vector2(472,30)
		v = [v,Vector2(678,91),Vector2(914,49),Vector2(1109,202),Vector2(834,279),Vector2(1250,46),Vector2(519,414),Vector2(553,584)][i]
		var z := maxf(0,sin(time*2.2+i*2.6))
		glow(v,26,z)
		twinkle(v,16*z,WHITE)
	if fposmod(time,4.5) > 4.32 or (elapsed > .8 and elapsed < .94):
		for x in [1043,1137]:
			var pt := Vector2(x,365)
			draw_circle(pt,8,Color("ffe0ad"),true,-1,true)
			draw_arc(pt-Vector2(0,3),6,.12,3.02,10,INK,3,true)
	# Letterpress title with two alternating ink colors and a ribbon underline.
	var center := 316.0
	lettering("갈피의",Vector2(center-3,167),85,TEAL,FONT,6,IVORY,-.058)
	var points := [Vector2(125,280),Vector2(239,275),Vector2(382,274),Vector2(495,277)]
	for i in 4:
		var p: Vector2 = points[i]+Vector2(0,2*sin(time*1.45+i))
		var rot: float = [-.09,.03,-.03,.07][i]
		var color := INK if i<2 else RED
		lettering("그림여행"[i],p+Vector2(0,5),122,Color("e9b372"),FONT,8,IVORY,rot)
		lettering("그림여행"[i],p,122,color,FONT,0,IVORY,rot)
	fit("star",Vector2(148,169),42,-.22+sin(time*2)*.1)
	fit("star",Vector2(483,141),35,.23)
	twinkle(Vector2(122,137),11,RED)
	twinkle(Vector2(510,164),10,TEAL)
	for i in 2:
		var pts := PackedVector2Array()
		for k in 45:
			var u := k/44.0
			pts.append(Vector2(98+i*137+u*(433-i*166),350-9*sin(PI*u)+i*8))
		draw_polyline(pts,Color("df7936") if i else Color("f3b643"),3.7 if i else 6.1,true)
	var caption := "여행 시작" if progress==0 else ("다시 놀기" if progress==3 else "이어하기")
	button("start",caption,Vector2(center-47,441),273,86,RED,"",39)
	icon("book","book",Vector2(center+147,442),79)
	icon("sound","volume",Vector2(1217,59),70,audio.muted)
	if last_miss > 0: burst(last_miss_at,(time-last_miss)*1.65,45,6)

func _travel() -> void:
	draw_texture_rect(tex("island"),CANVAS,false)
	var t := elapsed
	var k := clampf((t-.59)/1.11,0.0,1.0)
	var pos := Vector2(174+469*k,586-81*k)
	var sprite := "yawn"
	var h := 170.0
	if t>.42: sprite="idle"
	if t>.59:
		sprite = "step" if int(k*12)%2==0 else "dash"
		pos.y -= 22*absf(sin(k*PI*6))
		h = 141-28*k
	if t>1.7:
		sprite = "trip"
		pos.x += 57*(1-exp(-12*(t-1.7)))
		h = 116
	if t>2.13: sprite="jump"
	if t>2.13: pos.y-=sin((t-2.13)*3.9)*180
	oval(Vector2(pos.x,597-81*k),Vector2(66,11),SHADOW)
	art(sprite,pos,h,0,Color.WHITE,Vector2(.5,1))
	burst(Vector2(660,458),(t-1.7)*1.6,95)
	lettering("첫 번째 여행",Vector2(643,73),49,TEAL,PEN,6,IVORY)
	lettering("빵이 하나 더 있네?",Vector2(640,647),56,INK,FONT,9,IVORY)
	if t<.23 or t>2.3:
		draw_rect(CANVAS,Color(IVORY,maxf(1-t/.23,(t-2.3)/.23)))

func _hud() -> void:
	icon("home","home",Vector2(59,57))
	icon("sound","volume",Vector2(1136,57),70,audio.muted)
	icon("clean","eye",Vector2(1220,57))
	icon("book","book",Vector2(64,654),82)
	var done := progress==3 and not award_pending
	var age_award := time-complete_since-1.12
	if done:
		icon("restart","retry",Vector2(1214,654),82)
	elif progress != 3:
		icon("hint","glass",Vector2(1214,654),82)
	var r := Rect2(414,599,452,105)
	box(Rect2(r.position+Vector2(0,5),r.size),SHADOW,29)
	box(r,IVORY,28,3)
	box(r.grow(-8),Color.TRANSPARENT,21,1,Color("c49362"))
	if done:
		var sticker_pos := Vector2(501,650)
		var size := 96+42*(1-smoothstep(0,.27,age_award))
		fit("sticker",sticker_pos,size)
		lettering("모두 찾았어!",Vector2(691,634),33,TEAL)
		lettering("기념 우표 보러 가기",Vector2(681,673),26,INK,PEN)
		draw_polyline(PackedVector2Array([Vector2(797,665),Vector2(804,672),Vector2(797,679)]),INK,3,true)
		hit("book",r)
		burst(sticker_pos,age_award,101)
	else:
		lettering("찾을 친구",Vector2(515,633),28)
		lettering("%d / 2"%((progress&1)+(progress>>1)),Vector2(515,673),29,TEAL)
		for i in 2:
			var p := Vector2(649+i*125,652)
			var got := progress & (1<<i)
			var key := "bun" if not i else "galpi"
			var d := stage.age(key)
			draw_circle(p,41,Color("d3a365"),true,-1,true)
			draw_circle(p,39,Color("c4e4cd") if got else Color("ffe6af"),true,-1,true)
			fit("cloud" if i==0 else "idle",p,69+10*maxf(0,1-d*4),-.045*sin(time*3+i))
			if got: badge(p+Vector2(31,22))
			var card := "cloud_card" if i==0 else "galpi_card"
			hit(card if got else "hint_"+key,center_box(p,Vector2(116,98)))
	if elapsed < 3.5 and progress==0:
		var alpha := 1.0-smoothstep(2.4,3.5,elapsed)
		var typed := "코끝의 빵집"
		lettering(typed,Vector2(640,110),40,Color(TEAL,alpha),PEN,6,Color(IVORY,alpha))

