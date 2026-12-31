extends Node2D

## Boulangerie's kitchen. All artwork coordinates relative to the window.
const PLATE = preload("res://game/postcards/bakery/art/baker_plate.png")
const BAKER = preload("res://game/postcards/bakery/art/baker_body.png")
const HEAD = preload("res://game/postcards/bakery/art/baker_head.png")
const RUNNER = preload("res://game/postcards/bakery/art/baker_runner.png")
const BASE := Vector2(220,266)
var jacket := ArrayMesh.new()
var uv := PackedVector2Array()
var indices := PackedInt32Array()
const PEN := Color("#492121")

func _prepare_grid() -> void:
    for y in range(30):
        for x in range(40):
            uv.append(Vector2(75+x*5,65+y*5)/Vector2(320,292))
            if x<39 and y<29:
                var i:int = x+y*40
                indices.append_array([i,i+1,i+40, i+1,i+41,i+40])

func _knead(push:float, lift:float, peek:float, shift:Vector2, pivot:float) -> void:
    # Hand flattens dough against a locked counter. Shoulder follows,
    # bottom edge of the apron is pinned under the window sill.
    if uv.is_empty():
        _prepare_grid()
    var pts := PackedVector2Array()
    for u in uv:
        var p := u*Vector2(320,292)
        var torso := 1.0-smoothstep(95,175,p.y)
        var hand := (1.0-smoothstep(143,187,p.x)) * (1.0-smoothstep(147,151,p.y)) * smoothstep(84,122,p.y)
        var loaf := 1.0-smoothstep(100,135,p.x)
        var pos := Vector2(-4.4*push+5*peek,3*push-3*peek-lift)*torso
        var arm := Vector2(-7.5*push+2*peek,(3+6*loaf)*push-lift*3)
        arm.y *= 1.0-smoothstep(119,146,p.y)
        pos = pos.lerp(arm,hand)
        # The twist starts in his upper back. Left hand and waist stay planted.
        var shoulder := smoothstep(119,219,p.x) * (1.-smoothstep(80,135,p.y))
        pos += shift*shoulder
        pos.x += 6.5*pivot*smoothstep(128,163,p.x)*(1.-smoothstep(163,221,p.x))*(1.-smoothstep(101,135,p.y))
        pts.append(p+pos)
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_TEX_UV]=uv
    arrays[Mesh.ARRAY_VERTEX]=pts
    arrays[Mesh.ARRAY_INDEX]=indices
    jacket.clear_surfaces()
    jacket.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    draw_mesh(jacket,BAKER)

func _dash(t:float) -> void:
    # A furtive lateral run alternates with playing dead.
    var freeze := smoothstep(7.88,8.17,t)-smoothstep(10.16,10.45,t)
    var phase := TAU*t/15.0
    var x := 126.0+15.5*sin(phase*2+.6)
    x=lerpf(x,136.0,freeze)
    var floor_y := 264.0-(x-126.0)*.079
    var gait := 26*phase
    var jump := absf(sin(gait))*(1-freeze)
    var center := Vector2(x,floor_y-38-3.4*jump+17*freeze)
    draw_set_transform(BASE+Vector2(x,floor_y),-.07,Vector2(1,.16))
    draw_circle(Vector2.ZERO,24.0+freeze*9.0,Color(0.45,.14,.065,.23))
    draw_set_transform(BASE)
    for side in [-1,1]:
        var stride : float = side*cos(gait)*(1-freeze)
        var back := maxf(0,side*sin(gait))*(1-freeze)
        var hip := center+Vector2(side*11,12)
        var heel := Vector2(x+side*9+stride*10,floor_y-2-7.2*back)
        heel.x += freeze*side*7
        var knee := hip.lerp(heel,.46)+Vector2(3+3*back,2)
        var toe := heel+Vector2(6,-1-4*back)
        for w in [4.8,2.0]:
            var c := PEN if w>3 else Color("#eab889")
            draw_line(hip,knee,c,w,true)
            draw_circle(knee,w*.5,c)
            draw_line(knee,heel,c,w,true)
        draw_line(heel,toe,Color("#5a2425"),4.2,true)
        draw_circle(heel,2,PEN)
        draw_circle(toe,2,PEN)
    var size := Vector2(1+freeze*.25,.97+.05*jump-.37*freeze)
    draw_set_transform(BASE+center,.04*sin(gait)*(1-freeze),size)
    draw_texture(RUNNER,Vector2(-126,-224))
    draw_set_transform(BASE)

