extends Node2D
## Postcard drawing coordinates stay in native 1122 x 1402 pixels, including taps.
const SIZE := Vector2(1122, 1402)
const PICTURES := [
    preload("res://game/postcards/bakery/art/Street.png"),
    preload("res://game/postcards/garden.png"),
    preload("res://game/postcards/noon.png")
]
const CAST := [
    preload("res://game/postcards/bakery/baker.gd"),
    preload("res://game/postcards/bakery/giraffe.gd"),
    preload("res://game/postcards/bakery/rain.gd"),
    preload("res://game/postcards/bakery/frog.gd")
]
const ROOSTS := [
    [Vector2(112, 980), Vector2(54, 870), Vector2(180, 1072), Vector2(850, 630), Vector2(1030, 772)],
    [Vector2(108, 961), Vector2(117, 888), Vector2(151, 1128), Vector2(1036, 423), Vector2(640, 1215)],
    [Vector2(87, 909), Vector2(175, 813), Vector2(340, 946), Vector2(915, 366), Vector2(871, 1150)]
]
const FLIGHT := 2.4
const FLASH := .69

var index := 0
var time := 0.0
var _running := true
var _actors: Array[Node2D] = []
var _overlay := Node2D.new()
var _secret := -1.0
var _sparks: Array[Dictionary] = []

func _ready() -> void:
    _overlay.draw.connect(_finishing_touches)
    add_child(_overlay)
    _refresh()

func select(which: int, secret: bool) -> void:
    index = clampi(which, 0, PICTURES.size()-1)
    time = 0.0
    _secret = FLIGHT if secret else -1.0
    _sparks.clear()
    if is_node_ready():
        _refresh()

func _refresh() -> void:
    if index == 0 and _actors.is_empty():
        for script in CAST:
            var actor: Node2D = script.new()
            add_child(actor)
            _actors.append(actor)
            actor.draw.connect(func(): actor.paint(time))
        move_child(_overlay, -1)
    for actor in _actors:
        actor.visible = index == 0
        actor.queue_redraw()
    _overlay.queue_redraw()
    queue_redraw()
    _update_clock()

func reveal_secret() -> void:
    if _secret < 0:
        _secret = 0.0 if _running else FLIGHT
        _overlay.queue_redraw()
        _update_clock()

func set_running(value: bool) -> void:
    _running = value
    _update_clock()

func react(at: Vector2) -> void:
    _sparks.append({"at":at, "age":0.0})
    _update_clock()

func _update_clock() -> void:
    set_process(_running and (index == 0 or not _sparks.is_empty() or (_secret >= 0 and _secret < FLIGHT)))

func _process(delta: float) -> void:
    if not is_visible_in_tree():
        return
    if index == 0:
        time = fposmod(time + delta, 15.0)
        for actor in _actors:
            actor.queue_redraw()
    if _sparks.is_empty() and (_secret < 0 or _secret >= FLIGHT):
        return
    if _secret >= 0:
        _secret = minf(_secret + delta, FLIGHT)
    for burst in _sparks:
        burst.age += delta
    while not _sparks.is_empty() and _sparks.front().age >= FLASH:
        _sparks.pop_front()
    _overlay.queue_redraw()
    _update_clock()

func _draw() -> void:
    draw_texture_rect(PICTURES[index], Rect2(Vector2.ZERO, SIZE), false)

func _finishing_touches() -> void:
    if _secret >= 0:
        for i in ROOSTS[index].size():
            _butterfly(i)
    for burst in _sparks:
        var u: float = burst.age / FLASH
        for j in 7:
            var a := j*TAU/7.0 + u*.32
            var p: Vector2 = burst.at + Vector2.from_angle(a)*(15+(1.-pow(1.-u,3))*(37+j%3*9))
            var s := sin(PI*u)*(.68+.16*(j%3))
            _overlay.draw_set_transform(p,a*.32,Vector2.ONE*s)
            var star := PackedVector2Array([Vector2(0,-14), Vector2(3,-3),Vector2(11,0),Vector2(3,3),Vector2(0,14),Vector2(-3,3),Vector2(-11,0),Vector2(-3,-3)])
            _overlay.draw_colored_polygon(star, Color("fff4ac"))
            star.append(star[0])
            _overlay.draw_polyline(star,Color("b35831"),1.6,true)

func _butterfly(i: int) -> void:
    # Each visitor alights on a different flower. The final pose is also the still postcard.
    var progress := clampf((_secret-.19*i)/1.55, 0., 1.)
    if progress <= 0.0:
        return
    var flight := 1.0-smoothstep(.0,1.,progress)
    var pos: Vector2 = ROOSTS[index][i]
    pos += flight*Vector2(86*sin(6*progress+i*3.1), 120-44*sin(progress*14+i))
    var size: float = [1.0,.63,.48,.7,.84][i] * smoothstep(0,.12,progress)
    var angle := .52*sin(i*2.5+1.6) + .44*flight*cos(7*progress)
    var flap := 1.0 - .79*absf(sin(29*progress))*sqrt(flight)
    var ink: Color = [Color("573138"),Color("76576b"),Color("112956")][index]
    var palette := [[Color("ff9b43"),Color("65cad1")],[Color("f39b72"),Color("a596df")],[Color("ff629d"),Color("1cd4ce")]]
    for side in [-1,1]:
        _overlay.draw_set_transform(pos,angle,Vector2(side*size*flap,size))
        var wing := PackedVector2Array([Vector2(0,2),Vector2(10,-18),Vector2(29,-32),Vector2(40,-35),Vector2(45,-30),Vector2(44,-17),Vector2(39,-5),Vector2(30,2),Vector2(34,9),Vector2(31,20),Vector2(23,26),Vector2(13,25),Vector2(2,12)])
        _overlay.draw_colored_polygon(wing,palette[index][i%2])
        if index != 2:
            wing.append(wing[0])
            _overlay.draw_polyline(wing,ink,2.0,true)
            _overlay.draw_line(Vector2(2,7),Vector2(30,2),ink,1.5,true)
        _overlay.draw_circle(Vector2(30,-17),7.2,ink,true,-1,true)
        _overlay.draw_circle(Vector2(31,-18),3.6,Color("fff9cd"),true,-1,true)
        _overlay.draw_circle(Vector2(21,14),5.4,Color("ffe488"),true,-1,true)
        _overlay.draw_polyline([Vector2(1,-7),Vector2(5,-18),Vector2(12,-23)],ink,2.1,true)
        _overlay.draw_circle(Vector2(12,-23),2.7,ink,true,-1,true)
    _overlay.draw_set_transform(pos,angle,Vector2.ONE*size)
    _overlay.draw_line(Vector2(0,-8),Vector2(0,17),ink,6.,true)
    _overlay.draw_circle(Vector2(0,-8),4.8,ink,true,-1,true)
