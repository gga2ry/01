extends Node2D
## A pair of newsprint leaves anchored at the reader's wrist in artwork space.
const GARDEN := preload("res://game/postcards/garden.png")
const HAND := preload("res://game/postcards/bakery/art/frog_hand.png")
const INK := Color("582f30")
const RUST := Color("bc5033")
const TYPE := Color("88584b")
const STOCK := Color("fff0d4")
const WIDTH := 88.
const HEIGHT := 108.

func _rule(x:float,y:float,length:float,weight:float=1.3,tint:Color=TYPE) -> void:
    draw_line(Vector2(x,y),Vector2(x+length,y+.28),tint,weight,true)

func _columns(top:float, rows:int) -> void:
    for j in 2:
        for i in rows:
            var end := 32. - ((j*7 + i*5) % 6)
            _rule(8+j*38,top+i*4,end-6. if i==rows-1 else end)

func _loaf(at:Vector2) -> void:
    draw_set_transform_matrix(_page * Transform2D(-.35,at))
    draw_rect(Rect2(-14,-7,28,14),Color("f9c35b"))
    for x in [-14,14]:
        draw_circle(Vector2(x,0),7,Color("f9c35b"),true,-1,true)
        draw_arc(Vector2(x,0),7,PI*.5*x/14,-PI*.5*x/14 if x>0 else -1.5*PI,14,INK,2,true)
    for x in [-9,0,9]:
        draw_line(Vector2(x+2,-6),Vector2(x-2,0),RUST,2.8,true)
    _rule(-14,-7,28,2,INK)
    _rule(-14,7,28,2,INK)
    draw_set_transform_matrix(_page)

func _story() -> void:
    _rule(7,9,73,2.5,INK)
    _rule(7,13,73,1.,INK)
    draw_circle(Vector2(40,45),26,Color("f3d2a5"),true,-1,true)
    # Anonymous long-necked bread thief, with two small ossicones.
    var cut := PackedVector2Array([Vector2(62,73),Vector2(57,49),Vector2(54,40),
        Vector2(48,35),Vector2(36,34),Vector2(32,38),Vector2(26,42),
        Vector2(21,40),Vector2(20,36),Vector2(28,29),Vector2(34,23),
        Vector2(44,23),Vector2(49,20),Vector2(55,20),Vector2(51,26),
        Vector2(60,30),Vector2(66,38),Vector2(71,53),Vector2(76,73)])
    draw_colored_polygon(cut,INK)
    draw_polyline(cut,INK,1.2,true)
    for x in [36,43]:
        draw_line(Vector2(x,25),Vector2(x-1,19),INK,2.6,true)
        draw_circle(Vector2(x-1,19),2.35,INK,true,-1,true)
    draw_line(Vector2(33,30),Vector2(38,30),STOCK,1.8,true)
    _loaf(Vector2(27,45))
    _rule(7,74,73,2,INK)
    _columns(81,6)

func _question() -> void:
    _rule(8,9,72,3,INK)
    _rule(8,14,72)
    _columns(20,3)
    draw_arc(Vector2(45,60),25,-.15,TAU-.3,32,RUST,1.8,true)
    draw_arc(Vector2(44,60),23,.25,3.4,22,Color(RUST,.62),1.2,true)
    var line := PackedVector2Array([Vector2(34,53),Vector2(36,47),Vector2(41,44),
        Vector2(49,44),Vector2(54,47),Vector2(55,53),Vector2(53,57),
        Vector2(46,61),Vector2(44,64),Vector2(44,68)])
    draw_polyline(line,INK,5.1,true)
    for pt in line:
        draw_circle(pt,2.4,INK,true,-1,true)
    draw_circle(Vector2(44,75),3.4,INK,true,-1,true)
    _columns(92,3)

var _page := Transform2D.IDENTITY

func _print(origin:Vector2, across:Vector2, down:Vector2, image:String, shade:float=0.) -> void:
    _page = Transform2D(across/WIDTH,down/HEIGHT,origin)
    draw_set_transform_matrix(_page)
    var edge := PackedVector2Array([Vector2.ZERO,Vector2(43,.75),Vector2(WIDTH,0),
        Vector2(WIDTH,HEIGHT),Vector2(36,HEIGHT-1.1),Vector2(0,HEIGHT),Vector2.ZERO])
    var outline := edge.slice(0,-1)
    draw_colored_polygon(outline,STOCK)
    match image:
        "clue": _story()
        "question": _question()
        "garden":
            var box := Rect2(5,5,78,97)
            draw_texture_rect(GARDEN,box,false)
            draw_rect(box,TYPE,false,1.2,true)
        "type":
            _rule(8,8,72,2.2,INK)
            _columns(14,6)
            _rule(8,40,72)
            _loaf(Vector2(44,53))
            _rule(8,68,72)
            _columns(74,8)
    if shade>0:
        draw_colored_polygon(outline,Color(INK,shade))
    draw_polyline(edge,INK,1.9,true)
    draw_set_transform(Vector2.ZERO)

func paint(stage:int,age:float) -> void:
    if stage!=1 and stage!=2:
        return
    var opening := smoothstep(0.,.82,age) if stage==1 else 1.
    var turn := smoothstep(.13,1.42,age) if stage==2 else 0.
    var lift := sin(PI*turn)
    var wave := sin(PI*opening)
    var seam := Vector2(521,1129).lerp(Vector2(535,1106),opening)
    seam += Vector2(2,-6)*wave + Vector2(1,-5)*lift
    var left := Vector2(38,4).lerp(Vector2(78,-18),opening)
    var right := Vector2(39,-28).lerp(Vector2(84,-24),opening)
    right.y -= 6*wave
    var down := Vector2(-39,96).lerp(Vector2(-18,113),opening)
    _print(seam-left,left,down,"clue",.06)
    if turn>0:
        _print(seam,right,down,"type",.09*lift)
    # On crossing the fold the printed surface turns away and its reverse appears.
    var edge := right.lerp(-left,.5-.5*cos(turn*PI)) + Vector2(0,-27)*lift
    var width := edge.cross(down)/down.length()
    if absf(width)<3:
        draw_line(seam+edge,seam+edge+down,INK,1.6,true)
    elif width>0:
        _print(seam,edge,down,"question",.17*lift)
    else:
        _print(seam+edge,-edge,down,"garden",.14*lift)
    draw_line(seam,seam+down,INK,2.1,true)
    draw_texture(HAND,Vector2(400,1070))
