extends Node2D
## Paper and ink drawn in device-independent units. The drawing and hit map share a layout.
const INK := Color("513832")
const RED := Color("e95440")
const CREAM := Color("fff9e8")
const AQUA := Color("27877c")
const SKY := [Color("b6ddcf"), Color("f6d5b1"), Color("f4c4ce")]
const PEN := preload("ink/wordmark.svg")
const MAIL := preload("ink/mail.svg")
const TILE := preload("ink/tile.svg")
const STAMP := preload("ink/postage.svg")
const ICONS := preload("ink/controls.svg")
const WRITING := preload("res://assets/fonts/gaegu-Gaegu-Bold.ttf")
const LETTERS := preload("res://assets/fonts/jua-Jua-Regular.ttf")
const ZERO := Vector2.ZERO
const TITLES := ["오늘도 줄 서는 빵집", "식빵 정원의 오후", "한낮의 빵집"]
const PAPER := [Color("ffd276"),Color("8ec9e0"),Color("f79a87")]
const TARGETS := preload("targets.gd")

var bounds := Vector2(414,800)
var center := bounds*.5
var ink_scale := 1.0
var sky: Color = SKY[0]
var sheet := Rect2()
var mat := Rect2()
var tilt := 0.
var slide := 0.
var deck := 0
var cards: Array[int] = [0]
var zones := {}
var pressed := ""
var hover := ""
var elapsed := 0.0
var base := Node2D.new()
var card_width := 0.
var spacing := 0.
var open_amount := 0.
var fold := 0.
var side_tray := false

func _backdrop() -> void:
	base.draw_rect(Rect2(ZERO,bounds),sky)
	var tile_size := Vector2(214,186)
	# Tile the flat pastel paper, leaving the painting completely untouched.
	for x in ceili(bounds.x/tile_size.x)+1:
		for y in ceili(bounds.y/tile_size.y)+1:
			base.draw_texture_rect(TILE,Rect2(Vector2(x,y)*tile_size-Vector2(30,19),tile_size),false,Color(1,1,1,.26-.13*open_amount))
	var pos := mat.get_center()
	var size := mat.size
	var drop := (1.-open_amount)
	var shadow := Vector2(3,5)
	if drop>.01:
		for i in range(cards.size()-1,0,-1):
			var rel := Vector2(-2.0 if i==2 else 5.0,2*i)*drop
			var layers := -.036*(1.-open_amount)+drop*(-.074 if i==2 else .115)
			var u := size*Vector2(.99,.98)
			var stack := pos-Vector2(slide,0)
			base.draw_set_transform(stack+rel+shadow,layers)
			_plate(base,u,Color(INK,.94*drop),6,0)
			base.draw_set_transform(stack+rel,layers)
			_plate(base,u,Color(PAPER[cards[(cards.find(deck)+i)%cards.size()]],drop),6,2.0*drop)
	base.draw_set_transform(pos+shadow*(1.-fold),tilt)
	_plate(base,size,Color(INK,.85*(1.-fold)),4,0)
	base.draw_set_transform(pos,tilt)
	_plate(base,size,CREAM,4,2.15*(1.-fold))
	base.draw_set_transform(ZERO)

# Rounded corners with slightly uneven long edges, like a stack of cut card.
func _plate(canvas: CanvasItem, size: Vector2, color: Color, r: float, outline: float) -> void:
	var h := size*.5
	var shape := PackedVector2Array()
	for k in 4:
		var a := PI+k*PI*.5
		var corner := Vector2.from_angle(a+PI*.25).sign()*(h-Vector2.ONE*r)
		for j in 7:
			shape.append(corner+Vector2.from_angle(a+PI*j/12.0)*r)
		var wobble := Vector2.from_angle(a+PI*.5)
		var edge := wobble*h
		var tangent := Vector2(wobble.y,-wobble.x)*(h-Vector2.ONE*r)
		shape.append(edge+tangent*.4+wobble*.65)
		shape.append(edge-tangent*.32-wobble*.4)
	canvas.draw_colored_polygon(shape,color)
	if outline>.12:
		shape.append(shape[0])
		canvas.draw_polyline(shape,Color(INK,color.a),outline,true)

func _words(s: String, at: Vector2, px: int, color := INK, font: Font=WRITING) -> void:
	var size := px*2
	var width := font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	# The node can be downscaled on phones. Oversample the ink edges for desktop.
	var offset := Vector2(-width,(font.get_ascent(size)-font.get_descent(size)))*.5
	draw_set_transform(at,0,Vector2(.5,.5))
	draw_string(font,offset,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)
	draw_set_transform(ZERO)

