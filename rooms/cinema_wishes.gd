extends Control
## This layer only observes the viewport's chosen target. Hovering never
## calls a puzzle action or tests whether the player has selected correctly.
const Target = preload("res://interface.gd").Target
const Art = preload("res://rooms/cinema_hint_art.gd")
const Garden = preload("res://rooms/cinema_garden.gd")
const SCENES := {"spyglass":"signal","coffee":"coffee","painter":"palette"}
const DELAY := .24
const HEIGHT := 124.
const MARGIN := 8.
@onready var pointer=get_parent()
@onready var g=pointer.get_parent()
var icons:Array=[]
var art:Art
var subject:Control
var bounds:Rect2
var elapsed:=0.
var entry:Tween

func _process(delta):
	if not g.cinema_effects():
		if art:
			_clear()
			art=null
		return
	if not art: art=Art.new()
	if not pointer.mouse or g.busy or g.overlay or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or not g.FULL.has_point(pointer.tip_position):
		_clear()
		return
	var hovered=get_viewport().gui_get_hovered_control()
	if not hovered or not hovered.is_visible_in_tree():
		_clear()
		return
	# Zoom and keyboard pan can move the anchor while leaving the same
	# object under the mouse. Wait for the new pose before showing it.
	var rect=hovered.get_global_rect()
	if hovered!=subject or (not g.detail and not bounds.is_equal_approx(rect)):
		_clear()
		subject=hovered
		bounds=rect
	elapsed+=delta
	if elapsed<DELAY: return
	var needs=_needs(hovered)
	if not needs:
		if visible: _dismiss()
		return
	if needs!=icons:
		_dismiss()
		icons=needs
		_present()

func _clear():
	subject=null
	elapsed=0.
	if visible: _dismiss()

func _dismiss():
	hide()
	icons=[]
	if entry and entry.is_valid(): entry.kill()
	for child in get_children():
		child.hide()
		child.queue_free()

