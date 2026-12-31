extends Node2D

# A small piece of acting in three beats, timed to the crumbs landing.
const BACK = preload("res://game/postcards/bakery/art/frog_back.png")
const COLLAR = preload("res://game/postcards/bakery/art/frog_collar.png")
const HEAD = preload("res://game/postcards/bakery/art/frog_head.png")
const BLINK = preload("res://game/postcards/bakery/art/frog_blink.png")
const PAPER = preload("res://game/postcards/bakery/art/frog_paper.png")
const PAPER_BACK = preload("res://game/postcards/bakery/art/frog_paper_back.png")
const STREET = preload("res://game/postcards/bakery/art/Street.png")
const HAND = preload("res://game/postcards/bakery/art/frog_hand.png")
const ORIGIN = Vector2(400,1070)
const PIVOT = Vector2(450,1129)
const INK = Color(0.30,0.145,0.135,0.92)

func _window(t:float, a:float, b:float, c:float, d:float) -> float:
	return smoothstep(a,b,t) * (1.0 - smoothstep(c,d,t))

func _lid(center:Vector2, radius:Vector2, tilt:float, opening:float, pupil_x:float) -> void:
	var vertices := PackedVector2Array()
	for k in 33:
		var u := k/32.0
		var h := sin(u*PI)
		var p := Vector2(-radius.x*cos(PI*u), -h*radius.y*opening)
		vertices.append(center + p.rotated(tilt))
	for k in 32:
		var u := 1.0 - k/32.0
		var p := Vector2(-radius.x*cos(PI*u), sin(u*PI)*radius.y*0.81)
		vertices.append(center + p.rotated(tilt))
	if opening >= 0.05:
		draw_colored_polygon(vertices,Color("fffaf0"))
		draw_circle(center + Vector2(pupil_x,-0.41*opening*radius.y), 2.0, INK,true,-1,true)
	vertices.append(vertices[0])
	draw_polyline(vertices,INK,1.36,true)

func _panel(xy:Vector2, delta:Vector2) -> Vector2:
	# Use the identical affine deformation on the cover and the internal hinge.
	return xy + delta * (1.62 - 1.77 * (xy.y - ORIGIN.y) / 160.0)

func _turn_page(p:float, delta:Vector2) -> void:
	if p<=0.0 or p>=1.0:
		return
	# Viewed from outside, the reader's right-hand stack is on screen left.
	# The leaf hinges along the INSIDE of the V, just behind the visible fold.
	var hinge := _panel(Vector2(522,1129.5),delta)
	var lift := sin(PI*p)
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	var count := 14
	for i in count+1:
		var u := float(i)/count
		var phi := PI*(p+0.070*(u-0.4)*lift)
		var across := 0.5-0.5*cos(phi)
		var turn := sin(phi)
		# The free corner travels toward the reader first, then settles onto
		# the other stack. The lower sheet always stays behind the cover.
		var reach := Vector2(485,1127).lerp(Vector2(558,1102),across)
		var shoulder := hinge.lerp(_panel(reach,delta),u)
		shoulder += Vector2(-4,-18)*turn*u + Vector2(0,-3)*sin(PI*u)*turn
		upper.append(shoulder)
		var lower_edge := Vector2(468,1168).lerp(Vector2(532,1156),across)
		lower.append(_panel(Vector2(507,1169).lerp(lower_edge,u),delta))
	var shade := smoothstep(0,0.11,p)*(1-smoothstep(0.89,1,p))
	for i in count:
		# Sample the real illustration's printed columns rather than a flat
		# solid fill. Split the strips through their edge-on pose.
		var quad := [upper[i],upper[i+1],lower[i+1],lower[i]]
		var uv := PackedVector2Array()
		for j in [i,i+1,i+1,i]:
			var f := float(j)/count
			var texel := Vector2(486,1131).lerp(Vector2(518,1134),f)
			if uv.size()>=2:
				texel += Vector2(-17,39)
			uv.append((texel-ORIGIN)/Vector2(180,160))
		var tone := 1.0-lift*(0.15-0.11*i/count)
		var tint := PackedColorArray([Color(tone,tone,tone,shade)])
		for tri in [[0,1,2],[2,3,0]]:
			var points := PackedVector2Array([quad[tri[0]],quad[tri[1]],quad[tri[2]]])
			if absf((points[1]-points[0]).cross(points[2]-points[0])) > 0.005:
				var coords := PackedVector2Array([uv[tri[0]],uv[tri[1]],uv[tri[2]]])
				draw_polygon(points,tint,coords,PAPER)
	draw_polyline(upper,Color(INK,shade*0.92),1.32,true)
	draw_line(upper[-1],lower[-1],Color(INK,shade*0.87),1.32,true)