func _box(point: Vector2, size: Vector2) -> Rect2:
	return Rect2(point-size*.5,size)

func _name_at(at: Vector2) -> String:
	var keys := zones.keys()
	keys.reverse()
	for id in keys:
		if zones[id].has_point(at): return id
	return ""

func _dip(id: String) -> float:
	return 3.0 if id==pressed else (-2.0 if id==hover else 0.0)

func _icon(icon: int, at: Vector2, width: float, flip := false) -> void:
	draw_set_transform(at,0,Vector2(-1 if flip else 1,1))
	draw_texture_rect_region(ICONS,_box(ZERO,Vector2.ONE*width),Rect2(icon*192,0,192,192))
	draw_set_transform(ZERO)

func _button(id: String, icon: int, at: Vector2, width: float, flip := false) -> void:
	var hit := maxf(55,width+7)
	zones[id] = _box(at,Vector2.ONE*hit)
	_icon(icon,at+Vector2(0,_dip(id)),width,flip)

func _postmark(at: Vector2, radius: float, stamped: bool) -> void:
	var c := Color("bf3427") if stamped else Color(INK,.66)
	draw_set_transform(at,-.244,Vector2.ONE*radius/25)
	for k in [20,25]:
		draw_arc(ZERO,k,.09,TAU,64,c,1.7,true)
	if stamped:
		draw_polyline([Vector2(-12,0),Vector2(-4,9),Vector2(13,-10)],c,4.,true)
	else:
		for k in [-1,0,1]:
			var points := PackedVector2Array()
			for i in 32:
				points.append(Vector2(-55+i*1.52,k*6.0+sin(i*.29)*2.3))
			draw_polyline(points,c,1.5,true)
	draw_set_transform(ZERO)

func _done_mark(at: Vector2, scale_factor := 1.) -> void:
	draw_circle(at,13*scale_factor,CREAM,true,-1,true)
	draw_circle(at,10.8*scale_factor,AQUA,true,-1,true)
	draw_polyline([at+Vector2(-5,0)*scale_factor,at+Vector2(-1,4)*scale_factor,at+Vector2(6,-4)*scale_factor],CREAM,2.7*scale_factor,true)

func _gallery(muted: bool, marked: bool, resumed: bool) -> void:
	var h := spacing
	var head := center-Vector2(0,h*.367)
	var far := minf(bounds.x*.5-35,h*.61)
	_button("sound",3 if muted else 2,Vector2(center.x+far,43),34)
	if cards.size()>1:
		var meter := Vector2(center.x-far,43)
		draw_set_transform(meter,-.15)
		draw_texture_rect(STAMP,_box(ZERO,Vector2(29,33)),false)
		draw_set_transform(ZERO)
		_words("%d장"%cards.size(),meter+Vector2(35,2),24)
	draw_texture_rect(MAIL,_box(head-Vector2(84,-1),Vector2(54,54)),false)
	draw_texture_rect(PEN,_box(head+Vector2(27,0),Vector2(152,45)),false)
	for i in 3:
		var v := Vector2.from_angle(-.65+i*.54)
		draw_line(head+Vector2(108,-11)+v*4,head+Vector2(108,-11)+v*(12 if i!=1 else 15),CREAM,3,true)
	var pos := mat.get_center()
	var hw := mat.size.x*.5
	var hh := mat.size.y*.5
	var side := minf(bounds.x*.5-27,hw+53)
	var entry := "이어 보기" if resumed else ("다시 보기" if marked else "그림 열기")
	if deck!=0: entry = "그림 감상"
	if cards.size()>1:
		_button("prev",0,center-Vector2(side,5),43)
		_button("next",0,center+Vector2(side,-5),43,true)
	zones["picture"] = mat
	# The legend and the corner stamp rotate with the same sheet as the artwork.
	var label := pos+Vector2(0,hh-23).rotated(tilt)
	draw_set_transform(label,tilt,Vector2(.5,.5))
	var title: String = TITLES[deck]
	var width := WRITING.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,50).x
	draw_string(WRITING,Vector2(-width*.5+19,15),title,HORIZONTAL_ALIGNMENT_LEFT,-1,50,INK)
	var number := Vector2(-hw*2+46,-1)
	draw_circle(number,24,Color("fce1c8"),true,-1,true)
	draw_arc(number,24,.0,TAU,40,Color("cc5036"),2.6,true)
	if deck==0:
		draw_string(WRITING,number+Vector2(-16,10),"01",0,-1,33,Color("b9452c"))
	else:
		_star(number,17,RED)
	draw_set_transform(ZERO)
	var at := pos+Vector2(hw-15,-hh+21).rotated(tilt)
	draw_set_transform(at,tilt+.18)
	draw_texture_rect(STAMP,_box(ZERO,Vector2(51,57)),false)
	draw_set_transform(ZERO)
	_postmark(at+Vector2(-12,10),21.,marked)
	var bottom := center+Vector2(0,h*(.405 if side_tray else .37))
	if cards.size()==1: bottom.y -= 15.
	for j in cards.size():
		if cards.size()==1: break
		var i := cards[j]
		var p := (bottom-Vector2(0,50))+Vector2((j-(cards.size()-1)*.5)*31,0)
		zones["dot%d"%i] = _box(p,Vector2(30,34))
		draw_circle(p,5.5 if i==deck else 4.2,RED if i==deck else Color(INK,.31),true,-1,true)
		if i==deck: draw_arc(p,5.5,0,TAU,28,INK,1.35,true)
	zones["open"] = _box(bottom,Vector2(166,58))
	var q := bottom+Vector2(0,_dip("open"))
	var b := Vector2(156,51)
	draw_set_transform(bottom+Vector2(2,4),-.017)
	_plate(self,b,INK,24,0)
	draw_set_transform(q,-.017)
	_plate(self,b,RED.lightened(.05) if hover=="open" else RED,24,2.25)
	draw_set_transform(ZERO)
	_words(entry,q+Vector2(-16,0),22,CREAM,LETTERS)
	_icon(7,q+Vector2(49,-1),27)

