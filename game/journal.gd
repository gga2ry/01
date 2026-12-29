extends "res://game/paper.gd"
## A spread of the notebook: one illustrated map, an expandable field guide.
const DATA := [
	["구름빵","빵집에서 제일 빠른 빵","진열대에서 열 번이나 도망쳤다.","오늘은 아직 한 개도 안 팔렸다.","폴짝, 탈출!","한 바퀴 더!"],
	["갈피","책갈피를 닮은 여행 친구","숨는 데는 자신이 있다.","꼬리한테는 아직 말을 못 했다.","빵인 척","들켜서 신나!"],
	["모락이","구름빵 가게의 주인","반죽을 꾹 누르면 고민이 사라진다.","가끔은 빵도 같이 사라진다.","꾹꾹 반죽","깜짝이야!"]
]
const SPRITES := ["cloud","idle","morak"]
var page := -1
var known := 0
var progress := 0
var replay := -1
var ease_in := 0.0
var opened := 0.0
var flip := 0.0
var run_time := 0.0
var from_stage := false

func _process(delta: float) -> void:
	if visible:
		time += delta
		ease_in = smoothstep(0,.23,time-opened)
		scale = Vector2.ONE * (.92+.08*ease_in)
		position = MID*(1-scale.x)
		modulate.a = ease_in
		queue_redraw()

func spread(which: int) -> void:
	page = which
	flip = time
	replay = -1
	zones.clear()
	queue_redraw()

func open(which: int, mask: int, current: int, resume: bool) -> void:
	known = mask
	progress = current
	from_stage = resume
	opened = time
	modulate.a = 0
	visible = true
	spread(which)

func seen(i: int) -> bool:
	return (known & (3 << (2*i))) != 0

func play(n: int) -> void:
	run_time = time
	replay = n

func _draw() -> void:
	zones.clear()
	draw_rect(CANVAS.grow(140),Color(.11,.08,.05,.49))
	hit("dismiss",CANVAS)
	hit("blank",Rect2(60,30,1160,641))
	box(Rect2(70,92,1140,562),SHADOW,44)
	box(Rect2(70,79,1140,562),TEAL,40,4)
	box(Rect2(82,90,1116,538),Color.TRANSPARENT,34,2,Color("9fb396"))
	# Sewn tabs
	for j in 2:
		var selected := (page==-1)==(j==0)
		var tab := Rect2(128+226*j,19 if selected else 26,217,88)
		box(tab,IVORY if selected else Color("e3bc7a"),19,3)
		fit("map" if j==0 else "book",tab.position+Vector2(44,38),43)
		lettering("여행 지도" if j==0 else "친구 도감",tab.position+Vector2(131,38),31)
		hit("atlas" if j==0 else "friends",tab)
	for side in 2:
		var leaf := Rect2(98+side*542,96,542,511)
		box(Rect2(leaf.position+Vector2(0,9),leaf.size),Color("cf9a58"),22,2)
		box(Rect2(leaf.position+Vector2(0,5),leaf.size),Color("eace91"),22,2)
		box(leaf,Color("fff5da"),21,2,Color("8c512a"))
		for row in 14:
			var x := leaf.position.x+23
			var y := 147+31*row
			draw_line(Vector2(x,y),Vector2(x+493,y),Color(0.6,0.35,0.2,0.085),1.5,true)
		for d in 12:
			var direction := side*2-1
			var dx := 640+direction*(d*2+1)
			draw_line(Vector2(dx,115),Vector2(dx,585),Color(.46,.26,.1,.14-d*.011),2)
	for y in [159,199,497,537]:
		box(Rect2(619,y,42,10),Color("ce9952"),5,2)
	if page == -1:
		_atlas()
	else:
		_friends()
	var t := clampf((time-flip)/.24,0,1)
	if t<1:
		var x := 1155-510*t
		draw_rect(Rect2(x,119,16,460),Color(1,.99,.91,(1-t)*.44))
	icon("dismiss","close",Vector2(1173,86),69)

