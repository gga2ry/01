extends "res://rooms/puzzle.gd"
## Paper theatre and ink studio. Each room has its own props and task sequence.
const SOURCE_SCALE = Vector2(1672.0/1664.0, 941.0/936.0)
const BULBS = [Vector2(447,617),Vector2(579,617),Vector2(718,617),Vector2(857,617),Vector2(990,617)]
const STARS = [Vector2(532,249),Vector2(959,310),Vector2(899,247)]
const CUE = [1,4,3]
const POSES = ["","balloon","hat"]
const PRINT_ART = [Rect2(518,90,100,165),Rect2(668,90,99,165),Rect2(816,90,98,165)]
const SEAT = [977,595,996,585,1017,580,1161,580,1190,592,1191,611,1179,618,1110,624,1012,623,976,614]
const HAT = [1016,583,1019,575,1032,571,1043,571,1042,534,1036,507,
	1048,502,1107,499,1143,502,1137,536,1138,571,1157,573,
	1165,581,1156,591,1133,597,1043,598,1022,593]
const STUDIO = Rect2(0,0,1672,941)
const ROOM = Rect2(0,0,1664,936)
const BALLOON = Rect2(1033,127,190,251)
const CHAIR = Rect2(932,106,397,748)
const FINDER = Rect2(384,114,351,660)
const RELEASE = Vector2(1034,589)
const PRINTS = [Rect2(508,76,122,194),Rect2(654,76,126,194),Rect2(804,76,122,194)]
const CAMERA = [316,449,355,308,395,290,455,278,473,299,499,299,500,320,
	594,353,596,344,652,339,654,381,665,390,704,387,710,416,705,445,
	663,445,654,459,654,510,674,514,674,530,652,531,652,542,583,544,
	581,556,551,557,543,580,316,580]
const RIG_REGION = Rect2(1200,77,277,704)
const RIG_VIEW = Rect2(682,68,300,762)
const FOX = [535,409,569,387,596,387,624,412,638,403,666,396,681,377,
	662,377,670,363,644,345,663,343,660,329,687,335,707,327,722,312,
	726,335,708,373,729,361,751,334,760,341,731,385,710,399,696,429,
	698,462,708,474,687,474,679,433,657,437,645,455,655,474,632,476,
	626,461,618,475,607,477,611,451,624,432,593,442,568,434,550,411]
const CRANK = [1219,731,1222,594,1230,575,1251,555,1287,545,1316,551,
	1340,565,1354,582,1359,600,1392,603,1392,649,1404,677,1463,679,
	1470,685,1467,703,1410,700,1407,692,1393,688,1393,731,1399,737,
	1399,756,1238,763,1215,748]

var lamp_masks := []
var star_masks := []
var spool_wheel:Control
var shade_shader:Shader
var edge_shader:Shader
var thread_shader:Shader

# Map the same painted outline into the room and its enlarged puzzle view.
func _outline(id:String, points:Array, kind:String, source:=STUDIO, view:=ROOM):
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
		_stage_lighting()
		_theatre()
	else:
		_studio_lighting()
		_studio()

func _stage_lighting():
	if v("c_done"):
		g.look(Vector2(1290,455),1.12,Color("#d8c3b9"),Vector2(1580,512),Color(1.32,1.22,.97),500)
	elif v("c_cued"):
		g.look(Vector2(762,480),1.14,Color("#827897"),Vector2(722,538),Color(1.13,1.04,.92),650)
	elif v("c_admit") and v("c_moon"):
		g.look(Vector2(1220,418),1.12,Color("#c4b1b2"),Vector2(1360,392),Color(1.23,1.13,.99),565)
	elif not v("c_moon") and g.has_item("paper_moon"):
		g.look(Vector2(620,388),1.06,Color("#bdaaaa"),Vector2(756,307),Color(1.2,1.14,1.06),480)
	elif g.has_item("pass"):
		g.look(Vector2(670,416),1.08,Color("#c6b4b3"),Vector2(653,386),Color(1.23,1.12,.96),385)
	else:
		g.look(Vector2(470,501),1.05,Color("#bdb1ba"),Vector2(160,598),Color(1.19,1.1,.94),550)

