extends RefCounted
## The bird shows which eye to cover. With the ghost reflection gone, the
## lantern sends five pulses. The reply can be tapped without matching tempo.
const OPTICS = preload("res://rooms/cinema_beacon.gdshader")
const SIGNAL := [0,1,1,0,1]
const PLATE := Rect2(192,36,1280,720)
const GOLD := Color("#ffcb62")
var g
var glass:ShaderMaterial
var playback:Tween
var readout:Control
var trace:Control
var echo:Array

func _init(game):
	g=game

func detail():
	var lens=g._photo(g.canvas,"spyglass",PLATE)
	lens.mouse_filter=Control.MOUSE_FILTER_STOP
	glass=ShaderMaterial.new()
	glass.shader=OPTICS
	lens.material=glass
	if g.state.get("spyglass",false): return
	var focused=g.state.get("single_eye",false)
	if not focused:
		glass.set_shader_parameter("ghost",1.)
		g.txt(g.canvas,"가릴 눈",Rect2(659,777,346,100),36,g.CREAM,true).mouse_filter=Control.MOUSE_FILTER_STOP
		for i in 2:
			var x=536+i*592
			g.coin(g.canvas,"eye",x,829,_cover.bind(i),108)
		g.hotspot(g.canvas,Rect2(730,124,87,86),_cover.bind(0),"EyePatch")
		g.hotspot(g.canvas,Rect2(817,111,202,102),_cover.bind(1),"GoodEye")
		return
	echo.clear()
	readout=g.slab(g.canvas,Rect2(614,776,436,103),g.NAVY,Color("#8b724b"),23,4)
	readout.mouse_filter=Control.MOUSE_FILTER_STOP
	_draw_pulses()
	g.coin(g.canvas,"restart",380,827,_replay,88)
	g.hotspot(g.canvas,Rect2(683,355,212,110),_replay,"Beacon")
	for i in 2:
		var button=g.hotspot(g.canvas,Rect2(465+617*i,776,118,103),_answer.bind(i),"Reply"+str(i))
		var key=g.slab(button,Rect2(0,0,118,103),g.CREAM,GOLD,23,4)
		_mark(key,59,i,g.INK)
		g.hotspot(button,Rect2(0,103,118,51),_answer.bind(i),"ReplyLabel"+str(i))
		g.txt(button,"길게" if i else "짧게",Rect2(-20,104,158,50),29,g.CREAM,true)
		g._accent(button,key)
	_replay()

func _cover(i:int):
	if i==0:
		g.state.single_eye=true
		g.fx("click")
		g.refresh()
	else:
		g.fx("knock")
		var t=g.canvas.create_tween()
		t.tween_property(glass,"shader_parameter/ghost",2.,.18)
		t.tween_property(glass,"shader_parameter/ghost",1.,.27)

func _mark(parent,x:float,bit:int,hue:Color):
	var width=62. if bit else 23.
	return g.slab(parent,Rect2(x-width*.5,40,width,23),hue,g.INVISIBLE,12)

func _draw_pulses():
	for old in readout.get_children(): old.queue_free()
	for i in SIGNAL.size():
		var x=54+82*i
		if i<echo.size(): _mark(readout,x,echo[i],GOLD)
		else:
			var next=i==echo.size()
			g.slab(readout,Rect2(x-29,66,58,6 if next else 4),g.CREAM if next else Color("#837868"),g.INVISIBLE,2)

func _stop():
	if playback and playback.is_valid(): playback.kill()
	glass.set_shader_parameter("flash",0.)

func _replay():
	if g.busy: return
	_stop()
	echo.clear()
	_draw_pulses()
	# The meter measures a single transmission as it happens. Never leave
	# the answer on screen once the player starts tapping their reply.
	trace=g.slab(readout,Rect2(23,39,8,21),Color("#ffffff"),g.INVISIBLE,11)
	trace.modulate.a=0.
	playback=readout.create_tween()
	playback.tween_interval(.18)
	for i in SIGNAL.size():
		var bit=SIGNAL[i]
		playback.tween_callback(g.fx.bind("click",-11))
		playback.tween_callback(_pulse.bind(i))
		playback.tween_property(glass,"shader_parameter/flash",1.,.045)
		playback.tween_property(trace,"size:x",62. if bit else 23.,.72 if bit else .17).from(8.)
		playback.tween_property(glass,"shader_parameter/flash",0.,.075)
		playback.parallel().tween_property(trace,"modulate:a",0.,.075).from(1.)
		playback.tween_interval(.27)
	playback.tween_interval(2.3)
	playback.set_loops()

func _pulse(i:int):
	trace.position.x=23+82*i
	trace.size.x=8.
	trace.modulate.a=1.

func _answer(bit:int):
	if g.busy: return
	_stop()
	g.fx("button")
	echo.append(bit)
	_draw_pulses()
	glass.set_shader_parameter("reply",1.)
	readout.create_tween().tween_property(glass,"shader_parameter/reply",0.,.54 if bit else .18)
	if echo.size()<SIGNAL.size(): return
	g.busy=true
	await g.get_tree().create_timer(.42).timeout
	g.busy=false
	if echo==SIGNAL:
		g.puzzle.restore_color("spyglass")
	else:
		g.fx("knock")
		_replay()