func _atlas() -> void:
	lettering("구름섬",Vector2(369,155),47,TEAL,PEN)
	box(Rect2(129,200,480,276),Color("eac486"),4)
	draw_texture_rect(tex("island"),Rect2(132,202,474,268),false)
	for v in [Vector2(170,208),Vector2(574,463)]:
		draw_set_transform(v,-.32)
		draw_rect(Rect2(-44,-12,88,24),Color(.56,.76,.65,.67))
		draw_set_transform(ZERO)
	hit("visit",Rect2(132,202,474,268))
	lettering("첫 번째 여행",Vector2(279,530),30,INK)
	draw_circle(Vector2(367,530),3.5,INK,true,-1,true)
	lettering("코끝의 빵집",Vector2(456,530),30,INK)
	if (known & 5)==5:
		fit("sticker",Vector2(553,435),111,.1)
	lettering("빵이 하나 더 있네?",Vector2(911,184),45,TEAL)
	for i in 2:
		var pos := Vector2(823+173*i,295)
		draw_circle(pos,61,Color("f7dfad"),true,-1,true)
		fit(SPRITES[i],pos,97,.06*sin(time*2+i))
		if seen(i): badge(pos+Vector2(40,42))
		lettering(DATA[i][0],pos+Vector2(0,91),27)
	if (known & 5)==5:
		lettering("빵집 기념 우표를 모았어!",Vector2(910,447),31,RED,PEN)
	else:
		lettering("빵 사이에 누가 숨었을까?",Vector2(910,447),31,INK,PEN)
	var next := "그림으로 돌아가기" if from_stage else ("이어하기" if progress in [1,2] else "빵집으로")
	if progress==3 and not from_stage:
		next = "다시 놀기"
	button("visit",next,Vector2(910,531),340,72,TEAL,"",33)

func _friends() -> void:
	var p: Array = DATA[page]
	var visible_friend := seen(page)
	lettering("여행에서 만난 친구들",Vector2(367,155),34,TEAL,PEN)
	for i in 3:
		var q := Vector2(223+145*i,243)
		draw_circle(q,56,TEAL if i==page else Color("d4ae72"),true,-1,true)
		draw_circle(q,51,Color("ffdf98") if i==page else IVORY,true,-1,true)
		fit(SPRITES[i],q,79,0,Color.WHITE if seen(i) else Color(.49,.37,.27,.38))
		if seen(i): badge(q+Vector2(37,32),14)
		hit("friend%d"%i,center_box(q,Vector2(130,128)))
	_portrait(visible_friend)
	lettering(p[0] if visible_friend else "아직 못 만난 친구",Vector2(908,169),50,TEAL)
	if not visible_friend:
		lettering("빵집에서 이 친구를 찾아봐!",Vector2(907,278),33,INK,PEN)
		button("visit","빵집으로",Vector2(909,464),290,74,TEAL)
		return
	lettering(p[1],Vector2(908,233),30,RED,PEN)
	lettering(p[2],Vector2(908,301),26)
	lettering(p[3],Vector2(908,342),26)
	if replay==-2 and time-run_time<3:
		lettering("빵집에서 %s%s 또 눌러 봐!"%[p[0],"을" if page==0 else "를"],Vector2(908,413),28,RED,PEN)
	else:
		lettering("발견한 행동",Vector2(908,413),29,TEAL)
	for n in 2:
		var pos := Vector2(801+n*216,505)
		if known & (1 << (page*2+n)):
			button("act%d"%n,p[4+n],pos,203,72,IVORY,"retry",23)
		else:
			box(center_box(pos,Vector2(202,70)),Color("f4e0ba"),29)
			lettering("숨은 행동 ?",pos,26,Color("976246"),PEN)
			hit("undiscovered",center_box(pos,Vector2(202,70)))

func _portrait(unlocked: bool) -> void:
	var p := Vector2(366,555)
	var t := time-run_time
	var key: String = SPRITES[page]
	var h := 178.0+sin(time*2.5)*3
	var rot := 0.0
	if replay >= 0 and t < 1.6:
		var jump := absf(sin(t*PI*1.25))
		match page:
			0:
				key = "run" if jump>.3 else "cloud"
				p.x += sin(t*PI*1.25)*(88 if replay else 20)
				p.y -= jump*56
				rot = sin(t*8)*.15
				h -= 43
			1:
				key = "up" if t<.37 else ("happy" if replay else "caught")
				p.y -= jump*(45 if replay else 4)
				rot = sin(t*23)*.04
			2:
				key = "shock" if replay else ("knead" if jump>.5 else "morak")
				p.y -= jump*36*replay
				h -= jump*18*(1-replay)
		burst(Vector2(365,451),t,133)
	oval(Vector2(p.x,555),Vector2(83,9),Color(.52,.28,.1,.12))
	art(key,p,h,rot,Color.WHITE if unlocked else Color(.45,.3,.18,.31),Vector2(.5,1))

