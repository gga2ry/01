extends RefCounted
## Six-panel motion comic and Foley desk. The stored edit is five sound
## names, never a recording index, so it survives collecting extra takes.
const FILM=preload("res://rooms/mixing_film.gdshader")
const MOTOR=preload("res://rooms/mixing_reel.gdshader")
const ORDER := ["hooves","wind","thunder","rain","fire"]
const BANK := ["rain","hooves","thunder","wind","fire","gull","woof","sneeze"]
const INK := Color("#201a20")
const BRASS := Color("#e6b665")
const MILK := Color("#fff4d3")
const SIGNAL := Color("#ffe463")
const REEL := Rect2(132,30,1400,876)
const PRINT := Rect2(124,73,1416,786)
const VIEW := Rect2(656,120,498,275)
const DECALS := [
	Rect2(24,75,378,255),Rect2(413,89,402,251),Rect2(875,39,339,320),
	Rect2(5,389,400,428),Rect2(420,385,404,435),Rect2(832,399,422,420),
	Rect2(2,871,420,362)
]
var g
var motor:ShaderMaterial
var desk:Control
var audition:AudioStreamPlayer
var view:TextureRect
var buttons:Control
var reel:Tween
var track:Array
var recorded:Array
var marks:int
var cue:=-1
var picked:=""

func _init(game):
	g=game

func shot(index:int) -> Texture2D:
	# -1 is the title card, followed by the five cuts.
	var i=index+1
	var atlas=AtlasTexture.new()
	atlas.atlas=g.texture("mix_movie")
	atlas.region=Rect2(5+684*(i%2),5+382*floori(i/2.),674,372)
	atlas.filter_clip=true
	return atlas

func detail():
	cue=-1
	picked=""
	recorded=g.state.get("recordings",[])
	marks=g.state.get("mix_marks",0)
	track=g.state.get("mix_track",["","","","",""]).duplicate()
	desk=g.box(g.canvas,g.FULL)
	audition=AudioStreamPlayer.new()
	audition.volume_db=-4.
	desk.add_child(audition)
	var background=g._photo(desk,"mix_console",REEL)
	background.mouse_filter=Control.MOUSE_FILTER_STOP
	motor=ShaderMaterial.new()
	motor.shader=MOTOR
	motor.set_shader_parameter("roll",0.)
	motor.set_shader_parameter("level",0.)
	background.material=motor
	view=g.picture(desk,shot(-1),VIEW)
	view.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	g.hotspot(desk,VIEW,_play,"Monitor")
	g.hotspot(desk,Rect2(1306,238,171,164),_play,"PlayMix")
	buttons=null
	_layout()

func _decal(parent:Control,i:int,at:Vector2,span:float) -> Control:
	var texture=AtlasTexture.new()
	texture.atlas=g.texture("mix_decals")
	texture.region=DECALS[i]
	texture.filter_clip=true
	var size=texture.region.size*span/maxf(texture.region.size.x,texture.region.size.y)
	var sprite=g.picture(parent,texture,Rect2(at-size*.5,size))
	sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.pivot_offset=size*.5
	return sprite

