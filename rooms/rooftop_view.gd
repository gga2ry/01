extends RefCounted
## Map and hit targets move together. The inventory, dialogs and view controls
## belong to the page above it, in the original viewport coordinates.
const LIMIT := 2.5
const STEP := .5
const SLOP := 11.0
# Origins on the original town plate. Keep the extra ink at twice the
# print resolution so zooming reveals faces without enlarging the whole map.
const PORTRAITS := {
	"balcony_can":Vector2(319,301),
	"window_boy":Vector2(842,493),
	"moka":Vector2(554,579),
	"toast":Vector2(764,721),
	"cups":Vector2(240,663)
}
var g
var _zoom := 1.0
var _offset := Vector2.ZERO
var _goal := 1.0
var _ease: Tween
var _start := Vector2.ZERO
var _pressed := false
var _panning := false
var _previous := Vector2.ZERO
var _extra: Control

static func add_portraits(game,photo:TextureRect):
	var ratio=photo.size/photo.texture.get_size()
	for id in PORTRAITS:
		var art:Texture2D=game.texture(id)
		var rect=Rect2(PORTRAITS[id]*ratio,art.get_size()*ratio*.5)
		var layer=game.picture(photo,art,rect)
		layer.name=id
		layer.texture_filter=photo.texture_filter

func _init(game):
	g=game

func mount():
	_stop()
	_pressed=false
	_panning=false
	_extra=null
	_pose(_offset,_zoom)
	if g.detail or g.overlay: return
	# Arm dragging only when the GUI actually accepts a map press. This
	# respects masks and the bag even for taps with no prior mouse motion.
	for target in g.world.find_children("*","BaseButton",true,false):
		target.button_down.connect(_arm)
	for target in g.page.get_children():
		if target is Button and target.kind=="default":
			target.button_down.connect(_arm)
	# Keep the controls below the letterbox even at maximum zoom.
	_button(g.page,1600,1)
	_extra=g.box(g.page,g.FULL)
	_button(_extra,1514,-1)
	g.coin(_extra,"fullscreen",1428,878,_fit,76)
	_extra.visible=_zoom>1.

func _button(parent,x:int,direction:int):
	var target=g.hotspot(parent,Rect2(x-38,840,76,76),_step.bind(direction),
		"ZoomIn" if direction>0 else "ZoomOut")
	target.item_target=false
	var tile=g.slab(target,Rect2(1,1,74,74),Color("#14151eef"),g.INVISIBLE,22,3)
	g.slab(tile,Rect2(20,34,34,6),g.CREAM,g.INVISIBLE,3)
	if direction>0: g.slab(tile,Rect2(34,20,6,34),g.CREAM,g.INVISIBLE,3)
	g._accent(target,tile)

func _stop():
	if _ease and _ease.is_valid(): _ease.kill()
	_goal=_zoom

func _pose(pos:Vector2,z:float):
	_zoom=z
	_offset=pos.clamp(g.FULL.size*(1.-z),Vector2.ZERO)
	g.world.position=_offset
	g.world.scale=Vector2.ONE*z
	if not _extra: return
	_extra.visible=z>1.
	if _pressed: return
	# A keyboard pan can move a target under a stationary cursor. Use the
	# same viewport coordinates as the held item, including replayed input.
	var pointer=g.get_node("Pointer")
	if pointer.mouse:
		var hover=InputEventMouseMotion.new()
		hover.position=pointer.tip_position
		hover.global_position=hover.position
		g.get_viewport().push_input(hover,true)

func _step(direction:int):
	_zoom_at(_goal+STEP*direction,g.FULL.get_center())

func reset():
	_stop()
	_zoom=1.
	_goal=1.
	_offset=Vector2.ZERO

func focus(center:Vector2):
	_stop()
	_goal=2.
	var first=_offset
	var start=_zoom
	var last=(g.FULL.get_center()-center*_goal).clamp(-g.FULL.size,Vector2.ZERO)
	_ease=g.world.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_ease.tween_method(func(t): _pose(first.lerp(last,t),lerpf(start,2.,t)),0.,1.,.42)

func _fit():
	_zoom_at(1.,g.FULL.get_center())

func _zoom_at(request:float,focus:Vector2):
	var next=clampf(request,1.,LIMIT)
	if is_equal_approx(_goal,next): return
	_stop()
	_goal=next
	# The point under the wheel stays fixed in the viewport.
	var pivot=(focus-_offset)/_zoom
	_ease=g.world.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_ease.tween_method(func(z): _pose(focus-pivot*z,z),_zoom,next,.14)

func _arm():
	_stop()
	_pressed=true

func _drag(point:Vector2):
	if not _panning and _start.distance_to(point)<SLOP: return
	_panning=true
	_pose(_offset+point-_previous,_zoom)
	_previous=point

func input(e:InputEvent) -> bool:
	if g.detail or g.overlay: return false
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:
				_start=e.position
				_previous=_start
			elif _pressed:
				_drag(e.position)
				# Send the release to the captured button so its state is
				# cleared, with no activation even if the drag ended over it.
				if _panning: e.canceled=true
			_pressed=false
			_panning=false
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if _pressed or not g.FULL.has_point(e.position): return false
			var hovered=g.get_viewport().gui_get_hovered_control()
			if hovered and not (hovered is Button and hovered.button_down.is_connected(_arm)):
				return false
			var direction=1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1
			_zoom_at(_goal+STEP*direction*(e.factor if e.factor>0 else 1.),e.position)
			return true
	elif e is InputEventMouseMotion and _pressed:
		_drag(e.position)
	elif e is InputEventKey and e.pressed and not _pressed:
		match e.keycode:
			KEY_PLUS,KEY_EQUAL,KEY_KP_ADD: _step(1)
			KEY_MINUS,KEY_KP_SUBTRACT: _step(-1)
			KEY_0,KEY_KP_0,KEY_HOME: _fit()
			KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
				_stop()
				var shift={KEY_LEFT:Vector2.RIGHT,KEY_RIGHT:Vector2.LEFT,
					KEY_UP:Vector2.DOWN,KEY_DOWN:Vector2.UP}
				_pose(_offset+shift[e.keycode]*132.,_zoom)
			_: return false
		return true
	return false
