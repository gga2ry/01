extends RefCounted
## Record in-world objects, never the device microphone. The mixing room
## plays back the same takes, including the three sounds that do not fit.
const TOOLS={
	"deck":Rect2(8,12,294,298),"mic":Rect2(343,17,239,294),"slate":Rect2(646,20,275,286),
	"lenses":Rect2(957,11,290,301),"tray":Rect2(5,408,304,153),"rain":Rect2(314,320,308,298),
	"hooves":Rect2(638,377,296,219),"thunder":Rect2(944,363,303,225),
	"wind":Rect2(90,626,137,306),"fire":Rect2(313,663,309,230),"corn":Rect2(650,660,251,213),
	"fan":Rect2(926,644,324,253),"gull":Rect2(5,968,298,244),"woof":Rect2(304,992,322,224),
	"sneeze":Rect2(633,940,282,298),"film":Rect2(932,959,315,277)}
const LOCATIONS={"garden":"rain","cups":"hooves","bike":"thunder","coffee":"wind","cart":"fire","gull":"gull","dog":"woof","shaker":"sneeze"}
const PINS={"rain":Vector2(314,319),"hooves":Vector2(276,656),"thunder":Vector2(428,548),
	"wind":Vector2(632,595),"fire":Vector2(1488,184),"gull":Vector2(157,41),
	"woof":Vector2(961,814),"sneeze":Vector2(1325,323)}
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
var last=0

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
	# In recording mode there is only one action for each local sound.
	for id in PINS:
		var hit=cut.badge(g.canvas,PINS[id],"mic",_visit.bind(id),"Mic_"+id,65.,not cut.ok(id))
		if cut.ok(id):
			var dot=g.slab(hit,Rect2(42,42,34,34),Color("#145e46"),PAPER,17)
			g.glyph(dot,"check",Rect2(5,5,24,24))
	var head=g.slab(g.page,Rect2(618,22,428,93),INK,YELLOW,19,5)
	icon(head,"deck",Rect2(14,9,77,75))
	g.txt(head,"효과음  "+str(cut.count(3))+" / 5",Rect2(100,11,205,70),27,PAPER,true)
	if wanted in cut.REELS[3]:
		var idx=[3,0,2,1,4][cut.REELS[3].find(wanted)]
		var art=g.picture(head,cut.mixing.shot(idx),Rect2(300,12,114,68))
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	else: icon(head,"mic",Rect2(324,10,70,70))
	cut.badge(g.page,Vector2(1581,76),"slate",cut.board.bind(3),"CallSheet",95.,true)

func listen(id):
	if id in LOCATIONS: _visit(LOCATIONS[id])
	else:
		g.fx("knock")
		g.puzzle.notice("마이크를 골라 주세요","sound",.75)

func _visit(id):
	source=id
	armed=false
	g.fx("button")
	g.open("field")

func _prop(id,center:Vector2,width:float,tag:String,which:int):
	var size=TOOLS[id].size*width/TOOLS[id].size.x
	var prop=icon(stage,id,Rect2(center-size*.5,size))
	var tap=g.hotspot(prop,Rect2(Vector2.ZERO,size),_press.bind(which),tag)
	tap.mask=BitMap.new()
	tap.mask.create_from_image_alpha(prop.texture.get_image(),.22)
	tap.item_target=false
	return prop

func detail():
	step=0
	last=-1
	beat_marks=[]
	stage=g.box(g.canvas,g.FULL)
	g._photo(stage,"field_studio",g.FULL).mouse_filter=Control.MOUSE_FILTER_STOP
	var deck=_prop("deck",Vector2(315,626),313.,"Tape",2)
	dial=g.slab(stage,Rect2(275,389,79,61),RED,PAPER,24)
	g.txt(dial,"REC",Rect2(0,2,79,51),23,PAPER,true)
	var pulse=dial.create_tween().set_loops()
	pulse.tween_property(dial,"modulate:a",.49,.61)
	pulse.tween_property(dial,"modulate:a",1.,.62)
	var mic=icon(stage,"mic",Rect2(469,663,206,276))
	mic.rotation=.42
	var steps=2
	right=null
	match source:
		"rain":
			left=_prop("tray",Vector2(1200,681),478.,"TinTray",0)
			right=_prop("rain",Vector2(824,461),366.,"Can",1)
		"hooves":
			left=_prop("hooves",Vector2(824,586),315.,"LeftCup",0)
			right=_prop("hooves",Vector2(1264,586),315.,"RightCup",1)
			right.flip_h=true
			steps=4
		"thunder":
			left=_prop("thunder",Vector2(1055,458),655.,"Sheet",0)
			left.material=ShaderMaterial.new()
			left.material.shader=FLEX
			steps=3
		"wind":
			left=_prop("wind",Vector2(1180,466),205.,"Bottle",0)
			right=_prop("fan",Vector2(780,612),302.,"Breeze",1)
		"fire":
			left=_prop("fire",Vector2(1140,565),501.,"Kettle",0)
			right=_prop("corn",Vector2(769,689),146.,"Kernels",1)
		_:
			left=_prop(source,Vector2(1050,492),513.,"Voice",0)
			steps=1
	var strip=g.slab(stage,Rect2(789,786,480,86),INK,YELLOW,40,6)
	for i in steps:
		var x=240.+97.*(i-(steps-1)*.5)
		var spot=g.slab(strip,Rect2(x-27,16,54,54),Color("#473f42"),PAPER,27)
		beat_marks.append(spot)
	if source=="hooves":
		for i in steps:
			g.glyph(beat_marks[i],"arrow",Rect2(9,9,36,36)).flip_h=i%2==0
	elif source=="rain":
		icon(beat_marks[0],"tray",Rect2(4,4,46,46))
		icon(beat_marks[1],"rain",Rect2(7,7,40,40))
	elif source=="wind" or source=="fire":
		icon(beat_marks[0],"fan" if source=="wind" else "corn",Rect2(6,6,42,42))
		icon(beat_marks[1],source,Rect2(6,6,42,42))
	elif steps==1: g.glyph(beat_marks[0],"sound",Rect2(10,10,34,34))

func _progress(n):
	step=n
	for i in beat_marks.size():
		beat_marks[i].self_modulate=Color(1.3,1.23,.55) if i<step else Color.WHITE
		if i<step and not beat_marks[i].has_node("Lit"):
			var light=g.slab(beat_marks[i],Rect2(3,3,48,48),YELLOW,g.INVISIBLE,24)
			light.name="Lit"
			g.glyph(light,"check",Rect2(8,8,32,32),INK)

func _press(i:int):
	if g.busy: return
	if i==2:
		g.fx("button")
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
