extends RefCounted
## One measured stroke per tap. Heat is retained indefinitely between strokes,
## so neither finger precision nor framerate affects when a batch pops.
const DIAL=preload("res://rooms/cinema_pop.gdshader")
const CUP=preload("res://rooms/cinema_pop_fill.gdshader")
const PANEL=Rect2(208,295,490,490)
const LEVELS=[0.,.48,.73,1.]
var g
var dial:ShaderMaterial
var cup:ShaderMaterial
var tub:Control

func _init(game):
	g=game

func _angle(heat:int):
	return deg_to_rad(15.8*(heat-5))

func detail():
	g.puzzle._plate("popcorn_cart")
	var meter=g._photo(g.canvas,"pop_meter",PANEL)
	dial=ShaderMaterial.new()
	dial.shader=DIAL
	meter.material=dial
	dial.set_shader_parameter("angle",_angle(g.state.get("pop_heat",0)))
	var bucket=g.puzzle.BUCKET
	var shade=g.item("popcorn",bucket)
	shade.self_modulate=Color("#160c0875")
	shade.pivot_offset=Vector2(124,322)
	shade.scale=Vector2(1.06,.109)
	shade.position.x+=22
	tub=g.item("popcorn",bucket)
	tub.pivot_offset=Vector2(124,322)
	cup=ShaderMaterial.new()
	cup.shader=CUP
	cup.set_shader_parameter("fill",LEVELS[g.state.get("pop_batch",0)])
	tub.material=cup
	for heat in [true,false]:
		var center=Vector2(347 if heat else 555,644)
		var path=PackedVector2Array()
		for i in 36:
			path.append(center+Vector2.from_angle(TAU*i/36.)*92.)
		g.hotspot(g.canvas,Rect2(center-Vector2(92,92),Vector2(184,184)),
			_stroke.bind(heat),"Heat" if heat else "Vent","action",path)

func _stroke(fire:bool):
	if g.busy or g.state.get("popped",false): return
	g.busy=true
	var heat:int=g.state.get("pop_heat",0)
	var target=clampi(heat+(3 if fire else -2),0,10)
	dial.set_shader_parameter("press",1. if fire else -1.)
	g.fx("button" if fire else "spritz",-7.)
	var t=tub.create_tween()
	t.tween_method(_needle,_angle(heat),_angle(target),.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_method(func(p): dial.set_shader_parameter("press",p),1. if fire else -1.,0.,.17)
	await t.finished
	if target>=4 and target<=6:
		var batch:int=g.state.get("pop_batch",0)
		g.fx("popcorn",-6.)
		var burst=tub.create_tween()
		burst.tween_method(func(p): cup.set_shader_parameter("fill",p),LEVELS[batch],LEVELS[batch+1],.39).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		burst.parallel().tween_property(tub,"rotation",.04,.07)
		burst.tween_property(tub,"rotation",0.,.12).set_trans(Tween.TRANS_BOUNCE)
		await burst.finished
		if batch==2:
			g.busy=false
			g.puzzle.cooked()
			return
		# Residual heat after the first burst, then cooling on venting.
		heat=target
		target=clampi(heat+(4 if batch==0 else -5),0,10)
		var drift=tub.create_tween()
		drift.tween_method(_needle,_angle(heat),_angle(target),.39).set_trans(Tween.TRANS_SINE)
		await drift.finished
		g.state.pop_batch=batch+1
	g.state.pop_heat=target
	g.save()
	g.busy=false

func _needle(angle:float):
	dial.set_shader_parameter("angle",angle)