func _studio_lighting():
	var count=int(v("d_count",0))
	if g.phase!="play" or g.has_item("key"):
		g.look(Vector2(1380,400),1.13,Color("#e8d4ba"),Vector2(1500,431),Color(1.17,1.1,1.04),565)
	elif count==3:
		# The developing tray is the one place still exposed to a safelight.
		g.look(Vector2(270,442),1.15,Color("#a74545"),Vector2(154,450),Color(1.14,.84,.73),485)
	elif count==1 and not v("d_thread"):
		g.look(Vector2(1120,615),1.08,Color("#b5bcd2"),Vector2(1265,796),Color(1.13,1.09,1.0),455)
	elif v("d_thread") and not v("d_freed") and count<2:
		g.look(Vector2(775,267),1.07,Color("#b9c0ce"),Vector2(709,150),Color(1.14,1.09,1.03),520)
	elif count==2:
		g.look(Vector2(989,459),1.12,Color("#d5b299"),Vector2(1100,476),Color(1.11,1.05,1.03),520)
	elif count==1:
		g.look(Vector2(1025,388),1.12,Color("#bbc1d6"),Vector2(1110,340),Color(1.1,1.09,1.05),548)
	elif v("d_hat"):
		g.look(Vector2(711,407),1.06,Color("#c9c2bc"),Vector2(536,464),Color(1.13,1.1,1.04),620)
	else:
		g.look(Vector2(832,468),1.0,Color("#e2dcd7"),Vector2(1075,525),Color(1.07,1.06,1.03),590)

func _mat(r:Rect2):
	g.slab(g.canvas,r.grow(10),Color("#efe0c3"),Color("#35261a"),2,9)

func detail(id:String):
	match id:
		"rig":
			_mat(RIG_VIEW)
			g.crop("C",RIG_REGION,RIG_VIEW)
			_outline("crank",CRANK,"action",RIG_REGION,RIG_VIEW)
		"fox":
			var view=Rect2(387,63,889,688)
			_mat(view)
			g.crop("C",Rect2(470,128,523,405),view)
			if v("c_moon"):
				g.item("paper_moon",Rect2(833,198,214,214))
			else:
				_circle("moon",Vector2(940,305),102,"action")
			if g.has_item("pass"):
				_outline("fox",FOX,"action",Rect2(470,128,523,405),view)
		"prints":
			var paper=Rect2(372,146,920,506)
			_mat(paper)
			var strip=g.crop("D",Rect2(485,36,460,253),paper)
			if v("d_freed"): _thread_mask(strip)
			if not v("d_freed"):
				g.spot("balloon_print",Rect2(710,226,252,388))
		"camera": _viewfinder()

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
		if not g.has_item("pass") and not v("c_admit"):
			g.pickup("ticket","pass",Rect2(97,593,111,56))
	else:
		# The paper clouds in front of the moon stay in the chest.
		_outline("chest",[93,672,92,640,102,619,120,604,141,596,161,596,
			184,604,203,622,214,643,215,663,197,683,191,696,184,678,
			167,673,155,676,142,661,127,656,109,661,98,681],"take")
	lamp_masks.clear()
	star_masks.clear()
	var steps=int(v("c_steps",0))
	for i in BULBS.size():
		var dimmer=_shade(BULBS[i],Vector2(74,61),.76)
		dimmer.modulate.a=1.0 if not i in CUE.slice(0,steps) and not v("c_done") else 0.0
		lamp_masks.append(dimmer)
		if v("c_cued") and not v("c_done"):
			_circle("lamp"+str(i),BULBS[i]/SOURCE_SCALE,27,"action")
	for i in STARS.size():
		var star=_shade(STARS[i],Vector2(73,68),.65)
		star.modulate.a=1.0 if i>=steps and not v("c_done") else 0.0
		star_masks.append(star)
	if v("c_moon"):
		g.item("paper_moon",Rect2(729,207,126,126))
	else:
		_circle("moon",Vector2(792,270),60,"inspect")
	if g.has_item("pass"):
		_outline("fox",FOX,"inspect")
	if v("c_reel"):
		spool_wheel=g.item("spool",Rect2(1248,545,92,71))
		spool_wheel.pivot_offset=spool_wheel.size/2
	else:
		if not g.has_item("spool"):
			g.pickup("reel","spool",Rect2(1456,156,82,75))
		_circle("rig",Vector2(1285,142),42,"inspect")
		_circle("rig",Vector2(1392,142),34,"inspect")
		_circle("rig",Vector2(1346,285),29,"inspect")
		g.spot("rig",Rect2(1312,454,37,72),"inspect")
		g.spot("rig",Rect2(1352,480,38,67),"inspect")
	if not v("c_done"):
		_outline("crank",CRANK,"action" if v("c_reel") else "inspect")
	if v("c_done"):
		_outline("latch",[1524,321,1640,314,1643,760,1524,734],"travel")
	else:
		g.spot("latch",Rect2(1573,490,69,39))