func _play_controls(mask: int, marked: bool, hint: int, until: float, note: String, age: float) -> void:
	if fold>.96:
		# The tab stays off the canvas whenever the viewport has spare margin.
		var tab := Vector2(center.x,bounds.y-7)
		draw_set_transform(tab)
		_plate(self,Vector2(58,28),CREAM,12,2)
		draw_polyline([Vector2(-8,-3),Vector2(0,-8),Vector2(8,-3)],INK,2.7,true)
		draw_set_transform(ZERO)
		zones["fold"] = _box(tab,Vector2(92,64))
		return
	if fold>.03: return
	var top := 48. if side_tray else minf(48,mat.position.y*.5)
	var inset := minf(center.x-36,mat.size.x*.5+73. if side_tray else mat.size.x*.5-22.)
	_button("back",1,Vector2(center.x-inset,top),41)
	if deck!=0:
		_button("fold",5,Vector2(center.x+inset,top),42)
		if not side_tray: _words(TITLES[deck],Vector2(center.x,top),25)
		return
	_button("reset" if mask==7 else "hint",6 if mask==7 else 4,Vector2(center.x+inset,top),42)
	if not side_tray:
		var showing_note := age < 1.65 and note!=""
		_words(note if showing_note else TITLES[deck],Vector2(center.x,top),25,AQUA if showing_note else INK)
	var bar := Vector2(320,78)
	var at := Vector2(center.x,(mat.end.y+bounds.y)*.5-1)
	if side_tray:
		bar = Vector2(88,317)
		at = Vector2(center.x+inset,bounds.y*.5+26)
	var low := at+Vector2(2,4)
	draw_set_transform(low)
	_plate(self,bar,INK,22,0.)
	draw_set_transform(at)
	_plate(self,bar,CREAM,22,2.2)
	draw_set_transform(ZERO)
	var axis := Vector2.DOWN if side_tray else Vector2.RIGHT
	for j in 3:
		var p := at+axis*(-113+j*81)
		var id := "slot%d"%j
		zones[id] = _box(p,Vector2(79,72))
		var v := p+Vector2(0,_dip(id))
		if j==hint or hover==id: draw_circle(v,32,Color("fce5b1"),true,-1,true)
		TARGETS.draw_icon(self,j,v,69 if j==0 else 55)
		if mask & (1<<j): _done_mark(p+Vector2(21,18))
	var mid := at+axis*83
	var cross := Vector2(-axis.y,axis.x)
	for z in [-16,-8,0,8,16]:
		draw_line(mid+cross*z,mid+cross*(z+4),Color("d8b496"),1.8,true)
	_button("fold",5,at+axis*120,40)
	if marked:
		_postmark(at+axis*(-146)+cross*(-29),20.,true)
	if hint>=0:
		var aim: Vector2 = sheet.position+TARGETS.point(hint)*sheet.size.x/1122.
		var radius := 33.+5.*cos(until*6.)
		for j in 11:
			var a := TAU*j/11.+until*.33
			draw_arc(aim,radius,a,a+.36,9,CREAM,6.5,true)
			draw_arc(aim,radius,a,a+.36,9,RED,3.2,true)
	if side_tray and age<1.7 and note!="":
		var pos := Vector2(center.x,mat.position.y+34)
		var width := maxf(142,WRITING.get_string_size(note,0,-1,23).x+50)
		var lift := smoothstep(.0,.18,age)-smoothstep(1.43,1.7,age)
		if lift<.02: return
		pos.y += 12.*(1.-lift)
		draw_set_transform(pos)
		_plate(self,Vector2(width,40),Color(CREAM,lift),19,1.8)
		draw_set_transform(ZERO)
		_words(note,pos,23,Color(INK,lift))

