extends "res://rooms/pair.gd"
## Puppet theatre & portrait studio. A reel crosses into the theatre and
## the balloon it releases comes back as the missing photographic prop.
const SOURCE_SCALE = Vector2(1672.0/1664.0, 941.0/936.0)
const BULBS = [Vector2(447,617),Vector2(579,617),Vector2(718,617),Vector2(857,617),Vector2(990,617)]
const STARS = [Vector2(532,249),Vector2(959,310),Vector2(899,247)]
const CUE = [1,4,3]
const POSES = ["","balloon","hat"]
const PRINTS = [Rect2(508,76,122,194),Rect2(654,76,126,194),Rect2(804,76,122,194)]
const PLATE = Rect2(374,151,345,548)
const SHUTTER = Rect2(871,401,357,274)

var lamp_masks := []
var star_masks := []
var spool_wheel:Control
var shade_shader:Shader

func paint():
	if g.room=="C":
		_theatre()
	else:
		_studio()

func detail(id:String):
	match id:
		"rig":
			g.crop("C",Rect2(1200,77,277,704),Rect2(682,68,300,762))
			g.item("spool",Rect2(734,575,119,90)).modulate.a=.42
			g.spot("rig",Rect2(682,68,300,762))
		"fox":
			g.crop("C",Rect2(470,128,523,405),Rect2(387,63,889,688))
			if v("c_moon"): g.item("paper_moon",Rect2(824,189,232,232))
			g.spot("moon",Rect2(783,159,310,299))
			if g.has_item("pass"):
				g.item("pass",Rect2(531,525,228,152)).modulate.a=.56
				g.spot("fox",Rect2(420,312,418,383))
			if g.linked and v("c_done") and not v("c_picked"):
				g.item("balloon",Rect2(437,128,283,388))
				g.spot("prop",Rect2(437,128,283,388))
		"camera":
			_viewfinder()

func act(id:String):
	if g.room=="C":
		await _play(id)
	else:
		await _shoot(id)

# Keep the painted outlines, fibre, and bulb highlights registered to
# their original pixels. The shader controls only light attenuation.
func _shade(point:Vector2, extent:Vector2, strength:float) -> Control:
	if shade_shader==null:
		shade_shader=Shader.new()
		shade_shader.code="""
shader_type canvas_item;
uniform vec2 extent;
uniform float strength;
varying vec2 local;
void vertex() {
	local = VERTEX / extent * 2.0 - 1.0;
}
void fragment() {
	float edge = smoothstep(0.60, 0.99, length(local));
	float lit = smoothstep(0.32, 0.88, dot(COLOR.rgb, vec3(0.30,0.59,0.11)));
	COLOR.rgb *= vec3(1.0) - (1.0 - edge) * lit * strength * vec3(0.86, 0.95, 1.0);
}
"""
	var region=Rect2(point-extent*.5,extent)
	var panel=g.crop(g.room,region,Rect2(region.position/SOURCE_SCALE,extent/SOURCE_SCALE))
	var mask=ShaderMaterial.new()
	mask.shader=shade_shader
	mask.set_shader_parameter("extent",extent/SOURCE_SCALE)
	mask.set_shader_parameter("strength",strength)
	panel.material=mask
	return panel

# Both alternate paintings are registered to the original 1672 × 941 canvas.
# Only reveal the areas vacated by props. The rest keeps the original ink.
func _plate(id:String, rect:Rect2):
	g.crop(id,rect,Rect2(rect.position/SOURCE_SCALE,rect.size/SOURCE_SCALE))