func paint(t:float) -> void:
    var beat := TAU*t/15.0
    var peek := smoothstep(7.8,8.26,t)-smoothstep(9.76,10.28,t)+1.2*(smoothstep(12.16,13.15,t)-smoothstep(13.56,14.41,t))
    var pause := smoothstep(7.56,7.99,t)-smoothstep(10.12,10.72,t)+smoothstep(11.98,12.49,t)-smoothstep(14.,14.45,t)
    var crest := 14*beat+.34*sin(5*beat)
    var push := (1.0-pause)*(.37-.62*cos(crest)+.07*cos(2*crest))-.2*pause
    var lift := sin(crest)*(1-pause)
    draw_set_transform(BASE)
    draw_texture(PLATE,Vector2.ZERO)
    var weight := _weight(t)
    var pivot := weight.x
    var load := weight.y
    var thrust := weight.z
    var shift := _shift(weight)
    _throw(t,shift)
    var turn := smoothstep(8.12,8.31,t)-smoothstep(9.75,9.94,t)
    turn += smoothstep(12.06,12.32,t)-smoothstep(13.78,14.09,t)
    var right := turn>.5
    var anchor := Vector2(172-4.4*push+36*turn+5*peek,79+3*push-3*peek-lift-6*turn)
    anchor += .92*shift
    var width := 1.0-.20*sin(turn*PI)
    var theta := -.069*push-.05*lift-.25*turn+.048*turn*sin((t-8.27)*5.5)
    theta += .23*load-.17*thrust+.13*(smoothstep(13.2,13.46,t)-smoothstep(13.57,13.84,t))
    if turn>0.0:
        var center := Vector2(anchor.x-17,anchor.y+8.0)
        draw_circle(center,19.0,PEN,true,-1,true)
        draw_circle(center,17.5,Color("#f4bd9e"),true,-1,true)
    draw_set_transform(BASE+anchor,theta,Vector2(-width if right else width,1))
    draw_texture(HEAD,Vector2(-172,-79))
    if right:
        draw_set_transform(BASE+anchor,theta)
        if absf(t-9.22)<.068:
            draw_line(Vector2(20,-4),Vector2(24,-4),PEN,1.5,true)
        else:
            draw_circle(Vector2(22,-4),1.5,PEN,true,-1,true)
        draw_line(Vector2(19,-9),Vector2(24,-9),PEN,1.3,true)
    draw_set_transform(BASE)
    _knead(push,lift,peek,shift,pivot)
    # Flecks of flour kicked up by each downstroke.
    var puff_time := fposmod(crest-2.48,TAU)
    if puff_time<1.93 and pause<.3:
        for j in range(4):
            var travel := puff_time*.52
            var f := Vector2(93+6*j-travel*8,122-(j%2)*2-sin(travel*PI)*(9+3*j))
            draw_circle(f,(.9+.24*(j%2))*sin(travel*PI),Color("#fffbec"),true,-1,true)
    _dash(t)
    draw_set_transform(Vector2.ZERO)

const NEW_ROLL:=preload("res://game/postcards/bakery/art/Roll.png")
const SKIN := Color("#f7bc9a")
const LINEN := Color("#fce6d8")
const HOT := 12.9
const LAND := 13.46
const TRAY := Vector2(594,422)

func _patch(path:PackedVector2Array, tint:Color, width:float=1.5)->void:
    draw_colored_polygon(path,tint)
    var outline := path.duplicate()
    outline.append(outline[0])
    draw_polyline(outline,PEN,width,true)

