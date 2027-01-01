extends RefCounted
## Record in-world objects, never the device microphone. The mixing room
## plays back the same takes, including the three sounds that do not fit.
const Target=preload("res://interface.gd").Target
const TOOLS={
	"deck":Rect2(8,12,294,298),"mic":Rect2(343,17,239,294),"slate":Rect2(646,20,275,286),
	"lenses":Rect2(957,11,290,301),"tray":Rect2(5,408,304,153),"rain":Rect2(314,320,308,298),
	"hooves":Rect2(638,377,296,219),"thunder":Rect2(944,363,303,225),
	"wind":Rect2(90,626,137,306),"fire":Rect2(313,663,309,230),"corn":Rect2(650,660,251,213),
	"fan":Rect2(926,644,324,253),"gull":Rect2(5,968,298,244),"woof":Rect2(304,992,322,224),
	"sneeze":Rect2(633,940,282,298),"film":Rect2(932,959,315,277)}
const LOCATIONS={"garden":"rain","cups":"hooves","bike":"thunder","coffee":"wind","cart":"fire","gull":"gull","dog":"woof","shaker":"sneeze"}
const YELLOW=Color("#ffcd56")
const PAPER=Color("#fff1ce")
const RED=Color("#c63424")
const INK=Color("#201928")
const FLEX=preload("res://rooms/field_metal.gdshader")
var g
var armed=false
var wanted=""
var source=""
var sheet:Texture2D
var stage:Control
var left:Control
var right:Control
var step=0
var dial:Control
var beat_marks=[]
var sources={}
var sweep:Tween

func _init(game):
	g=game

func icon(parent,id:String,r:Rect2)->TextureRect:
	if not sheet: sheet=g.texture("field_tools")
	var a=AtlasTexture.new()
	a.atlas=sheet
	a.region=TOOLS[id]
	a.filter_clip=true
	var pic=g.picture(parent,a,r)
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.pivot_offset=r.size*.5
	return pic

func arm(goal:=""):
	if not g.state.get("seat",false): return
	armed=true
	wanted=goal
	g.sel=""
	g.fx("button")
	g.puzzle.view.reset()
	g.open("")

func mark():
	var cut=g.puzzle.cut
	sources.clear()
	# Only real sound sources take input, using the town's original contours.
	for hit in g.canvas.get_children():
		if not hit is Target: continue
		if hit.tag not in LOCATIONS:
			hit.mouse_filter=Control.MOUSE_FILTER_IGNORE
			continue
		var key=LOCATIONS[hit.tag]
		hit.tag="Mic_"+key
		hit.kind="action"
		sources[key]=hit
		hit.mouse_entered.connect(hit.highlight.bind(true))
		hit.mouse_exited.connect(hit.highlight.bind(false))
	var back=g.hotspot(g.canvas,Rect2(Vector2.ZERO,g.canvas.size),_guide,"FieldRoom","default")
	g.canvas.move_child(back,0)
	var count=cut.count(3)
	var missing=cut.missing()
	if wanted=="":
		for key in cut.REELS[3]:
			if not cut.ok(key):
				wanted=key
				break
	var control=g.hotspot(g.page,Rect2(590,20,484,96),_monitor,"Playback")
	control.item_target=false
	var head=g.slab(control,Rect2(0,0,484,96),INK,YELLOW,16,4)
	icon(head,"deck",Rect2(13,9,80,78))
	g.txt(head,"녹음  "+str(count)+" / 5",Rect2(104,12,162,72),28,PAPER,true)
	if wanted in cut.REELS[3]:
		var art=g.picture(head,cut.mixing.shot(cut.mixing.ORDER.find(wanted)),Rect2(264,13,126,70))
		art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		g.glyph(head,"sound",Rect2(408,24,49,49),YELLOW)
	elif wanted:
		icon(head,wanted,Rect2(277,8,105,79))
		g.glyph(head,"sound",Rect2(408,24,49,49),YELLOW)
	else:
		g.txt(head,"편집실" if missing==-1 else cut.TABS[missing],Rect2(272,10,137,76),27,YELLOW,true)
		g.glyph(head,"arrow",Rect2(416,27,42,42),YELLOW)
	g._accent(control,head)
	cut.badge(g.page,Vector2(1581,76),"slate",cut.board.bind(3),"CallSheet",95.,true)

func _monitor():
	if wanted:
		g.fx(wanted)
		_guide()
	elif g.puzzle.cut.missing()==-1:
		armed=false
		g.open("mixing")
	else: g.puzzle.cut.board(-1)

