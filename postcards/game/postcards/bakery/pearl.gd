extends Node2D
## The original linework supplies both lips of the shell, the skates and
## the tail. Animated fragments are sampled in the same space as the scene.
const REST := Vector2(352,1330)
const PICK := Vector2(631,1218)
const STREET := preload("res://game/postcards/bakery/art/Street.png")
const PRINT := preload("res://game/postcards/noon.png")
const HINGE := Vector2(812,1188)
const INK := Color("643b44")
const TOP := [
	698,1162,700,1156,709,1150,715,1144,727,1136,739,1131,751,1126,
	778,1123,786,1125,794,1130,801,1132,807,1140,818,1149,821,1158,826,1164,
	825,1174,829,1183,825,1190,813,1195,803,1195,811,1189,819,1187,816,1182,
	801,1176,789,1169,778,1165,765,1159,747,1154,731,1155,722,1152,
	709,1158,705,1164,712,1170,710,1175,703,1172,698,1167]
const LOWER := [
	698,1181,700,1177,707,1178,716,1171,724,1170,732,1175,746,1176,754,1180,
	760,1181,769,1178,779,1181,789,1179,811,1180,810,1187,797,1199,
	790,1204,773,1209,759,1212,736,1210,726,1206,713,1199,706,1192,699,1186]
const FEET := [
	726,1204,719,1217,706,1223,698,1229,696,1234,698,1238,695,1245,699,1249,
	707,1248,711,1250,717,1249,719,1244,722,1247,728,1246,732,1241,731,1234,
	735,1230,732,1225,732,1219,736,1208,773,1208,781,1213,780,1216,782,1220,
	777,1231,780,1233,779,1238,781,1242,790,1242,791,1235,796,1236,801,1234,
	803,1230,810,1229,813,1223,808,1217,811,1215,809,1211,804,1213,791,1208,790,1203]
const FACE := [732,1176,735,1167,741,1161,749,1157,756,1156,764,1159,
	770,1164,781,1166,784,1179,778,1184,750,1186]
const TAIL := [281,1321,293,1325,304,1329,318,1336,328,1340,341,1342,
	347,1345,350,1350,348,1354,344,1357,335,1357,322,1353,311,1349,296,1341,283,1330]

func _path(numbers:Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0,numbers.size(),2):
		p.append(Vector2(numbers[i],numbers[i+1]))
	return p

func _fragment(outline:Array, pivot:=Vector2.ZERO, turn:=0.0, shift:=Vector2.ZERO, bend:=0.0) -> void:
	var p := _path(outline)
	var uv := PackedVector2Array()
	for i in p.size():
		uv.append(p[i]/STREET.get_size())
		var local := p[i]-pivot
		p[i] = pivot+shift+local.rotated(turn+bend*clampf(local.x/65.0,0,1))
	draw_polygon(p,PackedColorArray([Color.WHITE]),uv,STREET)

func _patch(outline:Array, dest:Rect2, sample:Rect2, strength:float) -> void:
	var p := _path(outline)
	var uv := PackedVector2Array()
	for v in p:
		uv.append((sample.position+(v-dest.position)/dest.size*sample.size)/STREET.get_size())
	draw_polygon(p,PackedColorArray([Color(1,1,1,strength)]),uv,STREET)

func _behind_shell(lift:float, trip:float) -> void:
	# The gap above and below the shell is a short piece of the pavement
	# immediately to its left. Leave the shadow on the cobbles in place.
	_patch([696,1153,707,1148,725,1133,746,1124,778,1121,792,1126,804,1131,
		819,1146,829,1162,830,1187,820,1197,804,1198,782,1209,
		747,1203,711,1202,695,1183],
		Rect2(695,1120,137,95),Rect2(613,1100,80,77),smoothstep(0,0.09,maxf(lift,trip)))
	if trip>0:
		var k := smoothstep(0,0.06,trip)
		_patch([693,1188,729,1179,816,1185,809,1210,817,1218,816,1228,804,1233,784,1233,771,1227,
			739,1229,694,1240],Rect2(690,1180,126,60),Rect2(617,1192,75,52),k)
		_patch([693,1238,737,1231,736,1244,719,1251,696,1251],
			Rect2(692,1228,46,24),Rect2(740,1235,26,14),k)
		_patch([775,1231,808,1229,793,1244,777,1245],
			Rect2(775,1227,41,19),Rect2(742,1234,24,13),k)

