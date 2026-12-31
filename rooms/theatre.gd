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
const SHUTTER = Rect2(890,390,321,246)
const CAMERA = [316,449,355,308,395,290,455,278,473,299,499,299,500,320,
	594,353,596,344,652,339,654,381,665,390,704,387,710,416,705,445,
	663,445,654,459,654,510,674,514,674,530,652,531,652,542,583,544,
	581,556,551,557,543,580,316,580]
const CAMERA_REGION = Rect2(316,268,407,312)
const RIG_REGION = Rect2(1200,77,277,704)
const RIG_VIEW = Rect2(682,68,300,762)
const CRANK = [1219,731,1222,594,1230,575,1251,555,1287,545,1316,551,
	1340,565,1354,582,1359,600,1392,603,1392,649,1404,677,1463,679,
	1470,685,1467,703,1410,700,1407,692,1393,688,1393,731,1399,737,
	1399,756,1238,763,1215,748]

var lamp_masks := []
var star_masks := []
var spool_wheel:Control
var shade_shader:Shader
var edge_shader:Shader

# Map the same painted outline into the room and its enlarged puzzle view.
func _outline(id:String, points:Array, kind:String, source:=Rect2(0,0,1672,941), view:=Rect2(0,0,1664,936)):
	var mapped=[]
	for i in range(0, points.size(), 2):
		var pixel=Vector2(points[i],points[i+1])
		var p=view.position+(pixel-source.position)*view.size/source.size
		mapped.append(p.x)
		mapped.append(p.y)
	g.shape(id,mapped,kind)

func _circle(id:String, center:Vector2, radius:float, kind:String):
	var points=[]
	for i in 24:
		var p=center+Vector2.from_angle(i*TAU/24.0)*radius
		points.append(p.x)
		points.append(p.y)
	return g.shape(id,points,kind)

func paint():
	if g.room=="C":
		_theatre()
	else:
		_studio()

func detail(id:String):
	match id:
		"rig":
			g.crop("C",RIG_REGION,RIG_VIEW)
			g.item("spool",Rect2(734,575,119,90)).modulate.a=.42
			_outline("crank",CRANK,"action",RIG_REGION,RIG_VIEW)
		"fox":
			g.crop("C",Rect2(470,128,523,405),Rect2(387,63,889,688))
			if v("c_moon"):
				g.item("paper_moon",Rect2(833,198,214,214))
			else:
				_circle("moon",Vector2(940,305),102,"action")
			if g.has_item("pass"):
				g.item("pass",Rect2(531,525,228,152)).modulate.a=.56
				g.spot("fox",Rect2(538,538,214,126))
		"prints":
			g.crop("D",Rect2(485,36,460,253),Rect2(372,146,920,506))
			if not g.linked and not g.has_item("balloon") and v("d_slide","")!="balloon" and v("d_count",0)<2:
				g.spot("balloon_print",Rect2(710,226,252,388))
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

# Feather the outer margins where the two paintings differ in paper grain.
# Measure in local pixels as AtlasTexture UVs still refer to the full room.
func _plate(id:String, rect:Rect2):
	if edge_shader==null:
		edge_shader=Shader.new()
		edge_shader.code="""
shader_type canvas_item;
uniform vec2 extent;
varying vec2 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	vec2 edge = min(local, extent-local);
	COLOR.a *= smoothstep(0.0, 13.0, min(edge.x, edge.y));
}
"""
	var plate=g.crop(id,rect,Rect2(rect.position/SOURCE_SCALE,rect.size/SOURCE_SCALE))
	var mask=ShaderMaterial.new()
	mask.shader=edge_shader
	mask.set_shader_parameter("extent",rect.size/SOURCE_SCALE)
	plate.material=mask