func _play(id:String):
	if g.sel:
		if g.sel=="pass" and id=="fox":
			await g.use_item(Vector2(695,560) if g.detail=="fox" else Vector2(645,402))
			g.state.c_admit=true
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
		"ticket": g.give("pass",Vector2(152,621))
		"reel": g.give("spool",Vector2(1497,194))
		"moon","fox":
			if g.detail=="fox": g.no()
			else: g.open("fox")
		"rig","crank":
			if not v("c_reel"):
				if g.detail=="rig": g.no()
				else: g.open("rig")
			elif not v("c_moon") or not v("c_admit"):
				g.no()
			else:
				await _cue()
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

# The wall print and the chair are connected by a single coloured line.
# Once it is wound up, reveal the adjacent paper only under the red ink.
func _thread_mask(panel:TextureRect):
	if thread_shader==null:
		thread_shader=Shader.new()
		thread_shader.code="""
shader_type canvas_item;
void fragment() {
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	if (pixel.x > 718.0 && pixel.x < 992.0 && pixel.y > 266.0 && pixel.y < 753.0) {
		// Cover both antialiased edges. Preserve the ink of the chair leg
		// instead of sampling pale paper across its outline.
		vec2 dx = vec2(TEXTURE_PIXEL_SIZE.x,0.0);
		vec3 left = texture(TEXTURE, UV - dx*1.6).rgb;
		vec3 right = texture(TEXTURE, UV + dx*1.6).rgb;
		float red = max(COLOR.r-COLOR.g, max(left.r-left.g, right.r-right.g));
		red = smoothstep(0.11, 0.19, red);
		vec3 paper = texture(TEXTURE, UV-dx*8.0).rgb;
		if (pixel.x > 974.0) {
			paper = vec3(COLOR.g*1.12,COLOR.g,COLOR.g*0.9);
		}
		COLOR.rgb = mix(COLOR.rgb, paper, red);
	}
}
"""
	var mask=ShaderMaterial.new()
	mask.shader=thread_shader
	panel.material=mask

func _pose()->String:
	return v("d_slide","") if v("d_hat") else "hat"

func _studio():
	var count=int(v("d_count",0))
	if v("d_thread"):
		_plate("studio_empty",Rect2(990,743,478,179))
	else:
		_outline("thread",[1335,833,1342,815,1353,806,1363,806,1371,814,1415,819,
			1425,825,1429,845,1420,866,1408,876,1398,875,1390,866,1342,857,1336,850],"take")
	if _pose()!="hat":
		_plate("studio_empty",Rect2(1000,476,185,139))
	if v("d_freed"):
		var lead=Rect2(716,263,279,493)
		_thread_mask(g.crop("D",lead,Rect2(lead.position/SOURCE_SCALE,lead.size/SOURCE_SCALE)))
	if count<3:
		_chair(STUDIO,ROOM)
		# The red thread leads to just the centre print. Gaps are bare wall.
		for i in PRINTS.size():
			var photo:Rect2=PRINTS[i]
			g.spot("balloon_print" if i==1 else "prints",
				Rect2(photo.position/SOURCE_SCALE,photo.size/SOURCE_SCALE),"inspect")
		_outline("camera",CAMERA,"inspect")
	g.spot("door",Rect2(1473,95,191,588),"travel" if g.has_item("key") else "action")
	if g.phase!="play": return
	for i in count:
		var center:Vector2=PRINTS[i].get_center()/SOURCE_SCALE
		g.glyph(g.canvas,"check",Rect2(center.x-17,270,34,34),Color("#99261d"))
	if count==3 and not g.has_item("key"):
		g.pickup("bath","key",Rect2(32,430,114,34))

