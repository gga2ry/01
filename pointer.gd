extends CanvasLayer
## A cosmetic layer, never a click target. The viewport resolves hover with
## the same clipping, z-order and contours it uses for the actual click.
const SHEET = preload("res://rooms/art/pointers.png")
const ITEMS = preload("res://rooms/items.gd")
const Target = preload("res://interface.gd").Target
# Atlas regions and the active pixel expressed in the displayed icon's units.
const TOOLS = {
	"inspect":[Rect2(82,70,484,512),Vector2(19,19)],
	"take":[Rect2(683,64,492,520),Vector2(26,6)],
	"action":[Rect2(94,708,444,484),Vector2(5,6)],
	"travel":[Rect2(680,770,504,340),Vector2(51,18)]
}
@onready var game = get_parent()
var mouse := false
var tip_position := Vector2.ZERO
var art:Control
var current := ""
var reverse := false
var highlighted:Target

func _input(event):
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		mouse = false
		tip_position = event.position
	elif event is InputEventMouse and event.device!=InputEvent.DEVICE_ID_EMULATION:
		mouse = true
		tip_position = event.position

func _notification(what):
	if what in [NOTIFICATION_WM_MOUSE_EXIT,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		mouse = false
		_highlight(null)

func _exit_tree():
	_highlight(null)
	if Input.mouse_mode==Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _highlight(target:Target):
	if highlighted==target: return
	if is_instance_valid(highlighted): highlighted.highlight(false)
	highlighted=target
	if highlighted: highlighted.highlight(true)

func _process(_delta):
	var p=tip_position
	if not mouse or game.busy or not game.FULL.has_point(p):
		_highlight(null)
		_show("",false)
		return
	var held:String=game.cursor_item()
	var c=get_viewport().gui_get_hovered_control()
	# Do not consult puzzle answers. Every reachable object gets the same cue.
	var interactive=c is Target and c.item_target and c.kind!="default" and not c.disabled
	_highlight(c if held and interactive else null)
	if held:
		# Keep the precise native arrow and offset the carried drawing away
		# from its tip. It looks identical above correct and incorrect targets.
		_show(held,false)
		art.position=p+Vector2(-84 if p.x>game.W-90 else 14,-78 if p.y>game.H-84 else 15)
		return
	var kind:String=game.control_kind(c)
	if not TOOLS.has(kind):
		_show("",false)
		return
	_show(kind,kind=="travel" and c.get_meta("reverse",false))
	var tip:Vector2=TOOLS[kind][1]
	if reverse: tip.x=art.size.x-tip.x
	art.position=p-tip

func _show(id:String,flip:bool):
	if current==id and reverse==flip: return
	current=id
	reverse=flip
	if is_instance_valid(art):
		art.hide()
		art.queue_free()
	var custom=TOOLS.has(id)
	Input.mouse_mode=Input.MOUSE_MODE_HIDDEN if custom else Input.MOUSE_MODE_VISIBLE
	if not id: return
	if custom:
		var texture=AtlasTexture.new()
		texture.atlas=SHEET
		texture.region=TOOLS[id][0]
		texture.filter_clip=true
		var size=texture.region.size*(54.0/maxf(texture.region.size.x,texture.region.size.y))
		art=game.picture(self,texture,Rect2(Vector2.ZERO,size))
		art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		art.flip_h=flip
	else:
		art=game.box(self,Rect2(0,0,72,66))
		if "room" in game and ITEMS.RECTS.has(game.room):
			ITEMS.place(game,art,id,Rect2(0,0,72,66))
		else:
			game.thumb(art,id,Rect2(0,0,72,66))