func _theatre():
	if v("c_moon") or g.has_item("paper_moon"):
		_plate("chest_empty",Rect2(74,577,160,140))
	else:
		# The paper clouds in front of the moon stay in the chest.
		_outline("chest",[93,672,92,640,102,619,120,604,141,596,161,596,
			184,604,203,622,214,643,215,663,197,683,191,696,184,678,
			167,673,155,676,142,661,127,656,109,661,98,681],"take")
	lamp_masks.clear()
	star_masks.clear()
	var ready=v("c_moon") and v("c_reel")
	var steps=int(v("c_steps",0))
	for i in BULBS.size():
		var dimmer=_shade(BULBS[i],Vector2(74,61),.76)
		dimmer.modulate.a=1.0 if ready and not i in CUE.slice(0,steps) and not v("c_done") else 0.0
		lamp_masks.append(dimmer)
		if v("c_cued") and not v("c_done"):
			_circle("lamp"+str(i),BULBS[i]/SOURCE_SCALE,27,"action")
	for i in STARS.size():
		var star=_shade(STARS[i],Vector2(73,68),.65)
		star.modulate.a=1.0 if ready and i>=steps and not v("c_done") else 0.0
		star_masks.append(star)
	if v("c_moon"):
		g.item("paper_moon",Rect2(729,207,126,126))
	else:
		_circle("moon",Vector2(792,270),60,"inspect")
	if g.has_item("pass"):
		_outline("fox",[535,409,569,387,596,387,624,412,638,403,666,396,681,377,
			662,377,670,363,644,345,663,343,660,329,687,335,707,327,722,312,
			726,335,708,373,729,361,751,334,760,341,731,385,710,399,696,429,
			698,462,708,474,687,474,679,433,657,437,645,455,655,474,632,476,
			626,461,618,475,607,477,611,451,624,432,593,442,568,434,550,411],"inspect")
	if v("c_reel"):
		spool_wheel=g.item("spool",Rect2(1248,545,92,71))
		spool_wheel.pivot_offset=spool_wheel.size/2
	else:
		if not g.linked and not g.has_item("spool"):
			g.item("spool",Rect2(1452,166,84,67))
			g.shape("reel",[1469,170,1494,166,1519,170,1519,179,1514,184,
				1514,215,1520,220,1516,229,1494,233,1471,229,1468,220,
				1474,215,1474,184,1469,179],"take")
		_circle("rig",Vector2(1285,142),42,"inspect")
		_circle("rig",Vector2(1392,142),34,"inspect")
		_circle("rig",Vector2(1346,285),29,"inspect")
		g.spot("rig",Rect2(1312,454,37,72),"inspect")
		g.spot("rig",Rect2(1352,480,38,67),"inspect")
	if not v("c_done"):
		_outline("crank",CRANK,"action" if v("c_reel") else "inspect")
	if g.linked or v("c_done"):
		_outline("latch",[1524,321,1640,314,1643,760,1524,734],"travel")
	else:
		g.spot("latch",Rect2(1573,490,69,39))
	if v("c_done"):
		if g.linked and not v("c_picked"):
			var balloon=g.item("balloon",Rect2(496,165,166,228))
			balloon.pivot_offset=Vector2(83,228)
			var target=_circle("prop",Vector2(579,238),67,"take")
			target.pivot_offset=balloon.position+balloon.pivot_offset-target.position
			var float_in_air=balloon.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			for angle in [.048,-.048]:
				float_in_air.tween_property(balloon,"rotation",angle,1.75)
				float_in_air.parallel().tween_property(target,"rotation",angle,1.75)
		elif not g.linked and g.phase=="play":
			g.glyph(g.canvas,"unlocked",Rect2(1548,399,72,72),g.CREAM)

