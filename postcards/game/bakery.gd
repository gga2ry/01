extends "res://game/paper.gd"
## The illustrated counter. All animation phases are relative to the last interaction.
const CLOUD := Vector2(354,471)
const GALPI := Vector2(923,465)
const POT := Vector2(1164,461)
const STEAM := Vector2(116,445)
const DUMMY_ROLLS := [Vector2(267,448),Vector2(435,449),Vector2(838,448),Vector2(1008,449)]
var found := 0
var actions := {}
var hint := ""
var misses := Vector2.ZERO
var second_hop := false
var step_count := 0

func enter(progress: int) -> void:
	time = 0
	found = progress
	second_hop = false
	step_count = 0
	actions.clear()
	hint = ""
	queue_redraw()

func age(action: String) -> float:
	return time - float(actions.get(action,-100.0))

func act(key: String) -> void:
	if key == "galpi":
		second_hop = (found & 2) != 0
		found |= 2
	if key == "bun":
		found |= 1
		step_count += 1
	if key in ["galpi", "bun", "baker"]:
		actions["surprise"] = time + (0.21 if key!="baker" else 0.0)
	if key == hint:
		hint = ""
	actions[key] = time
	queue_redraw()

func focus(key: String) -> void:
	hint = key
	actions["hint"] = time

func _process(delta: float) -> void:
	if visible:
		time += delta
		queue_redraw()

func _draw() -> void:
	zones.clear()
	draw_texture_rect(tex("bakery"),CANVAS,false)
	_environment()
	_baker()
	_props()
	for x in [350,924]:
		oval(Vector2(x+4,555),Vector2(149,19),SHADOW)
		place("basket",Vector2(x,505),Vector2(313,125))
	for i in DUMMY_ROLLS.size():
		var key := "bread%d"%i
		var d := age(key)
		var h := sin(PI*minf(1,d/.48))
		var base: Vector2 = DUMMY_ROLLS[i]
		oval(base+Vector2(0,44),Vector2(49,8),SHADOW)
		art("bread",base+Vector2(0,-27*h),99,(i%2*2-1)*(.14+.16*h))
		hit(key,center_box(base,Vector2(106,108)))
	_bun()
	_galpi()
	_breadcrumbs()
	if hint != "" and age("hint") < 3:
		var p := CLOUD if hint == "bun" else GALPI
		var r := 95 + 8*cos(time*6)
		draw_arc(p,r,0,TAU,80,Color(1,.99,.84,.95),5,true)
		for i in 6:
			twinkle(p+Vector2.from_angle(i*TAU/6+time*.65)*r,14.0,GOLD)
	if age("miss") < .36:
		draw_arc(misses,5+age("miss")*72,0,TAU,32,Color(1,.97,.79,.85-2.3*age("miss")),2.5,true)

func _environment() -> void:
	var stars := [Vector2(124,78),Vector2(220,39),Vector2(383,81),Vector2(462,76),Vector2(557,38),Vector2(711,34),Vector2(837,75),Vector2(989,48),Vector2(1095,77),Vector2(1234,39)]
	for i in stars.size():
		var phase := maxf(0,cos(time*2.2+i*4.2))
		glow(stars[i],27,phase)
		twinkle(stars[i],10*phase)
	glow(Vector2(1095,330),81,1.2+.34*sin(time*14)+.32*cos(time*8))
	glow(Vector2(283,162),92,1.1+.27*sin(time*2))
	for i in 12:
		var t := fposmod(time*.5+i*.3819,1.0)
		var pos := Vector2(1090+sin(i*3.2+t*3)*42,350-t*80)
		draw_circle(pos,2*sin(t*PI),Color(1,.93,.51,.85),true,-1,true)
	_steam(Vector2(930,330),.35,1.2,1.0)

func _steam(origin: Vector2, scale_factor: float, speed: float, opacity: float) -> void:
	for j in 3:
		var a := fposmod(time*.47*speed+j*.335,1.0)
		var pts := PackedVector2Array()
		for k in 18:
			var t := k/17.0
			var y := a*130+t*62
			var x := sin(t*4.1+time*2+j*2.2)*(.4+t)*17+(j-1)*18
			pts.append(origin+Vector2(x,-y+13)*scale_factor)
		var alpha := pow(sin(a*PI),.8)*opacity
		draw_polyline(pts,Color(1,.97,.85,alpha*.19),scale_factor*13,true)
		draw_polyline(pts,Color(1,1,.97,alpha*.58),scale_factor*5,true)