func _star(p:Vector2, r:float, color:Color) -> void:
	if r<1.35: return
	var points := PackedVector2Array()
	for i in 8:
		points.append(p + Vector2.from_angle(i*PI/4)*Vector2(.68,1.0)*r*(.23 if i%2 else 1.0))
	draw_colored_polygon(points,color)

func _bead(p:Vector2, t:float, s:float, height:float, shine:float) -> void:
	if s<=0.005: return
	if height>=0:
		var shadow := clampf(1.0-height/140.0,0,1)*smoothstep(1178,1215,p.y+height)
		draw_set_transform(p+Vector2(5,height+17),-0.12,Vector2(22,5)*s)
		draw_circle(Vector2.ZERO,1,Color(.36,.23,.35,0.35*shadow),true,-1,true)
	draw_set_transform(p,0,Vector2.ONE*s)
	draw_circle(Vector2.ZERO,20.5,Color("714456"),true,-1,true)
	# Rose, lilac and cool blue reflected light under a fine ink rim.
	draw_circle(Vector2.ZERO,18.5,Color("9f87bc"),true,-1,true)
	draw_circle(Vector2(-.9,-1.1),17.2,Color("ecc6df"),true,-1,true)
	draw_circle(Vector2(-1.8,-3),15.0,Color("b7e4ee"),true,-1,true)
	draw_circle(Vector2(-3,-5),12.6,Color("f2f6fa"),true,-1,true)
	draw_arc(Vector2.ZERO,16.7,0.12,1.16,14,Color("fff2ce"),2.35,true)
	var spin := (p.x-REST.x)/24.0
	draw_circle(Vector2.from_angle(spin)*13,2.4,Color("fffced"),true,-1,true)
	draw_circle(Vector2(-9,-8),4.8,Color.WHITE,true,-1,true)
	draw_circle(Vector2(-2,-12),2.1,Color.WHITE,true,-1,true)
	_star(Vector2(12,-12),10*shine,Color("fffcec"))
	draw_set_transform(Vector2.ZERO)
	var flash := maxf(0,cos(t*4.1))*shine
	_star(p+Vector2(23,-19),s*12*flash,Color("b05f26"))
	_star(p+Vector2(23,-19),s*8*flash,Color("ffe983"))

func _shell_inside(d:Vector2, lift:float) -> void:
	# Both valves have their own shaded, rounded interior. As the lid
	# hinges open the viewer can see through the narrowing gap between them.
	var lip := _path([706,1166,707,1156,719,1149,748,1145,777,1153,804,1166,
		820,1182,815,1189,782,1189,743,1182,718,1176,710,1173])
	var uv := PackedVector2Array()
	for i in lip.size():
		var p := lip[i]
		uv.append((Vector2(714,1159)+(p-Vector2(706,1145))*Vector2(.134,.21))/STREET.get_size())
		lip[i]=HINGE+(p-HINGE).rotated(lift*.42)+d
	draw_polygon(lip,PackedColorArray([Color.WHITE]),uv,STREET)
	draw_polyline(lip.slice(7),INK,1.8,true)
	var bowl := [707,1180,717,1171,747,1167,776,1169,793,1172,812,1182,805,1193,761,1198,729,1192]
	var ground := _path(bowl)
	for i in ground.size(): ground[i]+=d
	var lining := PackedVector2Array()
	for v in ground:
		lining.append((Vector2(715,1159)+(v-d-Vector2(707,1167))*Vector2(.12,.25))/STREET.get_size())
	draw_polygon(ground,PackedColorArray([Color.WHITE]),lining,STREET)
	draw_polyline(ground.slice(0,6),INK,1.8,true)
	_fragment(TOP,HINGE,lift*.42,d)
	_fragment(FACE,Vector2.ZERO,0,d)