# Both views use the same source coordinates. Fitting the hat restores
# the ink in the original painting, including its shadow on the chair.
func _chair(source:Rect2,view:Rect2):
	var pose=_pose()
	if pose=="hat":
		_outline("hat",HAT,"take",source,view)
		return
	if pose=="balloon":
		var scale=view.size/source.size
		g.pickup("balloon","balloon",Rect2(view.position+(BALLOON.position-source.position)*scale,BALLOON.size*scale))
	else:
		# The balloon's string can also be attached directly to the top rail.
		_outline("seat",[1054,408,1074,383,1113,364,1160,359,1198,367,
			1220,381,1235,411,1215,412,1204,392,1184,380,1151,375,
			1119,378,1088,393,1072,413],"action",source,view)
	_outline("seat",SEAT,"action",source,view)

func _shoot(id:String):
	if g.sel:
		if id in ["seat","hat","balloon"] and g.sel in ["hat","balloon"]:
			await _arrange(g.sel)
		elif id=="balloon_print" and g.sel=="spool" and not v("d_freed"):
			var target=Vector2(838,300) if g.detail=="prints" else Vector2(715,125)
			await g.use_item(target)
			g.state.d_freed=true
			g.detail=""
			g.give("balloon",target)
		elif id=="door" and g.sel=="key" and v("d_count",0)==3:
			await g.use_item(Vector2(1500,431))
			g.win()
		else:
			g.no()
		return
	match id:
		"camera": g.open("camera")
		"expose": await _expose()
		"prints","balloon_print":
			if not g.detail: g.open("prints")
			else: g.no()
		"hat","balloon": await _arrange("")
		"thread":
			g.state.d_thread=true
			g.give("spool",Vector2(1377,837))
		"bath": g.give("key",Vector2(90,445))
		"seat","door": g.no()

func _viewfinder():
	# Show the real set, not an enlarged copy of the thumbnail to match.
	var ink=Color("#241e1b")
	var paper=Color("#efe0c3")
	g.slab(g.canvas,Rect2(337,70,990,748),ink,paper,10,8)
	_mat(FINDER)
	var photo=g.crop("D" if _pose()=="hat" else "studio_empty",CHAIR,FINDER)
	if v("d_freed"): _thread_mask(photo)
	_chair(CHAIR,FINDER)
	var current=int(v("d_count",0))
	for i in PRINT_ART.size():
		var x=814+i*154
		var r=Rect2(x,192,126,210)
		g.slab(g.canvas,r.grow(9),paper)
		g.crop("D",PRINT_ART[i],r)
		if i<current:
			g.glyph(g.canvas,"check",Rect2(x+41,420,44,44),paper)
		elif i==current:
			var arrow=g.glyph(g.canvas,"chevron",Rect2(x+46,130,34,34),paper)
			arrow.pivot_offset=Vector2(17,17)
			arrow.rotation=PI/2.0
	g.slab(g.canvas,Rect2(RELEASE-Vector2(63,63),Vector2(126,126)),Color("#973227"),paper,63,4)
	g.glyph(g.canvas,"photo",Rect2(RELEASE-Vector2(33,33),Vector2(66,66)),paper)
	_circle("expose",RELEASE,63,"action")

func _prop_center(prop:String)->Vector2:
	var center=Vector2(1086,549) if prop=="hat" else BALLOON.get_center()
	if g.detail=="camera":
		return FINDER.position+(center-CHAIR.position)*FINDER.size/CHAIR.size
	return center/SOURCE_SCALE

func _arrange(placing:String):
	var old=_pose()
	if placing: await g.use_item(_prop_center(placing))
	g.state.d_hat=true
	g.state.d_slide=placing
	if old: g.give(old,_prop_center(old))
	else: g.refresh()

func _expose():
	var i=int(v("d_count",0))
	if i>=POSES.size(): return
	g.busy=true
	g.fx("click")
	var correct=_pose()==POSES[i]
	var flash=g.slab(g.canvas,FINDER,Color("#fff6e2") if correct else Color("#ad382b"))
	var t=flash.create_tween()
	t.tween_property(flash,"modulate:a",0.0,.34)
	await t.finished
	flash.queue_free()
	g.busy=false
	if not correct:
		g.fx("reject")
		return
	g.state.d_count=i+1
	if i==1:
		# The exposed balloon stays on its print. The seat is free for the hat.
		g.state.d_slide=""
	g.fx("accept" if i==2 else "button")
	g.open("")