func _star(pos: Vector2, r: float, color: Color) -> void:
	if r<1.5: return
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(pos+Vector2.from_angle(i*PI/5.-1.65)*r*(1. if i%2==0 else .51))
	draw_colored_polygon(pts,color)

# The little print on the paper / shell grows into a physical keepsake.
func _special(texture: Texture2D, which: int, origin: Vector2, age: float, alpha: float) -> void:
	var entry := 1.-pow(1.-clampf(age/.72,0.,1.),3.)
	var v := entry*alpha
	var w := minf(bounds.x*.734,spacing*.423)
	var size := Vector2(w,w*texture.get_height()/texture.get_width())
	var paper := size+Vector2(26,62)
	var at := origin.lerp(center,entry)-Vector2(0,24.*sin(entry*PI))
	var turn := lerpf(-.23,.036 if which==2 else -.036,entry)
	var scale_factor := (.145+entry*.855)*(.93+alpha*.07)
	draw_rect(Rect2(ZERO,bounds),Color("39212a",.68*v))
	draw_set_transform(at+Vector2(3,6),turn,Vector2.ONE*scale_factor)
	_plate(self,paper,Color(INK,.82*alpha),6,0.)
	draw_set_transform(at,turn,Vector2.ONE*scale_factor)
	_plate(self,paper,Color(CREAM,alpha),6,2.)
	draw_texture_rect(texture,_box(Vector2(0,-18),size),false,Color(1.,1.,1.,alpha))
	var title: String = TITLES[which]
	var width := WRITING.get_string_size(title,0,-1,26).x
	draw_string(WRITING,Vector2(-width*.5,paper.y*.5-16),title,0,-1,26,Color(INK,alpha))
	for sign_x in [-1.,1.]:
		_star(Vector2(sign_x*(w*.5-20),paper.y*.5-24),9.,Color(RED,alpha))
	draw_set_transform(ZERO)
	if v>.05:
		var k := smoothstep(.23,.84,age)*alpha
		var head := center-Vector2(0,paper.y*.5+54)
		if absf(head.y-mat.position.y)<34. and mat.position.y>=75.:
			head.y = mat.position.y-35.
		_words("특별 엽서를 발견했어요!",head+Vector2(1,2),31,Color(INK,k*.85))
		_words("특별 엽서를 발견했어요!",head,31,Color(CREAM,k))
		for j in 14:
			var angle := j*TAU/14.-.25
			var dir := Vector2.from_angle(angle)
			var q := center+dir*(paper*.5+Vector2(17,20))/maxf(absf(dir.x),absf(dir.y))
			if absf(q.x-center.x)<115: continue
			var spread := smoothstep(.1,1.2,age)
			q += dir*10.*spread+Vector2(0,sin(age*2.+j)*4.)
			q.x = clampf(q.x,14.,bounds.x-14.)
			_star(q,(6.+(j%3)*2.)*k,Color(Color("ffcf60") if j%2 else Color("fff4d2"),k))
		var pos := center+Vector2(0,paper.y*.5+59)
		if k>.98:
			zones["keep"] = _box(pos,Vector2(174,62))
			zones["keepsake"] = _box(center,paper)
		draw_set_transform(pos+Vector2(1,4))
		_plate(self,Vector2(154,50),Color(INK,k),22,0.)
		draw_set_transform(pos+Vector2(0,_dip("keep")))
		_plate(self,Vector2(154,50),Color(RED,k),22,2)
		draw_set_transform(ZERO)
		_words("간직하기",pos+Vector2(0,_dip("keep")),23,Color(CREAM,k),LETTERS)
