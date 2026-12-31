extends RefCounted
## Place the new night actors in original-plate coordinates. Each visit
## reuses the same lights and scenery, including after a saved game.
const CUTS={
	"owl":Rect2(41,5,351,412),"guest":Rect2(450,40,371,354),
	"sleeping":Rect2(918,19,265,386),"moth":Rect2(1,441,430,352),
	"moon":Rect2(445,430,368,365),"laundry":Rect2(846,443,394,350),
	"chair":Rect2(78,850,310,394),"parasail":Rect2(441,806,367,444),
	"tower":Rect2(881,797,321,451)}
var g
var cut
var sheet:Texture2D

func _init(game,director):
	g=game
	cut=weakref(director)

func icon(parent,id:String,r:Rect2):
	if not sheet: sheet=g.texture("field_night")
	var a=AtlasTexture.new()
	a.atlas=sheet
	a.region=CUTS[id]
	a.filter_clip=true
	var graphic=g.picture(parent,a,r)
	graphic.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	graphic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return graphic

func _actor(parent,id,box):
	var actor=icon(parent,id,box)
	actor.pivot_offset=Vector2(box.size.x*.5,box.size.y*.91)
	actor.name="Night_"+id
	return actor

func _clue(parent,at:Vector2,id:String):
	var target=g.hotspot(parent,Rect2(at-Vector2.ONE*28,Vector2.ONE*56),g._act.bind(id),id,"inspect")
	var stamp=g.slab(target,Rect2(6,6,44,44),Color("#19203aeb"),g.CREAM,22,3)
	g.glyph(stamp,"check" if g.state.get(id,false) else "star",Rect2(8,8,28,28),Color("#ffdb71"))
	g._accent(target,stamp)

func install():
	var stage=g.canvas
	if not g.state.get("running"):
		var owl=_actor(stage,"sleeping",Rect2(502,585,62,92))
		var sleep=owl.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		sleep.tween_property(owl,"scale:y",.97,1.33)
		sleep.tween_property(owl,"scale:y",1.,1.33)
		return
	var troupe=g.box(stage,Rect2(0,0,1672,941))
	if g.puzzle.starting:
		troupe.modulate.a=0
		troupe.create_tween().tween_property(troupe,"modulate:a",1.,.8).set_delay(.58)
	# The folded wash still identifies the kitten's hiding place at night.
	var window=_actor(troupe,"guest",Rect2(1348,-28,166,164))
	_actor(troupe,"laundry",Rect2(1374,74,88,79))
	g.spot("linen",Rect2(1376,104,90,51))
	_actor(troupe,"owl",Rect2(1334,447,119,138))
	var flicker=window.create_tween().set_loops()
	flicker.tween_property(window,"modulate",Color(1.,.91,.79),.9)
	flicker.tween_property(window,"modulate",Color.WHITE,1.1)
	var moon=_actor(troupe,"moon",Rect2(1017,504,79,78))
	moon.modulate=Color(1.,1.1,1.2,.81)
	for i in 5:
		var dir=Vector2.from_angle(TAU*i/5.-PI*.5)
		var p=Vector2(198,549)+dir*Vector2(70,74)
		var moth=_actor(troupe,"moth",Rect2(p-Vector2(21,17),Vector2(42,34)))
		moth.pivot_offset=moth.size*.5
		moth.rotation=dir.angle()-PI*.5
		var flutter=moth.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		flutter.tween_property(moth,"scale:x",.48,.26+.023*i)
		flutter.tween_property(moth,"scale:x",1.,.28+.017*i)
	if g.phase!="done" and not cut.get_ref().field.armed:
		_clue(stage,Vector2(191,553),"shadow")
		_clue(stage,Vector2(455,837),"reflection")
		_clue(stage,Vector2(1435,551),"glass")
		_clue(stage,Vector2(1054,548),"illusion")
		_clue(stage,Vector2(1230,731),"miniature")
	if g.state.get("mixed",false):
		var paper=Polygon2D.new()
		var still=g.puzzle.cut.mixing.shot(4)
		paper.texture=still.atlas
		paper.polygon=PackedVector2Array([Vector2(700,74),Vector2(986,70),Vector2(986,217),Vector2(700,230)])
		var bounds=still.region
		paper.uv=PackedVector2Array([bounds.position,Vector2(bounds.end.x,bounds.position.y),bounds.end,Vector2(bounds.position.x,bounds.end.y)])
		stage.add_child(paper)