func _guide():
	# An exploratory tap on empty ground (or listening to a sample) sweeps
	# across the remaining sources. No persistent pointers or answer key.
	if sweep and sweep.is_valid(): return
	sweep=g.canvas.create_tween()
	var recordings=g.state.get("recordings",[])
	for key in sources:
		if key in recordings: continue
		var hit=sources[key]
		sweep.tween_callback(hit.highlight.bind(true))
		sweep.tween_interval(.10)
	sweep.tween_interval(.52)
	sweep.tween_callback(_clear_glow)

func _clear_glow():
	for hit in sources.values():
		if is_instance_valid(hit) and not hit.is_hovered(): hit.highlight(false)

func listen(id):
	if id in LOCATIONS: _visit(LOCATIONS[id])
	else: _guide()

func _visit(id):
	source=id
	armed=false
	g.fx("button")
	g.open("field")

func _prop(id,center:Vector2,width:float,tag:String,which:int,mirrored:=false):
	var size=TOOLS[id].size*width/TOOLS[id].size.x
	var prop=icon(stage,id,Rect2(center-size*.5,size))
	var tap=g.hotspot(prop,Rect2(Vector2.ZERO,size),_press.bind(which),tag)
	tap.mask=BitMap.new()
	var silhouette=prop.texture.get_image()
	if mirrored:
		prop.flip_h=true
		silhouette.flip_x()
	tap.mask.create_from_image_alpha(silhouette,.22)
	tap.item_target=false
	g._accent(tap,prop)
	return prop

func detail():
	step=0
	beat_marks=[]
	stage=g.box(g.canvas,g.FULL)
	g._photo(stage,"field_studio",g.FULL).mouse_filter=Control.MOUSE_FILTER_STOP
	_prop("deck",Vector2(315,626),313.,"Tape",2)
	dial=g.slab(stage,Rect2(275,389,79,61),RED,PAPER,24)
	g.txt(dial,"REC",Rect2(0,2,79,51),23,PAPER,true)
	var pulse=dial.create_tween().set_loops()
	pulse.tween_property(dial,"modulate:a",.49,.61)
	pulse.tween_property(dial,"modulate:a",1.,.62)
	var mic=icon(stage,"mic",Rect2(469,663,206,276))
	mic.rotation=.42
	right=null
	match source:
		"rain":
			left=_prop("tray",Vector2(1200,681),478.,"TinTray",0)
			right=_prop("rain",Vector2(824,461),366.,"Can",1)
		"hooves":
			left=_prop("hooves",Vector2(824,586),315.,"LeftCup",0)
			right=_prop("hooves",Vector2(1264,586),315.,"RightCup",1,true)
		"thunder":
			left=_prop("thunder",Vector2(1055,458),655.,"Sheet",0)
			left.material=ShaderMaterial.new()
			left.material.shader=FLEX
		"wind":
			left=_prop("wind",Vector2(1180,466),205.,"Bottle",0)
			right=_prop("fan",Vector2(780,612),302.,"Breeze",1)
		"fire":
			left=_prop("fire",Vector2(1140,565),501.,"Kettle",0)
			right=_prop("corn",Vector2(769,689),146.,"Kernels",1)
		_:
			left=_prop(source,Vector2(1050,492),513.,"Voice",0)
	# A left-to-right strip shares its prop illustrations with the stage.
	# Lift the next beat slightly, leaving completed beats in the strip.
	var symbols=[source]
	match source:
		"rain": symbols=["tray","rain"]
		"hooves": symbols=["hooves","hooves","hooves","hooves"]
		"thunder": symbols=["thunder","thunder","thunder"]
		"wind": symbols=["fan","wind"]
		"fire": symbols=["corn","fire"]
	var steps=symbols.size()
	var width=120*steps+28
	var strip=g.slab(stage,Rect2(1030-width*.5,790,width,108),INK,YELLOW,14,4)
	for i in steps:
		var x=120*i+24
		var spot=g.slab(strip,Rect2(x,11,100,86),PAPER,INK,8)
		var picture=icon(spot,symbols[i],Rect2(9,7,82,72))
		if source=="hooves":
			picture.flip_h=i%2==1
			g.glyph(spot,"arrow",Rect2(31,31,36,36),INK).flip_h=i%2==0
		beat_marks.append(spot)
	_progress(0)