# Expose the jacket under the moving cuff before drawing the paper over it.
func _sleeve(lift:float, push:float) -> void:
	if lift < 0.001: return
	var exposed := smoothstep(0.0,0.18,lift)
	var elbow := Vector2(426.5,1172.5)
	var cuff := _wrist(lift,push)+Vector2(10,-11.5).rotated(_tilt(lift,push))
	var arm := PackedVector2Array([elbow,cuff,Vector2(458,1175),Vector2(455,1195.8),Vector2(426,1192.4)])
	var texels := PackedVector2Array([Vector2(426,1175),Vector2(436,1175),Vector2(438,1176),Vector2(437,1191),Vector2(426,1191)])
	for i in texels.size(): texels[i] /= Vector2(STREET.get_size())
	draw_polygon(arm,PackedColorArray([Color(1,1,1,exposed)]),texels,STREET)
	draw_line(elbow,cuff,Color(INK,exposed),1.5,true)
	draw_line(Vector2(425.5,1192.3),Vector2(454,1195.8),Color(INK,exposed*0.94),1.65,true)

func _wrist(lift:float,push:float) -> Vector2:
	return Vector2(431+5.5*lift+6.25*push,1185-4.2*lift)

func _tilt(lift:float,push:float) -> float:
	return -0.30*lift+0.12*push

func _tuck(delta:Vector2, lift:float, push:float) -> void:
	if lift < 0.001:
		draw_texture(HAND,ORIGIN)
		return
	# Restore the margin only where the painted fingers used to cover it.
	var exposed := smoothstep(0.0,0.18,lift)
	var remap := PackedVector2Array()
	var uv := PackedVector2Array()
	for xy in [Vector2(461.25,1174),Vector2(470,1175),Vector2(465,1194.5),Vector2(454.15,1193.7)]:
		remap.append(_panel(xy,delta))
		uv.append(Vector2((89+0.32*(xy.x-452))/180.0,(59+0.086*(xy.y-1170))/160.0))
	draw_polygon(remap,PackedColorArray([Color(1,1,1,exposed)]),uv,PAPER)
	draw_line(remap[3],remap[0],Color(INK,exposed*0.94),1.65,true)
	draw_set_transform(_wrist(lift,push),_tilt(lift,push))
	draw_texture(HAND,ORIGIN-Vector2(431,1185))
	draw_set_transform(Vector2.ZERO)

func paint(t:float) -> void:
	var look := _window(t,7.93,8.54,9.94,10.50)
	var glance := _window(t,7.75,8.08,10.00,10.30)
	var pause := _window(t,8.19,8.48,8.48,8.99)
	var flip := smoothstep(10.58,11.50,t)
	var lift := _window(t,10.4,10.82,11.10,11.65)
	var push := _window(t,10.67,11.04,11.09,11.43)
	var rustle := 0.45*sin(PI*flip)+0.55*lift
	var breath := sin(TAU*t/5.0)
	var blink := false
	for at in [1.63,4.15,7.92,10.13,12.9]:
		if absf(t-at)<0.077:
			blink = true
	draw_texture(BACK,ORIGIN)
	draw_colored_polygon(PackedVector2Array([Vector2(421,1123),Vector2(454,1132),Vector2(460,1138),Vector2(475,1128),Vector2(465,1116),Vector2(442,1113)]),Color("ffe6bf"))
	draw_texture(COLLAR,ORIGIN)
	draw_polyline(PackedVector2Array([Vector2(454,1132),Vector2(456,1136),Vector2(460,1138),Vector2(463,1137),Vector2(475,1128),Vector2(468,1119)]),INK,1.6,true)
	var angle := -0.204*look - 0.031*pause + 0.012*breath + rustle*0.034
	draw_set_transform(PIVOT + Vector2(-2.7*look,-3.0*look+0.72*breath),angle)
	draw_texture(HEAD,ORIGIN-PIVOT)
	if blink or glance>0.24:
		draw_texture(BLINK,ORIGIN-PIVOT)
		if not blink:
			var shift := 2.6 - 3.25*glance
			_lid(Vector2(445,1095)-PIVOT,Vector2(9.1,7.0),-0.19,glance,shift)
			_lid(Vector2(476,1091.6)-PIVOT,Vector2(7.5,6.5),-0.14,glance,shift)
	draw_set_transform(Vector2.ZERO)
	draw_texture(PAPER_BACK,ORIGIN)
	draw_colored_polygon(PackedVector2Array([Vector2(507,1123),Vector2(519,1124),Vector2(519,1136),Vector2(504,1136)]),Color("845048"))
	draw_line(Vector2(519,1124),Vector2(519,1136),INK,1.5,true)
	draw_line(Vector2(506,1124),Vector2(504,1136),INK,1.4,true)
	var delta := Vector2(2.4*rustle,4.0*look-3.6*rustle+0.63*breath)
	var coords := PackedVector2Array()
	for xy in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
		coords.append(_panel(ORIGIN+xy*Vector2(180,160),delta))
	_sleeve(lift,push)
	_turn_page(flip,delta)
	draw_polygon(coords,PackedColorArray([Color.WHITE]),PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),PAPER)
	_tuck(delta,lift,push)
