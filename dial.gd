extends "res://interface.gd"
## One wheel. Touch uses the project's mouse emulation, so a swipe cannot
## also trigger a tap when the finger lifts.
signal changed(value:int)

const STEP := 96.0
const DRAG_STEP := 64.0
var value:int
var strip:Control
var roll:Tween
var arrows:Array[Control]=[]
var pressed:=false
var dragged:=false
var anchor:Vector2

func _init(initial:int):
	value=initial
	size=Vector2(124,171)
	mouse_default_cursor_shape=CURSOR_POINTING_HAND
	mouse_filter=MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events=false
	slab(self,Rect2(Vector2.ZERO,size),Color("#201b20"),INVISIBLE,13)
	var window=box(self,Rect2(0,37,124,STEP))
	window.clip_contents=true
	strip=box(window,Rect2(0,0,124,STEP))
	for i in 3:
		txt(strip,"",Rect2(0,-8+(i-1)*STEP,124,112),74,CREAM,true)
	_refresh()
	wash(self,Rect2(Vector2.ZERO,size),[Color("#000000dc"),INVISIBLE,INVISIBLE,Color("#000000dc")],[0,.31,.69,1],true)
	for direction in [1,-1]:
		var arrow=glyph(self,"chevron",Rect2(42,65-direction*60,40,40),Color("#e6bf7b"))
		arrow.pivot_offset=arrow.size/2
		arrow.rotation=-direction*PI/2
		arrows.append(arrow)

func _refresh():
	strip.position.y=0
	for i in 3:
		strip.get_child(i).text=str(posmod(value+i-1,10))
	for arrow in arrows: arrow.modulate=WHITE

func _step(direction:int):
	# Settle a previous click before the next, including quick reversals.
	if roll and roll.is_valid():
		roll.kill()
		_refresh()
	value=posmod(value+direction,10)
	arrows[0 if direction>0 else 1].modulate=Color(1.4,1.4,1.4)
	roll=create_tween().set_trans(Tween.TRANS_SINE)
	roll.tween_property(strip,"position:y",-STEP*direction,.105)
	roll.tween_callback(_refresh)
	changed.emit(value)

func _gui_input(event):
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				anchor=event.position
				pressed=true
				dragged=false
			else:
				if pressed and not dragged and Rect2(Vector2.ZERO,size).has_point(event.position):
					_step(1 if anchor.y<=size.y/2+4 else -1)
				pressed=false
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_step(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
		accept_event()
	elif event is InputEventMouseMotion and pressed:
		var delta=anchor.y-event.position.y
		if absf(delta)>=DRAG_STEP*.6:
			dragged=true
			var direction=signi(roundi(delta))
			anchor.y-=direction*DRAG_STEP
			_step(direction)
		accept_event()