func _play(id:String):
	if id=="latch" and g.linked:
		g.travel()
		return
	if g.sel:
		if g.sel=="pass" and id=="fox":
			await g.use_item(Vector2(645,601) if g.detail=="fox" else Vector2(645,402))
			g.fx("paper")
			g.open("")
		elif g.sel=="paper_moon" and id=="moon" and not v("c_moon"):
			await g.use_item(Vector2(940,305) if g.detail=="fox" else Vector2(792,270))
			g.state.c_moon=true
			g.fx("paper")
			g.open("")
		elif g.sel=="spool" and id=="crank" and not v("c_reel"):
			await g.use_item(Vector2(793,620) if g.detail=="rig" else Vector2(1294,580))
			g.state.c_reel=true
			g.fx("key")
			g.open("")
		else:
			g.no()
		return
	match id:
		"chest": g.give("paper_moon",Vector2(157,641))
		"reel": g.give("spool",Vector2(1494,181))
		"moon","fox":
			if g.detail=="fox": g.no()
			else: g.open("fox")
		"rig","crank":
			if not v("c_reel"):
				if g.detail=="rig": g.no()
				else: g.open("rig")
			elif not v("c_moon") or g.has_item("pass"):
				g.no()
			else:
				await _cue()
		"prop":
			g.state.c_picked=true
			g.give("balloon",Vector2(581,253))
		"latch":
			if v("c_done"): g.win()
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
		_plate("studio_empty",Rect2(990,743,478,179))
	else:
		_outline("thread",[1335,833,1342,815,1353,806,1363,806,1371,814,1415,819,
			1425,825,1429,845,1420,866,1408,876,1398,875,1390,866,1342,857,1336,850],"take")
	if v("d_hat"):
		_plate("studio_empty",Rect2(1000,476,185,139))
	else:
		_outline("sit",[1016,583,1019,575,1032,571,1043,571,1042,534,1036,507,
			1048,502,1107,499,1143,502,1137,536,1138,571,1157,573,
			1165,581,1156,591,1133,597,1043,598,1022,593],"take")
	if v("d_count",0)<3:
		# The red thread leads to just the centre print. Gaps are bare wall.
		for i in PRINTS.size():
			var photo:Rect2=PRINTS[i]
			g.spot("balloon_print" if i==1 else "prints",
				Rect2(photo.position/SOURCE_SCALE,photo.size/SOURCE_SCALE),"inspect")
		_outline("camera",CAMERA,"inspect")
	g.spot("door",Rect2(1473,95,191,588),"travel" if g.has_item("key") else "action")
	if g.phase!="play": return
	for i in int(v("d_count",0)):
		g.glyph(g.canvas,"check",Rect2(PRINTS[i].get_center().x-20,280,40,40),Color("#99261d"))
	if v("d_count",0)==3 and not g.has_item("key"):
		g.item("key",Rect2(21,418,140,47))
		g.shape("bath",[22,446,44,433,64,431,74,420,84,420,98,432,161,433,
			161,445,155,456,139,456,137,446,99,447,87,459,74,460,
			64,450,52,451,40,464,25,456],"take")

func _shoot(id:String):
	if g.sel:
		if id=="plate" and g.sel in ["hat","balloon"]:
			await _change_slide()
		elif id=="balloon_print" and not g.linked and g.sel=="spool":
			var target=Vector2(838,300) if g.detail=="prints" else Vector2(715,125)
			await g.use_item(target)
			if g.detail: g.open("")
			g.give("balloon",target)
		elif id=="door" and g.sel=="key" and v("d_count",0)==3:
			await g.use_item(Vector2(1500,431))
			g.win()
		else:
			g.no()
		return
	match id:
		"camera": g.open("camera")
		"plate": await _change_slide()
		"expose": await _expose()
		"prints","balloon_print":
			if not g.detail: g.open("prints")
			else: g.no()
		"sit":
			g.state.d_hat=true
			g.give("hat",Vector2(1083,535))
		"thread":
			g.state.d_thread=true
			g.give("spool",Vector2(1377,837))
		"bath": g.give("key",Vector2(92,444))
		"door": g.no()

func _viewfinder():
	var ink=Color("#241e1b")
	var trim=Color("#bea17b")
	var panel=g.slab(g.canvas,Rect2(304,85,1056,671),ink,trim,24,8)
	g.slab(panel,Rect2(48,46,389,588),Color("#0f0c0b"),trim,7)
	var pose=POSES.find(v("d_slide",""))
	g.crop("D",PRINTS[pose],PLATE)
	g.spot("plate",PLATE,"take" if pose else "action")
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
	g.crop("D",CAMERA_REGION,SHUTTER)
	_outline("expose",CAMERA,"action",CAMERA_REGION,SHUTTER)
	g.slab(g.canvas,Rect2(1006,642,88,88),ink,trim,44)
	g.glyph(g.canvas,"photo",Rect2(1024,660,52,52))
	_circle("expose",Vector2(1050,686),44,"action")

func _change_slide():
	var slide:String=v("d_slide","")
	if g.sel:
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
