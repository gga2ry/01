extends RefCounted
## Three independently indexed brass collars. All sampling and input use the
## same centre on the painting, including when scaled to the touch viewport.
const PLATE := Rect2(160,90,1344,756)
const ORIGIN := Vector2(822,465)
const SCALE := PLATE.size / Vector2(1672,941)
const CENTER := PLATE.position + ORIGIN*SCALE
const RADII := [124,255,380]
const START := [5,7,6]
const STEP := TAU / 8.0
const CRANK := Rect2(667,316,406,312)
const LID = preload("res://rooms/cinema_tin.gdshader")
var g
var cover: TextureRect
var angles: Vector3

func _init(game):
	g=game

func detail():
	var table=g._photo(g.canvas,"tin_open",PLATE)
	table.mouse_filter=Control.MOUSE_FILTER_STOP
	var opened=g.state.get("tin_open",false)
	if not g.has_item("crank") and not g.state.get("wound",false):
		var shadow=g.item("crank",Rect2(CRANK.position+Vector2(6,11),CRANK.size))
		shadow.self_modulate=Color("#08172580")
		if opened:
			g.pickup("crank","crank",CRANK)
		else:
			g.item("crank",CRANK)
	if opened: return
	cover=g._photo(g.canvas,"tin",PLATE)
	cover.pivot_offset=CENTER-PLATE.position
	var mat=ShaderMaterial.new()
	mat.shader=LID
	mat.set_shader_parameter("center",ORIGIN)
	mat.set_shader_parameter("radii",Vector3(RADII[0],RADII[1],RADII[2]))
	cover.material=mat
	var rings:Array=g.state.get("rings",START)
	# Smallest disc last, so each point belongs to exactly one active button.
	for i in [2,1,0]:
		angles[i]=rings[i]*STEP
		var points=PackedVector2Array()
		for edge in 96:
			points.append(CENTER+Vector2.from_angle(TAU*edge/96.)*RADII[i]*SCALE)
		var half=Vector2.ONE*RADII[i]*SCALE
		var button=g.hotspot(g.canvas,Rect2(CENTER-half,half*2),_turn.bind(i,1),
			"Ring"+str(i),"action",points)
		button.mouse_force_pass_scroll_events=false
		button.gui_input.connect(_scroll.bind(i))
		button.mouse_entered.connect(mat.set_shader_parameter.bind("focus_ring",i))
		button.mouse_exited.connect(mat.set_shader_parameter.bind("focus_ring",-1))
	mat.set_shader_parameter("angles",angles)

func _scroll(event:InputEvent,i:int):
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP: _turn(i,-1)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: _turn(i,1)

func _turn(i:int,direction:int):
	if g.busy or g.state.get("tin_open",false): return
	g.busy=true
	var rings:Array=g.state.get("rings",START).duplicate()
	rings[i]=posmod(rings[i]+direction,8)
	g.fx("button")
	var movement=cover.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	angles[i]+=direction*STEP
	movement.tween_property(cover.material,"shader_parameter/angles",angles,.19)
	await movement.finished
	g.state.rings=rings
	if rings==[0,0,0]:
		g.state.tin_open=true
		g.save()
		g.fx("accept")
		cover.material.set_shader_parameter("focus_ring",-1)
		await g.get_tree().create_timer(.4).timeout
		g.fx("drawer")
		var lift=cover.create_tween().set_trans(Tween.TRANS_SINE)
		lift.tween_property(cover,"scale",Vector2.ONE*1.04,.16)
		lift.tween_property(cover,"position",PLATE.position+Vector2(54,-185),.38)
		lift.parallel().tween_property(cover,"rotation",.16,.38)
		lift.parallel().tween_property(cover,"modulate:a",0.,.38)
		await lift.finished
		g.busy=false
		g.refresh()
	else:
		g.busy=false
		g.save()