func _baker() -> void:
	var s := age("surprise")
	var knead := fposmod(time,4.9)
	var push := smoothstep(.05,.45,knead)*(1-smoothstep(.63,1.0,knead))
	push += smoothstep(1.16,1.55,knead)*(1-smoothstep(1.69,2.3,knead))
	var top := Vector2(640,509)
	var h := 312+3*sin(time*2.4)-push*18
	var pose := "knead" if push>.67 or (knead>3.71 and knead<3.85) else "morak"
	var width := (246 if pose=="knead" else 235)+push*4
	var rot := .009*sin(time*1.7)
	var caught := s >= 0 and s < 1.12
	if caught:
		pose = "shock"
		h = 320 + 32*sin(minf(1,s/.42)*PI)
		width = 251
		top.y -= 10
		rot = .07*sin(16*s)*exp(-2.1*s)
	oval(Vector2(641,502),Vector2(114,16),SHADOW)
	place(pose,top,Vector2(width,h),rot,Color.WHITE,Vector2(.5,1))
	if caught:
		# His dough stays on the board when he throws his hands in the air.
		place("dough",Vector2(640,476),Vector2(204,66+7*exp(-s*6)*sin(30*s)))
		twinkle(Vector2(512,262),14*sin(s*PI/1.12),GOLD)
	if push > .82 and not caught:
		for sign_x in [-1,1]:
			for i in 4:
				draw_circle(Vector2(640+sign_x*(101+i*9),468-(i%3)*7+4*cos(time*14+i)),3,Color(1,1,.86,.83),true,-1,true)
	_steam(top-Vector2(0,h-10),.37,1,.75)
	hit("baker",Rect2(522,183,236,327))

func _props() -> void:
	var t := age("steam")
	var lift := smoothstep(.04,.43,t)*(1-smoothstep(1.36,1.83,t))
	var rattle := sin(45*t)*exp(-t*3.4)
	oval(Vector2(115,535),Vector2(101,17),SHADOW)
	var s := Vector2(116+rattle*7,539)
	place("pot",s-Vector2(0,78),Vector2(191,156))
	if lift>.01:
		_steam(s-Vector2(0,109),1.1,1.5,lift)
	var lid := s-Vector2(0,143+lift*97)
	place("lid",lid,Vector2(190,103),-.16*lift+rattle*.04)
	_steam(lid-Vector2(0,36),.79,1,.96-.74*lift)
	burst(STEAM-Vector2(0,110),t*.85,88,7)
	hit("steam",Rect2(15,323,204,219))
	var a := age("leaves")
	var wobble := sin(a*18)*exp(-a*3)
	oval(Vector2(1163,543),Vector2(72,13),SHADOW)
	art("plant",Vector2(1164,545),203+absf(wobble)*11,.012*sin(time*1.6)+wobble*.25,Color.WHITE,Vector2(.5,1))
	if a < 1.8:
		for i in 7:
			var p := POT+Vector2(sin(i*3.7+a*2.1)*85,-75-a*(60+i*15)+i*10)
			_flower(p,(1-a/1.8)*11,a*3+i)
	hit("leaves",Rect2(1069,321,190,227))

func _flower(p: Vector2, radius: float, turn: float) -> void:
	for k in 5:
		draw_circle(p+Vector2.from_angle(turn+k*TAU/5)*radius*.7,radius*.51,WHITE,true,-1,true)
	draw_circle(p,radius*.45,GOLD,true,-1,true)