func _layout(review:=false):
	if is_instance_valid(buttons):
		buttons.hide()
		buttons.queue_free()
	buttons=g.box(desk,g.FULL)
	g.slab(buttons,Rect2(171,462,1322,217),INK,BRASS,9,4)
	for side in [473,658]:
		for i in 42:
			g.slab(buttons,Rect2(194+31*i,side,16,10),Color("#d9c6a2"),g.INVISIBLE,2)
	for i in 5:
		var x=320+256*i
		var rect=Rect2(x-120,491,240,134)
		var hit=g.hotspot(buttons,Rect2(x-122,482,244,174),_frame.bind(i),"FilmCue"+str(i))
		var lit=cue==i
		var bad=(marks & (1<<i))!=0 and track[i]!=ORDER[i]
		var edge=SIGNAL if lit else (BRASS if picked else INK)
		g.slab(buttons,rect.grow(5 if lit else 2),edge,g.INVISIBLE,4)
		var art=g.picture(buttons,shot(i),rect)
		art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		art.self_modulate.a=.59 if cue>=0 and not lit else 1.
		g._accent(hit,art)
		if picked: hit.mouse_entered.connect(_preview.bind(i))
		# The loose cue slips sit crooked after an unsuccessful screening.
		# The recorded prop remains legible and can be replaced in place.
		var tone=SIGNAL if lit else (Color("#ff9763") if bad else MILK)
		var tile=g.slab(buttons,Rect2(x-46,579,92,70),tone,INK,11,3)
		tile.pivot_offset=tile.size*.5
		if track[i]:
			g.puzzle.cut.icon(tile,track[i],Rect2(16,4,60,60))
			if bad and not lit:
				tile.rotation=-.18
				if review:
					var shake=tile.create_tween().set_trans(Tween.TRANS_SINE)
					for angle in [.12,-.28,-.18]:
						shake.tween_property(tile,"rotation",angle,.12)
		else:
			var empty=g.glyph(tile,"sound",Rect2(22,12,48,48),INK)
			empty.modulate.a=.45
			if picked:
				var guide=g.puzzle.cut.icon(tile,picked,Rect2(16,4,60,60))
				guide.hide()
				hit.mouse_entered.connect(guide.show)
				hit.mouse_entered.connect(empty.hide)
				hit.mouse_exited.connect(guide.hide)
				hit.mouse_exited.connect(empty.show)
	for i in BANK.size():
		var x=244+168*i
		var key=BANK[i]
		var have=key in recorded
		var selected=picked==key
		var rect=Rect2(x-72,712,144,132)
		var tone=SIGNAL if selected else MILK
		var tile=g.slab(buttons,rect,tone,BRASS if cue>=0 and have else INK,17,5)
		var icon=g.puzzle.cut.icon(tile,key,Rect2(14,8,116,116))
		if not have:
			g.hotspot(buttons,rect,g.puzzle.cut.field.arm.bind(key),"MissingTake"+str(i),"inspect")
			icon.modulate.a=.28
			g.puzzle.cut.icon(tile,"mic",Rect2(91,76,50,52))
		else:
			var hit=g.hotspot(buttons,rect,_sound.bind(key),"Take"+str(i))
			g._accent(hit,tile)
			if selected:
				tile.position.y-=12
			elif key in track:
				tile.self_modulate=Color("#cfba9f")
				icon.modulate.a=.69
			if cue>=0:
				# Selecting the frame first invites a sound, in either input mode.
				g.appear(tile,10,.23)

func _preview(index:int):
	if picked and not g.busy:
		view.texture=shot(index)

func _transport():
	if reel and reel.is_valid(): reel.kill()
	reel=desk.create_tween()
	var r=motor.get_shader_parameter("roll")
	reel.tween_property(motor,"shader_parameter/roll",r+1.18,.67).set_trans(Tween.TRANS_SINE)
	reel.parallel().tween_property(motor,"shader_parameter/level",1.,.11)
	reel.tween_property(motor,"shader_parameter/level",0.,.36)

func _listen(key:String):
	# Keep a single cue audible while comparing the original recordings.
	audition.stop()
	if not key:
		g.fx("click")
	elif g.preferences.sound:
		audition.stream=load("res://audio/"+key+".wav")
		audition.play()

func _sound(key:String):
	if g.busy: return
	_listen(key)
	_transport()
	picked="" if picked==key else key
	if cue>=0 and picked: _splice()
	else: _layout()

func _frame(i:int):
	if g.busy: return
	view.texture=shot(i)
	cue=-1 if cue==i else i
	if picked and cue>=0:
		if not audition.playing: _listen(picked)
		_splice()
	else:
		_listen(track[i])
		_layout()
	_transport()

func _splice():
	track[cue]=picked
	marks&=~(1<<cue)
	g.state.mix_track=track.duplicate()
	g.state.mix_marks=marks
	g.save()
	var clip=cue
	cue=-1
	picked=""
	_layout()
	var ghost=g.puzzle.cut.icon(desk,track[clip],Rect2(192+168*BANK.find(track[clip]),730,104,104))
	var move=ghost.create_tween()
	move.tween_property(ghost,"position",Vector2(290+256*clip,583),.29).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	move.parallel().tween_property(ghost,"size",Vector2(60,60),.29)
	move.tween_callback(ghost.queue_free)