func _present():
	var count=icons.size()
	size=Vector2([0,134,208,248][count],HEIGHT)
	var rect:Rect2=bounds.intersection(g.FULL)
	# Large canvases (e.g. the whole photographic negative) have no
	# convenient edge. Anchor near the first hover, away from the cursor.
	if rect.size.y>g.H-2.*(HEIGHT+MARGIN):
		rect=Rect2(pointer.tip_position-Vector2(0,56),Vector2(0,112))
	var below=rect.position.y<HEIGHT+MARGIN
	var x=clampf(rect.get_center().x-size.x*.5,MARGIN,g.W-size.x-MARGIN)
	var y=rect.end.y if below else rect.position.y-HEIGHT
	position=Vector2(x,clampf(y,MARGIN,g.H-HEIGHT-MARGIN))
	pivot_offset=Vector2(size.x*.5,0 if below else HEIGHT)
	var paper=g.glyph(self,"wish" if count==1 else "wish_wide",Rect2(Vector2.ZERO,size),Color.WHITE)
	paper.flip_v=below
	paper.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var stride=[0.,90.,87.,68.][count]
	var dim=Vector2(stride-4.,72. if count<3 else 61.)
	var middle=Vector2(size.x*.5,HEIGHT-50. if below else 50.)
	for i in count:
		var at=middle+Vector2(stride*(i-(count-1)*.5),0)
		art.place(g,self,icons[i],Rect2(at-dim*.5,dim))
	scale=Vector2.ONE*.76
	modulate.a=0.
	show()
	entry=create_tween().set_parallel()
	entry.tween_property(self,"scale",Vector2.ONE,.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	entry.tween_property(self,"modulate:a",1.,.09)

func _needs(control:Control) -> Array:
	var s:Dictionary=g.state
	if not control is Target:
		if g.detail=="party" and not s.get("party") and not s.has("party_mask") and control==g.puzzle.street.episodes.party.photo:
			return ["rub"]
		return []
	if control.disabled or control.kind=="default": return []
	var id:String=control.tag
	var cut=g.puzzle.cut
	if cut.field.armed:
		if id in cut.field.LOCATIONS: return ["cue_mic"]
		if id.begins_with("Mic_"): return ["cue_"+id.trim_prefix("Mic_")]
		return []
	if not g.detail:
		if id in cut.REELS[2] and not cut.ok(id):
			var cue={"shadow":"moth","reflection":"mirror","glass":"lenses","illusion":"town","miniature":"painting"}
			return ["cue_"+cue[id]]
		if id=="screen" and g.phase=="play" and cut.ok("lamps"):
			var next=cut.missing()
			return ["cue_slate"] if next<0 else ["cue_"+cut.MARKS[next]]
		if id=="toast" and cut.ok("toast") and not cut.ok("chase"): return ["cue_lost"]
		if id=="fountain" and cut.ok("chase") and not cut.ok("fishhat"): return ["cue_net"]
		if id=="linen" and cut.ok("fishhat") and not cut.ok("dryhat"): return ["cue_blower"]
		if id=="seats" and cut.ok("dryhat") and not cut.ok("seat"): return ["cue_chair"]
	if id=="FloatingHat" and not cut.hats.action: return ["cue_net"]
	if id=="Brim" and not cut.hats.action: return ["cue_blower"]
	if id=="FetchDog" and not cut.hats.action: return ["cue_lost"]
	match id:
		"window","neighbour": return [] if s.get("trade") else ["popcorn"]
		"cart","slot":
			if not s.get("paid"): return ["coupon"]
			return [] if s.get("popped") else ["heat"]
		"projector","shaker":
			if s.get("running"): return []
			var parts=[]
			if not s.get("lit"): parts.append("bulb")
			if not s.get("wound"): parts.append("crank")
			return parts if parts else ["wind"]
		"socket": return ["bulb"]
		"spindle": return ["crank"]
		"spin": return ["wind"] if s.get("lit") else ["bulb"]
		"mail": return [] if s.get("encore") else ["star_key"]
		"bike": return [] if s.get("tin_open") else ["turn"]
		"album":
			var missing=[]
			for guest in g.puzzle.GUESTS:
				if guest not in s.get("stamps",[]): missing.append(guest)
			return missing
		"spyglass","EyePatch","GoodEye","Beacon","eye":
			return [] if s.get("spyglass") else ["signal"]
		"coffee","Moka","Cups","cup": return [] if s.get("coffee") else ["coffee"]
		"painter": return [] if s.get("painter") else ["palette"]
		"screen":
			if g.phase=="done": return []
			var colors=[]
			for source in g.puzzle.film.SOURCES:
				if not s.get(source): colors.append(SCENES[source])
			return colors if colors else ["spotlight"]
		"fountain","wish","cat","purr","Meow","kittens":
			if g.phase=="done" and id in ["fountain","wish","cat"]:
				if not s.get("dream"): return ["stars"]
				if id=="fountain": return []
			return [] if s.get("kittens") else ["kittens"]
		"clapper","case":
			if s.get("party"): return []
			return ["camera"] if g.puzzle.street.ready() else ["prints"]
		"lock":
			if g.detail=="shorts": return ["prints"]
		"photo":
			if g.detail=="shorts" and not s.get("party"): return ["rub"]
		"seats","audience","Listen": return [] if s.get("audience") else ["listen"]
		"cups","MamaCup","LittleCup","Wish":
			if s.get("cups"): return []
			return ["bubble_rabbit" if s.get("cups_cat") else "bubble_cat"]
		"toast","Croissant","Biscuit","Boater":
			if s.get("toast"): return []
			if s.get("toast_open") and not s.get("toast_cool"): return ["hat"] if id!="Boater" else ["bone"]
			return ["pup"] if id=="Biscuit" else ["bone"]
		"garden","Gardener":
			if s.get("garden"): return []
			return ["bee"] if s.get("garden_water")==Garden.NEED else ["water"]
		"clocktower","SleepingBird","Pendulum","Bell0","Bell1":
			if s.get("clocktower"): return []
			if g.detail!="clocktower": return ["bell","bell"]
			var bells=g.puzzle.street.episodes.clocktower.lights
			if bells[0].visible and bells[1].visible: return ["pendulum"]
			return ["bell"] if bells[0].visible or bells[1].visible else ["bell","bell"]
	if id.begins_with("StillLife"):
		if not (s.get("painter_marks",0) & (1<<int(id[-1]))): return ["swatch"+id[-1]]
	if id.begins_with("Sailor"): return ["spotlight"]
	if id.begins_with("Cover") and not s.get("toast_open"):
		return ["bone"] if s.get("toast_sniff") else ["nose"]
	if id.begins_with("Geranium") and not s.get("garden"):
		var water=s.get("garden_water",[0,0,0])
		if water==Garden.NEED:
			# Never cover the moving bee while it demonstrates the route.
			return [] if g.puzzle.street.episodes.garden._locked() else ["bee"]
		var i=int(id[-1])
		var drops=[]
		for n in Garden.NEED[i]-water[i]: drops.append("drop")
		return drops
	return []
