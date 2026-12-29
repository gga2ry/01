extends Node2D
## Drawing primitives in the 1280 x 720 landscape illustration's coordinates.
const FONT = preload("res://assets/fonts/jua-Jua-Regular.ttf")
const PEN = preload("res://assets/fonts/gaegu-Gaegu-Bold.ttf")
const INK := Color("512e21")
const TEAL := Color("175755")
const MINT := Color("3c897b")
const RED := Color("c74531")
const GOLD := Color("ffbd43")
const IVORY := Color("fff5da")
const WHITE := Color("fffdf0")
const ZERO := Vector2.ZERO
const CANVAS := Rect2(0,0,1280,720)
const MID := Vector2(640,360)
const SHADOW := Color(0.26,0.1,0.025,0.22)
static var textures := {}
static var styles := {}

var time := 0.0
var hover := ""
var pressed := ""
var zones: Array[Dictionary] = []

func tex(key: String) -> Texture2D:
	if not textures.has(key):
		textures[key] = load("res://assets/art/" + key + ".png")
	return textures[key]

func place(key: String, at: Vector2, size: Vector2, angle := 0.0, tint := Color.WHITE, pivot := Vector2(0.5,0.5)) -> void:
	draw_set_transform(at,angle)
	draw_texture_rect(tex(key), Rect2(-size*pivot,size),false,tint)
	draw_set_transform(ZERO)

func art(key: String, at: Vector2, height: float, angle := 0.0, tint := Color.WHITE, pivot := Vector2(.5,.5)) -> void:
	var s := tex(key).get_size()
	place(key,at,s*(height/s.y),angle,tint,pivot)

func fit(key: String, at: Vector2, span: float, angle := 0.0, tint := Color.WHITE) -> void:
	var s := tex(key).get_size()
	place(key,at,s*(span/maxf(s.x,s.y)),angle,tint)

func lettering(words: String, at: Vector2, size: int, ink := INK, type: Font = FONT, edge := 0, rim := IVORY, angle := 0.0) -> void:
	if size <= 0:
		return
	var width := type.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var d := Vector2(-width * 0.5,(type.get_ascent(size) - type.get_descent(size)) * 0.5)
	draw_set_transform(at,angle)
	if edge:
		draw_string_outline(type,d,words,HORIZONTAL_ALIGNMENT_LEFT,-1,size,edge,rim)
	draw_string(type,d,words,HORIZONTAL_ALIGNMENT_LEFT,-1,size,ink)
	draw_set_transform(ZERO)

func center_box(at: Vector2, size: Vector2) -> Rect2:
	return Rect2(at-size*0.5,size)

func box(rect: Rect2, fill: Color, r := 20, line := 0, border := INK) -> void:
	var k := [r,line,fill,border]
	if not styles.has(k):
		var b := StyleBoxFlat.new()
		b.bg_color = fill
		b.set_corner_radius_all(r)
		b.corner_detail = 12
		b.set_border_width_all(line)
		b.border_color = border
		styles[k] = b
	draw_style_box(styles[k],rect)

func oval(p: Vector2, radius: Vector2, c: Color) -> void:
	draw_set_transform(p,0,Vector2(1,radius.y/radius.x))
	draw_circle(ZERO,radius.x,c,true,-1,true)
	draw_set_transform(ZERO)

func twinkle(p: Vector2, size: float, color := WHITE) -> void:
	if size < 0.35: return
	var points := PackedVector2Array()
	for i in 8:
		var dir := Vector2.from_angle(PI * i/4.0)
		points.append(p+dir*size*Vector2(.8,1)*(1.0 if i%2==0 else .34))
	draw_colored_polygon(points,color)

func hit(id: String, area: Rect2) -> void:
	zones.append({"id": id, "r": area})

func target(p: Vector2) -> String:
	for i in range(zones.size()-1,-1,-1):
		if zones[i].r.has_point(p):
			return zones[i].id
	return ""

func icon(id: String, key: String, p: Vector2, span := 70.0, muted := false) -> void:
	hit(id,center_box(p,Vector2.ONE*maxf(span+8,78)))
	var pushed := pressed == id
	var offset := 3.0 if pushed else (-2.0 if hover == id else 0.0)
	var q := p+Vector2(0,offset)
	var r := span*.5
	draw_circle(p+Vector2(0,5),r,SHADOW,true,-1,true)
	draw_circle(q,r,INK,true,-1,true)
	draw_circle(q,r-2.6,Color("edbd76"),true,-1,true)
	draw_circle(q+Vector2(0,-1.7),r-3.6,Color("ffe7a4") if hover == id else IVORY,true,-1,true)
	if key == "close":
		for sign_x in [-1,1]:
			var a := Vector2(sign_x,1)*11
			draw_line(q-a,q+a,INK,5,true)
			draw_circle(q-a,2.55,INK,true,-1,true)
			draw_circle(q+a,2.55,INK,true,-1,true)
	else:
		fit(key,q+Vector2(0,-1.5),span*.61,-.07 if hover==id else 0.0)
	if muted:
		draw_line(q+Vector2(-18,18),q+Vector2(18,-18),IVORY,8,true)
		draw_line(q+Vector2(-18,18),q+Vector2(18,-18),RED,5,true)

func button(id: String, caption: String, center: Vector2, width: float, height := 76.0, color := RED, key := "", size := 33) -> void:
	var rect := center_box(center,Vector2(width,height))
	hit(id,rect.grow(4))
	var down := pressed == id
	var lit := hover==id
	var light := color == IVORY
	var y := 4 if down else (-2 if lit else 0)
	var q := center + Vector2(0,y)
	var radius := int(height*0.46)
	var front := rect
	front.position.y += y
	box(Rect2(rect.position+Vector2(0,7),rect.size),SHADOW,radius)
	box(Rect2(rect.position+Vector2(0,4),rect.size),INK,radius)
	box(front,color.lightened(.09) if lit else color,radius,3)
	var border := INK if light else Color("ffe6b4")
	box(front.grow(-7),Color.TRANSPARENT,radius-7,1,Color(border,.65))
	if key:
		fit(key,q+Vector2(-width*.5+height*.61,0),height*.59,-.09)
		q.x += height*.26
	lettering(caption,q+Vector2(0,1),size,INK if light else WHITE)

func badge(pos: Vector2, radius := 17.0) -> void:
	draw_circle(pos,radius+2,WHITE,true,-1,true)
	draw_circle(pos,radius,MINT,true,-1,true)
	draw_polyline(PackedVector2Array([pos+Vector2(-.53,-.03)*radius,pos+Vector2(-.1,.35)*radius,pos+Vector2(.55,-.43)*radius]),WHITE,radius*.23,true)

func burst(center: Vector2, age: float, radius: float, count := 11) -> void:
	if age < 0 or age >= 1: return
	for i in count:
		var d := Vector2.from_angle(TAU * float(i)/count+.3)
		var q := center + d*radius*(.22 + .78*sqrt(age))*(1.0 - (i%3)*.11)
		q.y += age*age*34
		twinkle(q,(10 + i%3*4) * sin(PI*pow(age,.65)),WHITE if i%2 else GOLD)

func glow(p: Vector2, r: float, strength: float) -> void:
	for i in range(5,0,-1):
		draw_circle(p, r*i*.2, Color(1,.84,.31,.05*strength),true,-1,true)

