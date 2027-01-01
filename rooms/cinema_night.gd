extends RefCounted
## Place the new night actors in original-plate coordinates. Each visit
## reuses the same lights and scenery, including after a saved game.
const CUTS={
	"moth":Rect2(1,441,430,352),
	"moon":Rect2(445,430,368,365),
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

# Actors live in the same coordinate system as the printed plate.
# The geraniums are a foreground excerpt of the same plate.
# Both sit BELOW the twilight pass so the ink receives the window light.
func dress():
	var daylight=not g.state.get("running",false)
	var stage=g.canvas
	var waking=not daylight and g.puzzle.starting
	var bird=g._photo(stage,"rooftop_nap" if daylight or waking else "rooftop_owl",Rect2(1357,478,67,67))
	bird.name="WindowOwl"
	bird.pivot_offset=Vector2(34,58)
	if daylight or waking: bird.position.y+=5.
	if daylight:
		var rest=bird.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		rest.tween_property(bird,"position:y",485.,1.75)
		rest.tween_property(bird,"position:y",483.,1.75)
	elif waking:
		var rise=bird.create_tween().set_trans(Tween.TRANS_SINE)
		rise.tween_interval(.57)
		rise.tween_callback(bird.set_texture.bind(g.texture("rooftop_owl")))
		rise.tween_property(bird,"position:y",478.,.37)
	g.cutout("G",[1346,546,1350,537,1354,536,1359,536,1358,533,
		1360,529,1364,527,1367,528,1371,527,1375,528,1378,533,
		1382,531,1387,532,1390,535,1394,539,1396,537,1401,537,
		1405,539,1407,535,1410,535,1411,531,1414,529,1419,530,
		1424,531,1429,536,1429,569,1346,569],Vector2.ZERO,Vector2.ZERO,1.).name="Geraniums"
	if daylight: return
	# A moon in the glass above the cat replaces the floating wall decal.
	var moon=_actor(stage,"moon",Rect2(1110,521,34,34))
	moon.modulate=Color("#744363f4")
	if waking:
		moon.modulate.a=0.
		moon.create_tween().tween_property(moon,"modulate:a",.957,.68).set_delay(.53)

func _target(id:String,contour:Array):
	var b=g.shaped(g.canvas,contour,g._act.bind(id),id,"inspect")
	b.mouse_entered.connect(_focus.bind(b,true))
	b.mouse_exited.connect(_focus.bind(b,false))

func _focus(b:Button,on:bool):
	if on and (g.busy or g.overlay or g.detail or g.sel): return
	b.highlight(on)

func install():
	if not g.state.get("running"): return
	var stage=g.canvas
	var troupe=g.box(stage,Rect2(0,0,1672,941))
	if g.puzzle.starting:
		troupe.modulate.a=0
		troupe.create_tween().tween_property(troupe,"modulate:a",1.,.8).set_delay(.58)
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
		# Keep ordinary interactions on the other parts of the same objects.
		_target("shadow",[159,523,197,487,233,524,219,583,180,584])
		# Let the hat be fished out before the fish becomes a mirror puzzle.
		if not g.state.get("chase") or g.state.get("fishhat"):
			_target("reflection",[415,831,433,773,483,755,506,777,492,803,496,851,424,852])
		_target("glass",[1346,489,1429,477,1443,554,1427,578,1347,586])
		_target("illusion",[1099,517,1153,510,1153,566,1119,573,1102,601])
		_target("miniature",[1187,682,1234,686,1243,766,1225,774,1176,763])
	if g.state.get("mixed",false):
		var paper=Polygon2D.new()
		var still=g.puzzle.cut.mixing.shot(4)
		paper.texture=still.atlas
		paper.polygon=PackedVector2Array([Vector2(700,74),Vector2(986,70),Vector2(986,217),Vector2(700,230)])
		var bounds=still.region
		paper.uv=PackedVector2Array([bounds.position,Vector2(bounds.end.x,bounds.position.y),bounds.end,Vector2(bounds.position.x,bounds.end.y)])
		stage.add_child(paper)