func _throw(t:float,shift:Vector2)->void:
    # The hand starts behind the torso carrying a fresh roll. The elbow
    # turns out before the wrist starts its quick upward flick.
    if t<=11.93 or t>=14.32: return
    var arm := _pose(t,shift)
    var shoulder := arm[0]
    var elbow := arm[1]
    var palm := arm[2]
    var hinge := arm[3].x
    var reach := arm[3].y
    # Long soft, rolled ivory shirt sleeve on the outside of his right shoulder.
    var axis := elbow-shoulder
    draw_set_transform(shoulder,axis.angle(),Vector2(axis.length()/36.,1))
    _patch([Vector2(-9,-6),Vector2(-4,-13),Vector2(4,-16),Vector2(13,-16),
            Vector2(21,-14),Vector2(33,-12),Vector2(36,9),Vector2(22,14),
            Vector2(10,16),Vector2(-1,15),Vector2(-10,7)],LINEN,1.7)
    draw_line(Vector2(22,-13),Vector2(27,-9),Color("#b97f62"),.94,true)
    draw_line(Vector2(19,14), Vector2(23,8),Color("#a57260"),1.12,true)
    # A continuous outline runs from the elbow into the palm.
    var ink := Color("#ebad8f")
    draw_set_transform(elbow,hinge,Vector2(maxf(.05,reach),1))
    _patch([Vector2(-10,-2),Vector2(-8,-8),Vector2(-2,-11),Vector2(8,-11),
            Vector2(19,-10),Vector2(34,-7),Vector2(39,-6),Vector2(42,6),
            Vector2(34,7),Vector2(20,9),Vector2(9,11),Vector2(2,11),
            Vector2(-5,9),Vector2(-9,5)],SKIN,1.6)
    for j in 3:
        draw_line(Vector2(11+4*j,6),Vector2(12+4*j,8),Color("#c87e60"),.8,true)
    for i in range(27):
        var pt := Vector2(-2+fposmod(i*9.11,31),6.5*sin(i*7.25))
        draw_circle(pt,.40+.18*cos(i*3.56),ink,true,-1.,true)
    draw_set_transform(elbow,axis.angle())
    _patch([Vector2(-10,-13),Vector2(-6,-15),Vector2(-3,-15),Vector2(-2,-9),
            Vector2(-1,-2),Vector2(-2,12),Vector2(-6,14),Vector2(-10,14),
            Vector2(-9,2)],Color("#fff0df"))
    draw_set_transform(palm,hinge*.43-.06)
    _patch([Vector2(-13,-5),Vector2(-7,-9),Vector2(-1,-13),Vector2(2,-13),
            Vector2(4,-9),Vector2(13,-12),Vector2(17,-10),Vector2(17,-6),
            Vector2(13,-1),Vector2(7,4),Vector2(0,7),Vector2(-12,7)],SKIN)
    draw_line(Vector2(-13,-4),Vector2(-13,4),SKIN,4.1,true)
    draw_line(Vector2(7,-1),Vector2(15,-6),Color("#9e5547"),1.1,true)
    draw_line(Vector2(6,-5),Vector2(15,-10),Color("#9e5547"),1.1,true)
    draw_line(Vector2(3,-9),Vector2(0,-5),PEN,1.2,true)
    if t<LAND:
        var center := palm+Vector2(0,-19)
        var spin := arm[4].x
        if t>=HOT:
            var u := (t-HOT)/(LAND-HOT)
            var release := _pose(HOT,_shift(_weight(HOT)))
            var launch := release[2]+Vector2(0,-19)
            center = launch.lerp(TRAY,u)-Vector2(0,302*u*(1.0-u))
            spin = lerpf(release[4].x,TAU-.03,u)
        draw_set_transform(center,spin,Vector2(1.1,1.15))
        draw_texture(NEW_ROLL,Vector2(-25,-17))
    draw_set_transform(BASE)

func _pose(t:float,shift:Vector2)->PackedVector2Array:
    var out := smoothstep(12.05,12.65,t)
    var pull := smoothstep(13.30,14.16,t)
    var reach := out-pull
    var snap := smoothstep(12.63,13.08,minf(t,HOT))+.108*smoothstep(HOT,13.016,t)
    snap *= 1.-smoothstep(13.02,13.66,t)
    var dip := smoothstep(12.31,12.68,t)-smoothstep(12.68,12.99,t)
    var shoulder := Vector2(453,355)+shift
    var elbow := shoulder+Vector2(-22+52*reach+7*snap,22+3*reach-8*snap)
    var hinge := 1.12*(1.0-reach)+.21*reach+.34*dip-.98*snap
    var wrist := elbow+Vector2(35*reach,0).rotated(hinge)
    var palm := wrist+Vector2(11,0).rotated(hinge*.43)
    return [shoulder,elbow,palm,Vector2(hinge,reach),Vector2(.035+.16*dip-.1*snap,0)]

func _weight(t:float)->Vector3:
    var pivot := smoothstep(12.10,12.56,t)-smoothstep(13.64,14.24,t)
    var load := smoothstep(12.22,12.69,t)-smoothstep(12.69,12.96,t)
    var thrust := smoothstep(12.7,12.975,t)-smoothstep(13.02,13.62,t)
    return Vector3(pivot,load,thrust)

func _shift(w:Vector3)->Vector2:
    return Vector2(3*w.x-4*w.y+8*w.z,3*w.y-8*w.z)