func _progress(n):
	step=n
	for i in beat_marks.size():
		var beat=beat_marks[i]
		beat.position.y=1 if i==step else 11
		beat.self_modulate=Color(1.2,1.,.41) if i==step else Color.WHITE
		beat.modulate.a=.34 if i<step else (1. if i==step else .72)

func _press(i:int):
	if g.busy: return
	if i==2:
		g.fx(source)
		g.puzzle.notice("녹음 중","sound",.72)
		return
	g.busy=true
	var obj=left if i==0 else right
	var anchor=obj.position
	var t=stage.create_tween().set_trans(Tween.TRANS_SINE)
	var expected:int=0
	match source:
		"rain": expected=step
		"hooves": expected=step%2
		"wind","fire": expected=1-step
	if i!=expected:
		g.fx("knock")
		for a in [.08,-.08,0.]: t.tween_property(obj,"rotation",a,.075)
		var need=left if expected==0 else right
		t.tween_property(need,"scale",Vector2.ONE*1.07,.14)
		t.tween_property(need,"scale",Vector2.ONE,.14)
		await t.finished
		g.busy=false
		return
	_progress(step+1)
	var complete=step==beat_marks.size()
	if complete: g.fx(source)
	match source:
		"rain":
			if i==0:
				g.fx("cup")
				t.tween_property(left,"position",anchor+Vector2(-86,32),.35)
			else:
				t.tween_property(right,"position",anchor+Vector2(-70,-180),.31)
				t.parallel().tween_property(right,"rotation",.24,.31)
				for k in 42:
					var drop=g.puzzle.cut.drop(stage,Vector2(874,416))
					var stream=drop.create_tween()
					stream.tween_interval(.24+k*.024)
					stream.tween_callback(drop.show)
					var end=Vector2(1050+randf_range(-138,112),688+randf_range(-32,32))
					stream.tween_method(_fall.bind(drop,end),0.,1.,.41)
					stream.tween_callback(drop.queue_free)
				t.tween_interval(1.1)
				t.tween_property(right,"rotation",0.,.33)
				t.parallel().tween_property(right,"position",anchor,.33)
		"hooves":
			if not complete: g.fx("cup",-7.)
			for k in (3 if complete else 1):
				var cup=(left if k%2==1 else obj)
				t.tween_property(cup,"position:y",anchor.y-54.,.13)
				t.parallel().tween_property(cup,"rotation",-.18 if cup==left else .18,.13)
				t.tween_property(cup,"position:y",anchor.y,.12)
				t.parallel().tween_property(cup,"rotation",0.,.12)
		"thunder":
			if not complete: g.fx("rustle")
			for k in (5 if complete else 1):
				t.tween_method(_bend.bind(obj.material),0. if k==0 else -1.,1.,.09)
				t.tween_method(_bend.bind(obj.material),1.,-1.,.10)
			t.tween_method(_bend.bind(obj.material),-1.,0.,.1)
		"wind":
			if i==1:
				g.fx("cloth")
				t.tween_property(right,"position",anchor+Vector2(85,-308),.29)
			for k in (4 if complete else 1):
				t.tween_property(right,"rotation",.67,.14)
				t.tween_property(right,"rotation",-.31,.17)
			t.tween_property(right,"rotation",0.,.11)
		"fire":
			if i==1:
				g.fx("rustle")
				t.tween_property(right,"position",anchor+Vector2(250,-382),.37)
				t.tween_property(right,"position:y",anchor.y-244,.12)
				t.parallel().tween_property(right,"modulate:a",0.,.13)
			else:
				for k in 8:
					t.tween_property(left,"rotation",.055,.075)
					t.tween_property(left,"rotation",-.055,.08)
				t.tween_property(left,"rotation",0.,.1)
		_:
			for k in 3:
				t.tween_property(obj,"scale",Vector2(1.04,.95),.1)
				t.tween_property(obj,"scale",Vector2.ONE,.13)
	await t.finished
	if complete:
		var takes=g.state.get("recordings",[]).duplicate()
		if source not in takes: takes.append(source)
		g.state.recordings=takes
		g.save()
		g.fx("stamp",-9.)
		g.puzzle.notice("녹음 완료","sound",.68)
		await g.get_tree().create_timer(.78).timeout
		armed=true
		wanted=""
		g.open("")
	g.busy=false

func _fall(t:float,drop:Control,to:Vector2):
	drop.position=Vector2(882,415).lerp(to,t)-Vector2(0.,209.*t*(1.-t))

func _bend(amount:float,steel:ShaderMaterial):
	steel.set_shader_parameter("bend",amount)