func _bun() -> void:
	var d := age("bun")
	var walking := (found & 1)!=0 and d<1.68
	var foot := CLOUD+Vector2(0,46)
	var game_pose := "cloud"
	var h := 103.0
	var rot := 0.0
	if walking:
		var k := d/1.68
		var peak := sin(minf(1.0,d/.7)*PI)
		var hurry := maxf(0,k-.32)/.68
		foot.x += sin(hurry*TAU)*88*(1 if step_count%2 else -1)
		foot.y -= peak*137 + absf(sin(hurry*PI*4))*33
		game_pose = "run" if d<.71 or int(d*10)%2==0 else "cloud"
		rot = sin(hurry*PI*5)*.22-.27*peak
		h = 111 + 5*cos(d*25)
	else:
		var f := fposmod(time+.2,5.6)
		var bounce := sin(minf(1,f/.58)*PI)
		foot.y -= 14*bounce
		h += 2*sin(time*3.1)+5*bounce
		rot = .06*sin(time*2.3)+.13*bounce
	oval(Vector2(foot.x,512),Vector2(66,10),SHADOW)
	art(game_pose,foot,h,rot,Color.WHITE,Vector2(.5,1))
	if not walking and fposmod(time,3.6) > 3.42:
		draw_set_transform(foot,rot)
		for x in [-.15,.18]:
			var pos := Vector2(x,-.43)*h
			draw_circle(pos,5.0,Color("ffdda8"),true,-1,true)
			draw_arc(pos+Vector2(0,-2),4,.3,2.84,8,INK,2.1,true)
		draw_set_transform(ZERO)
	burst(CLOUD,d,116)
	hit("bun",Rect2(281,397,151,134))
	if walking:
		hit("bun",center_box(foot-Vector2(0,54),Vector2(134,107)))

func _galpi() -> void:
	var d := age("galpi")
	if not (found & 2) or d<.14:
		var wiggle := smoothstep(.0,.4,sin(time*2.6))
		var h := 105.0+cos(time*3)*2+wiggle*5
		if d<.14: h -= d*95
		var pos := Vector2(GALPI.x,518)
		oval(pos,Vector2(71,11),SHADOW)
		_ribbon(pos+Vector2(0,-19),wiggle)
		art("feet",pos,h+10,.03*sin(time*7)*wiggle,Color.WHITE,Vector2(.5,1))
	else:
		var excited := second_hop or d > 1.28
		var jump_t := clampf((d-.14)/.64,0,1)
		var leap := sin(PI*jump_t)
		var settle := sin(clampf((d-.78)/.3,0,1)*PI)
		var cheer := sin(clampf((d-1.28)/.53,0,1)*PI)
		var p := Vector2(GALPI.x,524 - 92*leap - 53*cheer)
		var h := 166.0+sin(time*3)*2+leap*14-14*settle
		var pose := "caught"
		if leap>.1 or cheer>.1:
			pose = "happy" if excited else "up"
			p.x -= 19
			h -= 13
		var rot := sin(d*29)*exp(-maxf(d-.75,0)*3)*.064 +.024*sin(time*2.7)
		oval(Vector2(GALPI.x,513),Vector2(63-leap*17,10),SHADOW)
		art(pose,p,h,rot,Color.WHITE,Vector2(.5,1))
		burst(GALPI-Vector2(0,62),d-.14,148)
		if d>2.3 and fposmod(d,5.4) > 4.2:
			twinkle(Vector2(984,382),10*sin((fposmod(d,5.4)-4.2)*PI/1.2),WHITE)
		hit("galpi",center_box(p-Vector2(0,85),Vector2(143,170)))
	hit("galpi",Rect2(849,391,154,197))

func _ribbon(start: Vector2, wag: float) -> void:
	# Sample a tapered cloth strip. Its base stays tucked under the roll, the tip lags.
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for i in 25:
		var u := i/24.0
		var x := 17*sin(4.7*u)+pow(u,1.6)*(9+wag*16)*sin(time*5-2*u)
		var p := start+Vector2(x,75*u)
		var half_width := Vector2(15+u*2.6,2.5*cos(u*4.7))
		a.append(p-half_width)
		b.append(p+half_width)
	var edge := b.duplicate()
	edge.reverse()
	var vertices := a.duplicate()
	vertices.append((a[-1]+b[-1])*.5-Vector2(0,11))
	vertices.append_array(edge)
	draw_colored_polygon(vertices,Color("e64724"))
	vertices.append(vertices[0])
	draw_polyline(vertices,Color("80381d"),2.6,true)
	draw_polyline(b,Color(1,.66,.25,.68),2,true)
	draw_line(a[17].lerp(b[17],.1),a[17].lerp(b[17],.35),IVORY,2,true)
	draw_line(a[17].lerp(b[17],.59),a[17].lerp(b[17],.85),IVORY,2,true)

func _breadcrumbs() -> void:
	for i in 37:
		var f := fposmod(time*(.047+(i%4)*.016)+i*.76,1)
		var pt := Vector2(194+fposmod(i*149.6,820.0)+sin(time+i)*13,531-410*f)
		var alpha := (.39+.27*cos(time*2+i))*sin(f*PI)
		draw_circle(pt,1.4+i%3*.49,Color(1,.97,.78,alpha),true,-1,true)