func _theatre():
	if v("c_moon") or g.has_item("paper_moon"):
		_plate("chest_empty",Rect2(74,577,151,140))
	lamp_masks.clear()
	star_masks.clear()
	var ready=v("c_moon") and v("c_reel")
	var steps=int(v("c_steps",0))
	for i in BULBS.size():
		var dimmer=_shade(BULBS[i],Vector2(74,61),.76)
		dimmer.modulate.a=1.0 if ready and not i in CUE.slice(0,steps) and not v("c_done") else 0.0
		lamp_masks.append(dimmer)
		g.spot("lamp"+str(i),Rect2(BULBS[i]/SOURCE_SCALE-Vector2(64,60),Vector2(128,120)))
	for i in STARS.size():
		var star=_shade(STARS[i],Vector2(73,68),.65)
		star.modulate.a=1.0 if ready and i>=steps and not v("c_done") else 0.0
		star_masks.append(star)
	if v("c_moon"):
		g.item("paper_moon",Rect2(722,201,139,139))
	if g.has_item("pass") and v("c_moon") and v("c_reel"):
		g.item("pass",Rect2(1239,640,111,72)).modulate.a=.65
	if v("c_reel"):
		spool_wheel=g.item("spool",Rect2(1248,545,92,71))
		spool_wheel.pivot_offset=spool_wheel.size/2
	elif not g.linked and not g.has_item("spool"):
		g.item("spool",Rect2(1452,166,84,67))
		g.spot("reel",Rect2(1435,127,126,125))
	g.spot("chest",Rect2(20,530,300,236))
	g.spot("moon",Rect2(704,178,167,161))
	g.spot("fox",Rect2(516,319,210,173))
	g.spot("rig",Rect2(1206,70,230,470))
	g.spot("crank",Rect2(1206,540,267,219))
	g.spot("latch",Rect2(1500,315,163,432))
	if v("c_done"):
		if g.linked and not v("c_picked"):
			var balloon=g.item("balloon",Rect2(496,165,166,228))
			balloon.pivot_offset=Vector2(83,228)
			var float_in_air=balloon.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			float_in_air.tween_property(balloon,"rotation",.048,1.75)
			float_in_air.tween_property(balloon,"rotation",-.048,1.75)
			g.spot("prop",Rect2(490,148,193,245))
		elif not g.linked and g.phase=="play":
			g.glyph(g.canvas,"unlocked",Rect2(1548,399,72,72),g.CREAM)

func _play(id:String):
	if g.sel:
		if g.sel=="pass" and id in ["fox","moon","rig","crank","latch"]:
			var target=Vector2(640,545) if g.detail=="fox" else Vector2(645,402)
			if id in ["rig","crank"]: target=Vector2(1294,677) if not g.detail else Vector2(810,612)
			await g.use_item(target)
			g.fx("paper")
			g.open("")
		elif g.sel=="paper_moon" and id in ["moon","fox"] and not v("c_moon"):
			await g.use_item(Vector2(940,305) if g.detail=="fox" else Vector2(792,270))
			g.state.c_moon=true
			g.fx("paper")
			g.open("")
		elif g.sel=="spool" and id in ["rig","crank"] and not v("c_reel"):
			await g.use_item(Vector2(793,620) if g.detail=="rig" else Vector2(1294,580))
			g.state.c_reel=true
			g.fx("key")
			g.open("")
		else:
			g.no()
		return
	match id:
		"chest":
			if not v("c_moon") and not g.has_item("paper_moon"):
				g.give("paper_moon",Vector2(157,641))
			else:
				g.zoom("chest_empty",Rect2(10,517,360,360))
		"reel": g.give("spool",Vector2(1494,181))
		"moon","fox":
			if g.detail=="fox": g.open("")
			else: g.open("fox")
		"rig","crank":
			if not v("c_reel"):
				if g.detail=="rig": g.no()
				else: g.open("rig")
			elif not v("c_moon") or g.has_item("pass"):
				g.open("fox")
			elif v("c_done"):
				g.fx("click")
			else:
				await _cue()
		"prop":
			g.state.c_picked=true
			g.give("balloon",Vector2(581,253))
		"latch":
			if g.linked: g.travel()
			elif v("c_done"): g.win()
			else: g.no()
		_:
			if id.begins_with("lamp"): await _lamp(id.trim_prefix("lamp").to_int())

func _cue():
	g.busy=true
	g.state.c_cued=true
	g.state.c_steps=0
	for dimmer in lamp_masks+star_masks: dimmer.modulate.a=1.0
	g.fx("drawer")
	var spin=spool_wheel.create_tween().set_trans(Tween.TRANS_SINE)
	for angle in [-.16,.11,-.07,0.0]:
		spin.tween_property(spool_wheel,"rotation",angle,.14)
	await spin.finished
	for i in CUE.size():
		var bulb=lamp_masks[CUE[i]]
		var star=star_masks[i]
		g.fx("button")
		bulb.modulate.a=0.0
		star.modulate.a=0.0
		await g.get_tree().create_timer(.52).timeout
		bulb.modulate.a=1.0
		star.modulate.a=1.0
		await g.get_tree().create_timer(.24).timeout
	g.busy=false
	g.refresh()

func _lamp(index:int):
	if not v("c_cued") or v("c_done"):
		g.fx("click")
		return
	var step=int(v("c_steps",0))
	if CUE[step]!=index:
		g.state.c_steps=0
		g.busy=true
		g.fx("reject")
		lamp_masks[index].modulate.a=0.0
		await g.get_tree().create_timer(.18).timeout
		g.busy=false
		g.refresh()
		return
	g.fx("button")
	g.state.c_steps=step+1
	if step+1==CUE.size():
		g.state.c_done=true
		g.fx("accept")
	g.refresh()