func _play():
	if g.busy: return
	# If there is no soundtrack yet, bring the first silent cut to the
	# monitor instead of making a first-time player watch nine blank seconds.
	if track.count("")==track.size() and cue<0 and not picked:
		_frame(0)
		return
	g.busy=true
	audition.stop()
	g.fx("projector")
	var screen=g.box(g.page,g.FULL)
	screen.z_index=5
	g.slab(screen,g.FULL,Color("#120f17"))
	g.slab(screen,PRINT.grow(4),INK,BRASS,5)
	g.slab(screen,PRINT,Color.BLACK)
	var aperture=g.box(screen,PRINT)
	aperture.clip_contents=true
	var duration=.88
	for i in range(-1,5):
		var frame=g.box(aperture,Rect2(Vector2.ZERO,PRINT.size))
		if i>=0: duration=1.66
		_expose(frame,i,duration)
		if i>=0:
			if track[i]: g.fx(track[i],-2)
			_caption(frame,i)
		await g.get_tree().create_timer(duration).timeout
		frame.hide()
		frame.queue_free()
	screen.hide()
	screen.queue_free()
	marks=0
	for i in 5:
		if track[i]: marks|=1<<i
	g.state.mix_marks=marks
	var premiere=track==ORDER and g.phase=="play"
	if premiere: g.state.mixed=true
	else: g.save()
	g.busy=false
	cue=-1
	picked=""
	_layout(true)
	if premiere: g.puzzle.cut.mixed()
	else: g.fx("accept" if track==ORDER else "knock")

func _caption(frame:Control,i:int):
	if track[i]==ORDER[i]: return
	# A mismatched sound brings the comic audience onto the screen.
	if not track[i]: return
	var id={"woof":6,"gull":5}.get(track[i],3+i%2)
	var heckler=_decal(frame,id,Vector2(1248,686),231.)
	heckler.position.y+=338.
	var pop=heckler.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(heckler,"position:y",heckler.position.y-338.,.27).set_delay(.33)
	pop.tween_property(heckler,"rotation",.16,.17)
	pop.tween_property(heckler,"rotation",-.11,.24)
	pop.tween_property(heckler,"rotation",0.,.23)

func _expose(frame:Control,i:int,duration:float):
	var text=shot(i)
	var image=g.picture(frame,text,Rect2(Vector2.ZERO,PRINT.size))
	var stock=ShaderMaterial.new()
	stock.shader=FILM
	stock.set_shader_parameter("age",0.)
	stock.set_shader_parameter("cut",i)
	var crop=text.region
	stock.set_shader_parameter("area",Vector4(crop.position.x,crop.position.y,crop.size.x,crop.size.y))
	image.material=stock
	var exposure=frame.create_tween().set_parallel()
	exposure.tween_property(stock,"shader_parameter/age",duration,duration)
	image.modulate.a=.15
	exposure.tween_property(image,"modulate:a",1.,.07)
	exposure.tween_property(image,"modulate:a",.1,.07).set_delay(duration-.07)
	if i==0:
		for k in 4:
			var dust=_decal(frame,1,Vector2(280,643),103.)
			dust.modulate.a=0.
			exposure.tween_property(dust,"position",dust.position-Vector2(386,92),.56).set_delay(k*.35)
			exposure.tween_property(dust,"scale",Vector2.ONE*1.95,.55).set_delay(k*.35)
			exposure.tween_property(dust,"modulate:a",.9,.13).set_delay(k*.35)
			exposure.tween_property(dust,"modulate:a",0.,.27).set_delay(.3+k*.35)
	if i==1:
		for k in 4:
			var leaves=_decal(frame,0,Vector2(-200,315+97*k),145.+k*18)
			exposure.tween_property(leaves,"position",Vector2(1510,71+85*k),.72).set_delay(.27*k)
			exposure.tween_property(leaves,"rotation",-.47,.72).set_delay(.27*k)
	if i==-1 or i==4:
		var twinkle=_decal(frame,2,Vector2(468,315) if i==-1 else Vector2(646,475),95.)
		twinkle.scale=Vector2.ONE*.03
		exposure.tween_property(twinkle,"scale",Vector2.ONE,.17).set_delay(.18)
		exposure.tween_property(twinkle,"scale",Vector2.ZERO,.22).set_delay(.47)