func _shell(lift:float, trip:float, tilt:float, print_pop:float, catch_size:float, t:float) -> void:
	if lift<=0 and trip<=0 and print_pop<=0: return
	_behind_shell(lift,trip)
	var anchor := Vector2(712,1242)
	var pos := Vector2(-4*trip,-3*trip)
	draw_set_transform(anchor+pos,tilt)
	var d := -anchor
	# Pivot the trip around the leading skate to keep its wheels grounded.
	_fragment(FEET,Vector2.ZERO,0,d)
	_shell_inside(d,lift)
	draw_set_transform(Vector2.ZERO)
	if catch_size>0: _bead(Vector2(748,1165),t,catch_size,-1,1.0)
	if print_pop>0.06:
		var center := Vector2(755,1176-84*print_pop)
		draw_set_transform(center,0.11*print_pop,Vector2.ONE*print_pop)
		draw_rect(Rect2(-38,-47,81,100),Color(.22,.12,.2,.34))
		draw_rect(Rect2(-40,-50,80,100),Color("fffae8"))
		draw_rect(Rect2(-40,-50,80,100),INK,false,1.85,true)
		draw_texture_rect(PRINT,Rect2(-35,-45,70,87),false)
		draw_set_transform(Vector2.ZERO)
		_star(center+Vector2(51,-27)*print_pop,print_pop*(9+3*sin(t*11)),Color("de9738"))
		_star(center+Vector2(-54,-37)*print_pop,print_pop*10,Color("d8882e"))
	draw_set_transform(anchor+pos,tilt)
	_fragment(LOWER,Vector2.ZERO,0,d)
	draw_set_transform(Vector2.ZERO)

func _ticks(p:Vector2, angle:float, pulse:float) -> void:
	if pulse<0.01: return
	for i in 3:
		var axis := Vector2.from_angle(angle+(i-1)*0.48)
		var start := p + axis*(9.0+6.0*pulse)
		draw_line(start,start+axis*pulse*(17 if i==1 else 11),Color("8a5041"),2.8,true)

func _swish(t:float) -> void:
	var amount := smoothstep(0,.105,t)-2.37*smoothstep(.105,.245,t)+1.56*smoothstep(.245,.48,t)-.19*smoothstep(.48,.67,t)
	if absf(amount)<.001: return
	_patch([282,1321,309,1329,326,1337,346,1341,352,1347,352,1358,335,1360,
		313,1353,294,1342,294,1337,280,1328],Rect2(280,1320,73,43),Rect2(361,1328,61,32),smoothstep(0,.11,absf(amount)))
	_fragment(TAIL,Vector2(281,1325),.07*amount,Vector2.ZERO,.15*amount)

func _hop(a:Vector2,b:Vector2,f:float,h:float,t:float) -> void:
	var y := 4.0*f*(1.0-f)*h
	_bead(a.lerp(b,f)-Vector2(0,y),t,1,y,0.50)

func paint(stage:int, age:float) -> void:
	var t := maxf(0.0,age)
	if stage==1:
		var lift := smoothstep(.05,.22,t)*(1-smoothstep(.31,.61,t))
		var trip := smoothstep(0,.19,t)*(1-smoothstep(.25,.64,t))
		var angle := -.123*trip+.052*sin(PI*smoothstep(.27,.62,t))
		_shell(lift,trip,angle,0.0,0.0,t)
		_ticks(Vector2(716,1118),-2.25,sin(PI*smoothstep(.06,.43,t)))
		var a := Vector2(728,1160)
		var b := Vector2(547,1257)
		var c := Vector2(430,1317)
		if t<.20: _bead(a,t,smoothstep(.12,.20,t),-1,.7)
		elif t<.84: _hop(a,b,(t-.20)/.64,126,t)
		elif t<1.23: _hop(b,c,(t-.84)/.39,46,t)
		elif t<1.47: _hop(c,Vector2(374,1328),(t-1.23)/.24,15,t)
		else:
			var f := clampf((t-1.47)/.26,0,1)
			_bead(Vector2(374,1328).lerp(REST,f*(2-f)),t,1,0,1)
	elif stage==2:
		_swish(t)
		_ticks(Vector2(335,1323),-2.24,sin(PI*smoothstep(.17,.43,t)))
		var b := Vector2(536,1237)
		var c := Vector2(604,1220)
		if t<.18: _bead(REST,t,1,0,1)
		elif t<.71: _hop(REST,b,(t-.18)/.53,75,t)
		elif t<.92: _hop(b,c,(t-.71)/.21,14,t)
		else:
			var f := clampf((t-.92)/.16,0,1)
			_bead(c.lerp(PICK,f*(2-f)),t,1,0,1)
	elif stage==3:
		var lift := smoothstep(.23,.60,t)-.58*(smoothstep(.68,.82,t)-smoothstep(.87,1.04,t))
		var reveal := 1.055*smoothstep(.92,1.245,t)-.055*smoothstep(1.245,1.35,t)
		var caught := 1.0-smoothstep(.72,.88,t) if t>=.72 else 0.0
		_shell(lift,0,0,reveal,caught,t)
		if t<.72: _hop(PICK,Vector2(748,1165),t/.72,118,t)