func _studio():
	if v("d_thread"):
		_plate("studio_empty",Rect2(990,754,476,168))
	if v("d_hat"):
		_plate("studio_empty",Rect2(1005,476,171,147))
	g.spot("prints",Rect2(478,35,467,240))
	g.spot("sit",Rect2(960,342,280,415))
	g.spot("thread",Rect2(1255,771,241,145))
	g.spot("camera",Rect2(307,273,413,500))
	g.spot("bath",Rect2(5,384,246,133))
	g.spot("door",Rect2(1440,121,224,581))
	if g.phase!="play": return
	for i in int(v("d_count",0)):
		g.glyph(g.canvas,"check",Rect2(PRINTS[i].get_center().x-20,280,40,40),Color("#99261d"))
	if v("d_count",0)==3 and not g.has_item("key"):
		g.item("key",Rect2(21,418,140,47))

func _shoot(id:String):
	match id:
		"camera":
			if v("d_count",0)==3: g.zoom("D",Rect2(485,36,460,253))
			else: g.open("camera")
		"plate": await _change_slide()
		"expose": await _expose()
		"prints":
			if not g.linked and g.sel=="spool":
				await g.use_item(Vector2(715,125))
				g.give("balloon",Vector2(715,125))
			elif not g.sel: g.zoom("D",Rect2(485,36,460,253))
			else: g.no()
		"sit":
			if not g.sel and not v("d_hat"):
				g.state.d_hat=true
				g.give("hat",Vector2(1083,535))
			elif not g.sel: g.zoom("studio_empty",Rect2(939,326,339,425))
			else: g.no()
		"thread":
			if g.sel or v("d_thread"): g.no()
			else:
				g.state.d_thread=true
				g.give("spool",Vector2(1377,837))
		"bath":
			if v("d_count",0)==3 and not g.has_item("key"): g.give("key",Vector2(92,444))
			else: g.zoom("D",Rect2(0,325,318,216))
		"door":
			if g.sel=="key" and v("d_count",0)==3:
				await g.use_item(Vector2(1500,431))
				g.win()
			else: g.no()

func _viewfinder():
	var ink=Color("#241e1b")
	var trim=Color("#bea17b")
	var panel=g.slab(g.canvas,Rect2(304,85,1056,671),ink,trim,24,8)
	g.slab(panel,Rect2(48,46,389,588),Color("#0f0c0b"),trim,7)
	var pose=POSES.find(v("d_slide",""))
	g.crop("D",PRINTS[pose],PLATE)
	g.spot("plate",PLATE)
	# The reference strip stays mounted while working on the removable slide.
	g.crop("D",Rect2(491,54,450,229),Rect2(800,126,496,252))
	for i in 3:
		var x=883+163*i
		if i<int(v("d_count",0)):
			g.glyph(g.canvas,"check",Rect2(x-23,327,46,46),Color("#922620"))
		elif i==int(v("d_count",0)):
			var cursor=g.glyph(g.canvas,"chevron",Rect2(x-16,89,32,32),g.CREAM)
			cursor.pivot_offset=Vector2(16,16)
			cursor.rotation=PI/2.0
	g.crop("D",Rect2(316,268,407,312),SHUTTER)
	g.slab(g.canvas,Rect2(1006,628,88,88),ink,trim,44)
	g.glyph(g.canvas,"photo",Rect2(1024,646,52,52))
	g.spot("expose",SHUTTER.grow(35))

func _change_slide():
	var slide:String=v("d_slide","")
	if g.sel:
		if g.sel not in ["hat","balloon"]:
			g.no()
			return
		var placing:String=g.sel
		await g.use_item(PLATE.get_center())
		g.state.d_slide=placing
		if slide: g.give(slide,PLATE.get_center())
		else: g.refresh()
	elif slide:
		g.state.d_slide=""
		g.give(slide,PLATE.get_center())
	else:
		g.fx("paper")

func _expose():
	var i=int(v("d_count",0))
	if i>=3: return
	if g.sel:
		await _change_slide()
		return
	g.busy=true
	g.fx("click")
	var correct=v("d_slide","")==POSES[i]
	var flash=g.slab(g.canvas,PLATE,Color("#fff6e2") if correct else Color("#ad382b"))
	var t=flash.create_tween()
	t.tween_property(flash,"modulate:a",0.0,.34)
	await t.finished
	flash.queue_free()
	g.busy=false
	if not correct:
		g.fx("reject")
		return
	g.state.d_count=i+1
	g.state.d_slide=""
	if i==2:
		g.fx("accept")
		g.open("")
	else:
		g.fx("button")
		g.refresh()
