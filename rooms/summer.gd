extends "res://rooms/puzzle.gd"
## A felt rabbit with a torn seam, and a classroom eclipse experiment.
## The two paintings have separate inventories and independent solutions.

const THREADS := [Rect2(1016,97,66,82), Rect2(1084,97,64,82), Rect2(1151,97,61,82)]
const MINERALS := [Rect2(1189,400,74,74), Rect2(1263,400,74,74),
	Rect2(1350,400,74,74), Rect2(1420,400,74,74)]
const SPECTRUM := [1,3,2,0]  # white light, amber, green, violet
const JARS := [Rect2(1202,162,66,107),Rect2(1264,162,66,107),
	Rect2(1339,162,66,107),Rect2(1417,162,66,107)]
const HEIGHTS := [2,1,0,3] # all four specimens stand on the same shelf
const E_SCALE := Vector2(1664./1672.,936./941.)
const DISC := Rect2(741,413,182,182)
const OFFSETS := [-161,-106,-51,0,51,106,161]
const ALIGN := [2,3,4]
const RABBIT := Rect2(861,225,390,320)
const TOY_VIEW := Rect2(442,81,780,640)
const GOLD := Color("#ffd78e")
const WALNUT := Color("#372117")
const INK := Color("#13262e")
const PAPER := Color("#ffebbc")
const SEAM := """
shader_type canvas_item;
uniform vec4 region;
uniform vec2 feather;
uniform int mask_kind;
void fragment() {
    vec2 p = (UV / TEXTURE_PIXEL_SIZE - region.xy) / region.zw;
    vec2 edge = smoothstep(vec2(0.0),feather,min(p,1.0-p));
    COLOR.a *= edge.x * edge.y;
    vec2 q = p * 2.0 - 1.0;
    if (mask_kind == 1) {
        // A tilted capsule follows the loose reel including its cast shadow.
        q.y -= .19*q.x;
        q.x = max(0.0,abs(q.x)-.46)*1.72;
        COLOR.a *= 1.0-smoothstep(.76,1.0,length(q));
    } else {
        COLOR.a *= 1.0-smoothstep(.78,1.0,length(q));
    }
}
"""
var cutout: Shader
var occluder: Control

func combine(a:String, b:String) -> String:
	if (a=="pin" and b=="spool") or (b=="pin" and a=="spool"):
		return "needle"
	return ""

func paint():
	if g.room=="E":
		_lamplight()
		_workshop()
	else:
		_daylight()
		_lab()

func _lamplight():
	var warm := Color(1.19,1.08,.94)
	var dusk := Color(.76,.72,.79)
	if v("mended"):
		g.look(Vector2(1165,443),1.06,Color(.95,.91,.92),Vector2(1480,427),warm,630)
	elif not v("eye"):
		var focus := Vector2(1052,306) if v("off_rug") else Vector2(1425,802)
		g.look(Vector2(1050,540),1.02,Color(.86,.81,.86),focus,warm,650)
	elif not v("sorted"):
		g.look(Vector2(1076,405),1.09,dusk,Vector2(1072,368),warm,640)
	elif not v("unboxed") or not (v("pin_taken") and v("patch_taken")):
		g.look(Vector2(525,514),1.08,dusk,Vector2(658,661),warm,630)
		_glow(Vector2(763,748),98,Color(1,.65,.24,.23))
	elif not v("thread"):
		g.look(Vector2(914,656),1.1,dusk,Vector2(974,834),warm,520)
	else:
		g.look(Vector2(1046,415),1.14,dusk,Vector2(1050,381),warm,445)

func _daylight():
	var blue := Color(.65,.73,.89)
	var gold := Color(1.23,1.13,.94)
	if v("drawer"):
		g.look(Vector2(1180,421),1.08,Color(.97,.97,1),Vector2(1582,485),gold,635)
	elif v("eclipse"):
		g.look(Vector2(786,659),1.13,Color(.52,.61,.78),Vector2(801,638),gold,455)
	elif v("loaded") or g.has_item("button"):
		var total:bool=v("phase",0)==2
		g.look(Vector2(795,358),1.11,Color(.46,.54,.69) if total else blue,Vector2(760,376),Color(.86,.96,1.15) if total else gold,525)
	elif v("light"):
		g.look(Vector2(1284,294),1.14,blue,Vector2(1355,230),gold,440)
	elif v("lamp"):
		g.look(Vector2(1036,468),1.06,Color(.80,.84,.93),Vector2(1042,540),gold,650)
	else:
		g.look(Vector2(832,410),1.,Color(.48,.58,.76),Vector2(824,100),Color(1,.92,.82),445)
	if v("lamp") and not v("loaded"):
		_glow(Vector2(824,102),115,Color(1,.8,.43,.48))
	if v("lamp") and not v("light"):
		_glow(Vector2(981,569),145,Color(1,.93,.74,.28))

func _glow(center:Vector2, radius:float, hue:Color):
	var falloff := GradientTexture2D.new()
	falloff.gradient=Gradient.new()
	falloff.gradient.colors=PackedColorArray([hue,Color(hue,0.)])
	falloff.fill=GradientTexture2D.FILL_RADIAL
	falloff.fill_from=Vector2(.5,.5)
	falloff.fill_to=Vector2(.5,0.)
	var bloom=g.picture(g.canvas,falloff,Rect2(center-Vector2.ONE*radius,Vector2.ONE*2.*radius))
	var light := CanvasItemMaterial.new()
	light.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	bloom.material=light

func detail(id:String):
	match id:
		"toy": _toy()
		"threads": _threads()
		"case": _case()
		"jars": _jars()
		"minerals": _minerals()
		"sun": _sun()

func act(id:String):
	# A held tool is an attempt to use it. Don't open an unrelated view
	# or replace the selection with another pickup on a miss.
	if g.sel and id not in ["toy","eye","belly","orrery","insert","drawer","workshop_exit","lab_exit"]:
		g.no()
		return
	match id:
		"toy":
			if g.sel in ["button","butterfly","needle"]:
				await _fit(g.sel)
			elif g.sel:
				g.no()
			else:
				g.open("toy")
		"eye","belly":
			if g.sel=="needle": await _fit("needle")
			elif id=="eye" and g.sel=="button": await _fit("button")
			elif id=="belly" and g.sel=="butterfly": await _fit("butterfly")
			else: g.no()
		"rug":
			g.state.off_rug=true
			g.give("button",Vector2(1438,835))
		"thread":
			g.state.thread=true
			g.give("spool",Vector2(980,852))
		"samples": g.open("threads")
		"case": g.open("case")
		"patch":
			g.state.patch_taken=true
			g.give("butterfly",Vector2(644,462))
		"pin":
			g.state.pin_taken=true
			g.give("pin",Vector2(1007,462))
		"workshop_exit":
			if v("mended",false): g.win()
			else: g.no()
		"mineral_lock": g.open("minerals")
		"lamp":
			g.state.lamp=true
			g.fx("lamp")
			g.refresh()
		"jars": g.open("jars")
		"blackboard": g.zoom("F",Rect2(700,214,301,151))
		"key":
			g.state.key_found=true
			g.give("key",Vector2(770,596))
		"orrery":
			if g.sel: await _load_disc(Vector2(730,415))
			else: g.open("sun")
		"insert": await _load_disc(Vector2(832,504))
		"drawer":
			if g.sel=="key":
				await g.use_item(Vector2(823,675))
				g.state.drawer=true
				g.fx("drawer")
				g.refresh()
			else: g.no()
		"lab_exit":
			if not v("drawer",false): g.no()
			else: g.win()
		_:
			if id.begins_with("swap"): _swap(int(id.right(1)))
			elif id.begins_with("catch"): _turn_catch(int(id.right(1)))
			elif id.begins_with("stitch"): _stitch(int(id.right(1)))
			elif id.begins_with("jar"): _arrange(int(id.right(1)))
			elif id.begins_with("lift"):
				g.state.shelf.remove_at(int(id.right(1)))
				g.fx("click")
				g.refresh()
			elif id.begins_with("gem"): _choose_gem(int(id.right(1)))
			elif id.begins_with("undo"):
				g.state.spectrum.remove_at(int(id.right(1)))
				g.fx("click")
				g.refresh()

func _oval(id:String, x:int, y:int, rx:int, ry:int, kind:String):
	var points := []
	for i in 24:
		var angle := TAU*i/24
		points.append(x+cos(angle)*rx)
		points.append(y+sin(angle)*ry)
	g.shape(id,points,kind)

func _workshop():
	if v("thread",false):
		var area:=Rect2(718,515,291,401)
		_clear_strand(g.crop("E",area,Rect2(area.position*E_SCALE,area.size*E_SCALE)))
		_fabric(Rect2(1055,801,148,128),Rect2(913,801,148,128),Vector2(.085,.08),1)
	else:
		g.shape("thread",[920,853,928,825,947,813,959,815,970,827,1005,834,
			1022,831,1037,841,1041,865,1034,892,1022,906,1004,904,995,895,939,886,924,876],"take")
	if not v("off_rug",false):
		_oval("rug",1438,834,33,22,"take")
	else:
		# The other side of the carpet has the same concentric weave.
		_fabric(Rect2(1392,769,108,44),Rect2(1392,801,108,78),Vector2(.10,.10)).flip_v=true
	_repair_layer(Vector2.ZERO,E_SCALE)
	if not v("mended",false):
		# Follow both ears, the notch at the neck and the feet. The wall,
		# pin cushion and mannequin are separate from the stuffed toy.
		g.shape("toy",[874,391,884,354,915,309,943,290,980,267,1024,262,
			1044,251,1076,251,1107,269,1133,310,1154,359,1150,375,1133,381,
			1111,363,1088,296,1064,276,1080,312,1080,342,1068,365,1111,390,
			1150,423,1161,448,1182,436,1207,438,1225,450,1230,478,1215,509,
			1194,527,1161,533,1090,517,1060,535,1010,539,984,526,971,495,
			948,493,933,475,934,452,976,385,948,355,945,412,933,444,
			906,463,888,449,893,404,880,404],"inspect")
	if v("eye") and not v("sorted"):
		g.shape("samples",[1012,98,1071,96,1075,106,1199,102,1201,173,1011,174],"inspect")
		g.shape("samples",[875,720,884,703,876,681,898,658,907,637,966,627,
			1080,630,1115,642,1129,670,1126,690,1140,709,1135,735,1140,762,
			1126,779,957,796,879,767,866,744],"inspect")
	if v("sorted") and not (v("pin_taken") and v("patch_taken")):
		g.shape("case",[624,687,637,664,770,655,836,674,855,695,854,718,
			842,728,843,802,832,812,662,825,629,813],"inspect")
		if not v("unboxed"):
			g.shape("case",[199,368,219,334,238,335,241,314,263,307,283,334,
				294,374,288,394,297,404,289,449,223,454,206,408,209,395],"inspect")
	g.shape("workshop_exit",[1435,83,1664,72,1664,685,1435,678],"travel" if v("mended",false) else "action")
	if v("mended",false): _unlatched(1492,441)

# Follow the painted thread through the three surfaces it crosses. The
# same native UVs are used in both detail views, even when magnified.
func _clear_strand(art:TextureRect):
	if not v("thread"): return
	var shader:=Shader.new()
	shader.code="""
shader_type canvas_item;
float between(float p, float lo, float hi, float fade) {
    return smoothstep(lo-fade,lo,p)*(1.0-smoothstep(hi,hi+fade,p));
}
void fragment() {
    vec2 p=UV/TEXTURE_PIXEL_SIZE;
    vec2 src=p;
    float a=0.0;
    if(p.y>516.0 && p.y<540.0 && p.x>909.0) {
        // Sample the tabletop below the loose end.
        a=between(p.x,915.0,990.0,4.0)*between(p.y,527.0,536.0,3.0);
        src+=vec2(6.0,12.0);
    }
    if(p.y>530.0 && p.y<826.0) {
        float x=902.0+19.0*exp(-max(0.0,p.y-534.0)*.078);
        x-=max(0.0,p.y-686.0)*.078;
        x-=max(0.0,p.y-770.0)*.122;
        x-=max(0.0,p.y-795.0)*.21;
        float vertical=between(p.x-x,-3.0,3.0,3.0)*between(p.y,534.0,820.0,3.0);
        if(vertical>a) {
            a=vertical;
            src=p+vec2(-9.0,0.0);
        }
    }
    if(p.y>810.0) {
        float bend=between(p.x,867.0,902.0,7.0)*between(p.y,817.0,874.0,7.0);
        if(bend>a) {
            a=bend;
            src=p+vec2(198.0,0.0);
        }
        float loop=between(p.x,739.0,944.0,9.0)*between(p.y,866.0,902.0,8.0);
        if(loop>a) {
            a=loop;
            src=vec2(1069.0+(p.x-729.0)*.56,p.y);
        }
    }
    COLOR.rgb=mix(COLOR.rgb,texture(TEXTURE,src*TEXTURE_PIXEL_SIZE).rgb,a);
}
"""
	var mask:=ShaderMaterial.new()
	mask.shader=shader
	art.material=mask

func _unlatched(x:int,y:int):
	if g.phase!="play": return
	g.slab(g.canvas,Rect2(x-39,y-39,78,78),INK,PAPER,39,3)
	g.glyph(g.canvas,"unlocked",Rect2(x-25,y-25,50,50),PAPER)

func _fabric(source:Rect2, dest:Rect2, feather:Vector2, mask_kind:=0) -> TextureRect:
	if not cutout:
		cutout=Shader.new()
		cutout.code=SEAM
	var cloth=g.crop("E",source,Rect2(dest.position*E_SCALE,dest.size*E_SCALE))
	var mat=ShaderMaterial.new()
	mat.shader=cutout
	mat.set_shader_parameter("region",Vector4(source.position.x,source.position.y,source.size.x,source.size.y))
	mat.set_shader_parameter("feather",feather)
	mat.set_shader_parameter("mask_kind",mask_kind)
	cloth.material=mat
	return cloth

func _repair_layer(origin:Vector2, factor:Vector2):
	if v("eye"):
		g.item("button",Rect2(origin+Vector2(1037,287)*factor,Vector2(40,40)*factor))
	if v("patch",false):
		g.item("butterfly",Rect2(origin+Vector2(1045,411)*factor,Vector2(104,88)*factor))
	# Stitches come from the cross already embroidered on the rabbit's face.
	for i in v("stitches",0):
		var cross := Rect2(origin+Vector2(1087,419+25*i)*factor,Vector2(20,20)*factor)
		_cross(cross)

func _cross(dest:Rect2):
	var art=g.crop("E",Rect2(1046,296,22,22),dest)
	var filter:=Shader.new()
	filter.code="""
shader_type canvas_item;
void fragment() {
    // Keep just the red embroidery, even at magnification.
    COLOR.a *= (1.0-smoothstep(0.26,0.53,COLOR.g))*smoothstep(0.1,0.29,COLOR.r-COLOR.g);
}
"""
	var silk:=ShaderMaterial.new()
	silk.shader=filter
	art.material=silk

func _toy():
	g.slab(g.canvas,TOY_VIEW.grow(11),WALNUT,GOLD,7,9)
	_clear_strand(g.crop("E",RABBIT,TOY_VIEW))
	_repair_layer(TOY_VIEW.position-RABBIT.position*2,Vector2(2,2))
	if not v("eye"):
		_oval("eye",834,245,46,46,"action")
	elif v("sewing"):
		var current:int=v("stitches",0)
		for i in range(current,3):
			var center:=Vector2(914,489+50*i)
			var tone:=GOLD if i==current else Color(PAPER,.45)
			g.slab(g.canvas,Rect2(center-Vector2(18,18),Vector2(36,36)),Color(WALNUT,.62),tone,18)
			if i==current:
				_glow(center,45,Color(1,.67,.16,.5))
				_oval("stitch"+str(i),914,489+50*i,24,24,"action")
	elif not v("patch",false):
		g.shape("belly",[843,422,864,389,921,397,958,434,990,458,983,519,
			953,593,907,604,883,550,867,484])
	elif v("eye",false):
		# Once pinned, both wings can receive the final stitch.
		g.shape("belly",[813,472,843,471,877,483,913,509,949,483,983,471,
			1015,472,1004,514,986,534,962,541,978,592,964,609,937,602,
			913,587,890,602,858,610,848,596,866,541,843,534,821,510])

func _stitch(index:int):
	if not v("sewing") or index!=v("stitches",0): return
	g.state.stitches=index+1
	g.fx("cloth")
	if index==2:
		g.state.mended=true
		g.fx("accept")
		g.open("")
	else:
		g.refresh()

func _fit(id:String):
	var near:bool=g.detail=="toy"
	var target:Vector2
	match id:
		"button": target=Vector2(834,245) if near else Vector2(1052,306)
		"butterfly","needle":
			if id=="needle" and not (v("eye",false) and v("patch",false)):
				g.no()
				return
			target=Vector2(914,541) if near else Vector2(1092,453)
	await g.use_item(target)
	match id:
		"button": g.state.eye=true
		"butterfly": g.state.patch=true
		"needle":
			g.state.sewing=true
			g.open("toy")
			return
	g.fx("cloth")
	g.open("")

func _threads():
	# Move the thread samples until the rows match the folded cloth.
	g.slab(g.canvas,Rect2(323,102,1018,613),WALNUT,GOLD,22,8)
	_clear_strand(g.crop("E",Rect2(882,619,275,186),Rect2(602,169,697,471)))
	var order:Array=v("threads",[1,2,0])
	for i in 3:
		var r=Rect2(385,158+i*169,122,147)
		g.slab(g.canvas,r.grow(6),GOLD if v("picked",-1)==i else Color("#936647"),GOLD,7)
		g.crop("E",THREADS[order[i]],r)
		g.glyph(g.canvas,"arrow",Rect2(534,209+i*169,43,43),PAPER)
		g.spot("swap"+str(i),r.grow(6))

func _swap(index:int):
	var start:int=v("picked",-1)
	var order:Array=v("threads",[1,2,0])
	if start<0:
		g.state.picked=index
	else:
		var first=order[start]
		order[start]=order[index]
		order[index]=first
		g.state.threads=order
		g.state.picked=-1
	if order==[0,1,2]:
		g.state.sorted=true
		g.fx("accept")
		g.open("")
	else:
		g.fx("cloth")
		g.refresh()

func _case():
	g.slab(g.canvas,Rect2(259,113,1146,598),WALNUT,GOLD,20,8)
	if v("unboxed"):
		# Keep the clasp in view above two recesses in the sewing tray.
		g.cutout("E",[631,686,644,670,660,664,758,659,782,661,825,672,
			846,683,855,696,856,712,852,721,844,725,779,731,
			784,741,786,755,779,767,766,772,753,768,747,759,
			746,749,751,734,676,739,658,737,639,728,631,716],
			Vector2(744,715),Vector2(832,216),1.38)
		for x in [644,1007]:
			g.slab(g.canvas,Rect2(x-167,315,334,295),Color("#5c3825"),Color("#9d7140"),18)
		if not v("patch_taken"):
			g.pickup("patch","butterfly",Rect2(493,331,302,260))
		if not v("pin_taken"):
			g.pickup("pin","pin",Rect2(874,331,266,260))
		return
	# Read the three stitches on the pot. A turn also moves adjacent clasps.
	g.crop("E",Rect2(179,290,135,176),Rect2(311,184,341,445))
	g.crop("E",Rect2(623,643,241,200),Rect2(699,154,628,521))
	var turns:Array=v("turns",[0,1,0])
	for i in 3:
		var x:=934+138*i
		var r:=Rect2(x-63,373,126,126)
		var clasp=g.crop("E",Rect2(744,729,45,45),r)
		clasp.pivot_offset=r.size*.5
		clasp.rotation_degrees=45*turns[i]
		var mask:=Shader.new()
		mask.code="""
shader_type canvas_item;
void fragment(){
    vec2 q = UV/TEXTURE_PIXEL_SIZE - vec2(766.5,751.5);
    COLOR.a *= 1.0-smoothstep(18.5,20.0,length(q));
}
"""
		var edge:=ShaderMaterial.new()
		edge.shader=mask
		clasp.material=edge
		_oval("catch"+str(i),x,436,56,56,"action")

func _turn_catch(index:int):
	var turns:Array=v("turns",[0,1,0])
	for i in range(maxi(0,index-1),mini(3,index+2)):
		turns[i]=1-turns[i]
	g.state.turns=turns
	g.state.unboxed=turns==[0,0,0]
	g.fx("drawer" if g.state.unboxed else "button")
	g.refresh()

func _lab():
	if not v("lamp"):
		g.shape("lamp",[742,100,754,82,778,66,794,60,803,37,813,36,813,28,
			832,28,843,39,850,60,877,68,893,77,906,99,885,109,818,115,
			770,111],"action")
	elif not v("light",false):
		# The prism, its spectrum and the four specimens share one puzzle.
		g.shape("mineral_lock",[939,579,978,520,987,525,1020,581,1064,587,
			1137,608,1127,621,1082,616,1017,592,950,592],"inspect")
		g.shape("mineral_lock",[1183,468,1183,456,1195,453,1187,439,1199,423,
			1234,409,1247,417,1254,439,1243,455,1249,456,1249,468],"inspect")
		g.shape("mineral_lock",[1267,468,1267,461,1275,458,1264,421,1274,418,
			1282,425,1285,413,1295,405,1304,413,1304,427,1312,422,1316,431,
			1304,460,1314,462,1314,468],"inspect")
		g.shape("mineral_lock",[1354,468,1354,458,1358,455,1352,443,1364,427,
			1377,420,1392,425,1408,441,1400,455,1407,458,1407,468],"inspect")
		g.shape("mineral_lock",[1419,468,1419,458,1426,456,1418,440,1438,424,
			1453,417,1471,426,1480,445,1473,456,1480,458,1480,468],"inspect")
	elif not v("ordered"):
		for i in 4:
			var x:int=[1229,1291,1366,1444][i]
			var y:int=[178,189,194,164][i]
			var radius:int=[27,22,22,30][i]
			g.shape("jars",[x-6,y,x+6,y,x+8,y+10,x+radius,y+16,x+radius,266,
				x-radius,266,x-radius,y+16,x-8,y+10],"inspect")
	elif not v("eclipse",false):
		_orrery()
	elif not v("key_found",false):
		g.pickup("key","key",Rect2(692,577,167,56))
	if v("lamp") and not v("eclipse",false):
		g.spot("blackboard",Rect2(732,243,236,94),"inspect")
	if not v("drawer",false):
		g.spot("drawer",Rect2(662,660,316,47))
	else:
		# Lower the original drawer face, retaining the keyhole and grain.
		g.slab(g.canvas,Rect2(662,661,316,51),Color("#251b19"))
		g.crop("F",Rect2(665,664,318,47),Rect2(662,697,316,47))
		_glow(Vector2(820,680),101,Color(.94,.61,.17,.23))
	g.shape("lab_exit",[1565,126,1664,78,1664,781,1565,727],"travel" if v("drawer",false) else "action")
	if v("drawer",false): _unlatched(1583,503)

func _orrery():
	# Keep the chalkboard visible through the gaps between the brass arms.
	g.shape("orrery",[650,578,656,557,673,547,663,528,649,525,649,514,
		662,512,680,496,709,496,716,504,715,452,723,450,723,442,
		736,442,736,450,745,452,747,542,775,543,798,553,806,575,
		790,582,727,586,673,583],"inspect")
	for arm in [Rect2(584,449,12,43),Rect2(615,419,11,54),Rect2(651,445,12,75),
			Rect2(590,485,133,11),Rect2(620,467,103,11),Rect2(741,478,136,12),
			Rect2(866,423,12,62),Rect2(802,445,12,79),Rect2(741,515,67,12)]:
		g.spot("orrery",arm,"inspect")
	for planet in [[590,446,11],[620,414,11],[657,438,18],[730,415,33],[808,441,12],[872,418,19]]:
		_oval("orrery",planet[0],planet[1],planet[2],planet[2],"inspect")
	g.shape("orrery",[839,425,891,409,904,410,900,416,849,431,840,431],"inspect")

# Native contours keep cabinet posts, leaves and the backs of the display
# cases out of the movable pieces. Preserve the actual base of each sample.
const STONES = [
	[1196,472,1196,459,1208,458,1198,446,1199,436,1204,432,1209,431,
		1214,423,1222,427,1226,418,1232,417,1241,412,1251,419,1251,425,
		1255,429,1256,436,1260,442,1252,454,1245,459,1257,460,1259,472],
	[1275,472,1275,465,1286,464,1279,458,1276,443,1281,443,1279,431,
		1284,424,1295,430,1294,421,1303,411,1311,420,1309,435,1316,428,
		1320,433,1315,450,1320,447,1315,461,1309,464,1320,465,1320,472],
	[1359,472,1359,461,1369,460,1361,451,1363,443,1367,439,1368,431,
		1377,429,1389,423,1396,426,1400,432,1409,436,1413,447,1406,454,
		1398,460,1410,461,1413,472],
	[1426,472,1426,460,1438,459,1427,454,1426,442,1432,436,1438,431,
		1445,432,1453,424,1459,425,1463,420,1469,421,1474,427,1478,428,
		1478,436,1484,440,1487,450,1478,459,1485,462,1486,472]
]

func _stone(index:int,r:Rect2):
	return g.cutout("F",STONES[index],MINERALS[index].position,r.position,r.size.x/74.0)

func _minerals():
	g.slab(g.canvas,Rect2(299,45,1066,695),INK,PAPER,18,10)
	g.crop("F",Rect2(832,500,342,139),Rect2(453,70,758,308))
	var seq:Array=v("spectrum",[])
	# One incident ray, the prism, then three outgoing wavelengths.
	var xs=[484,772,939,1106]
	g.glyph(g.canvas,"arrow",Rect2(655,410,68,68),PAPER)
	for i in 4:
		var r=Rect2(xs[i],395,106,106)
		g.slab(g.canvas,r.grow(4),Color("#091519"),GOLD if i==seq.size() else Color("#836d4d"),7)
		if i<seq.size():
			_stone(seq[i],r)
			g.spot("undo"+str(i),r)
		var stone=Rect2(492+171*i,537,163,163)
		var gem=_stone(i,stone)
		if i in seq:
			gem.modulate.a=.25
		else:
			g.spot("gem"+str(i),stone)

func _choose_gem(i:int):
	var seq:Array=v("spectrum",[])
	if i in seq:
		g.no()
		return
	seq.append(i)
	g.state.spectrum=seq
	g.fx("cup")
	if seq.size()<4:
		g.refresh()
		return
	g.busy=true
	# Do not persist a four-gem attempt before its result is known.
	_stone(i,Rect2(1106,395,106,106))
	g.slab(g.canvas,Rect2(492+171*i,537,163,163),Color("#07151daf"))
	await g.get_tree().create_timer(.35).timeout
	g.busy=false
	if seq!=SPECTRUM:
		g.state.spectrum=[]
		g.refresh()
		g.no()
		return
	g.state.light=true
	g.fx("accept")
	g.open("")

func _jars():
	# Common baseline, identical scale, and a stepped row of empty slots.
	g.slab(g.canvas,Rect2(319,65,1026,674),INK,PAPER,18,9)
	var shelf:Array=v("shelf",[])
	for i in 4:
		var x:=437+202*i
		var r:=Rect2(x,120,184,298)
		g.slab(g.canvas,r.grow(4),Color("#242429"),Color("#765a3c"),5)
		_jar(i,r)
		if i in shelf:
			g.slab(g.canvas,r,Color("#07151daf"))
		else:
			g.spot("jar"+str(i),r)
		var h:=121+18*i
		var slot:=Rect2(x+39,660-h,106,h)
		g.slab(g.canvas,slot,Color("#091519"),GOLD if shelf.size()==i else Color("#957957"),8)
		if i<shelf.size():
			_jar(shelf[i],slot.grow(-5))
			g.spot("lift"+str(i),slot)
		if i<3:
			g.glyph(g.canvas,"arrow",Rect2(x+174,579,38,38),PAPER)

func _jar(index:int, tile:Rect2):
	var src:Rect2=JARS[index]
	# Each stopper, neck and glass body is symmetric about its own centre.
	var x:float=src.get_center().x
	var y:float=[180.,190.,195.,166.][index]
	var w:float=[26.5,21.5,22.,29.][index]
	var side=[Vector2(0,y),Vector2(4,y+1),Vector2(5,y+5),Vector2(3,y+10),
		Vector2(w*.75,y+13),Vector2(w*.88,y+15),Vector2(w*.88,y+19),
		Vector2(w*.76,y+20),Vector2(w*.76,y+25),Vector2(w*.97,y+29),
		Vector2(w,y+32),Vector2(w,262),Vector2(w-3,266)]
	var points=[]
	for pt in side:
		points.append_array([x+pt.x,pt.y])
	for i in range(side.size()-1,0,-1):
		points.append_array([x-side[i].x,side[i].y])
	var scale=minf(tile.size.x/src.size.x,tile.size.y/src.size.y)
	g.cutout("F",points,Vector2(x,269),Vector2(tile.get_center().x,tile.end.y),scale)

func _arrange(index:int):
	var shelf:Array=v("shelf",[])
	shelf.append(index)
	g.state.shelf=shelf
	g.fx("cup")
	if shelf.size()<4:
		g.refresh()
		return
	g.busy=true
	_jars()
	await g.get_tree().create_timer(.42).timeout
	g.busy=false
	if shelf!=HEIGHTS:
		g.state.shelf=[]
		g.refresh()
		g.no()
		return
	g.state.ordered=true
	g.fx("accept")
	g.open("")
	g.give("button",Vector2(1355,230))

func _sun():
	g.slab(g.canvas,Rect2(304,30,1056,679),INK,GOLD,12,8)
	g.crop("F",Rect2(710,235,284,110),Rect2(527,44,610,236))
	# Keep both outer planets in frame and register the sun at (832,504).
	g.crop("F",Rect2(548,336,370,155),Rect2(346,292,972,407))
	var phase:int=v("phase",0)
	for i in 3:
		var x=646+186*i
		if i<phase: g.glyph(g.canvas,"check",Rect2(x-25,206,50,50),PAPER)
		elif i==phase:
			g.slab(g.canvas,Rect2(x-63,224,126,5),GOLD)
	if not v("loaded",false):
		g.item("button",DISC).modulate.a=.38
		_oval("insert",832,504,84,86,"action")
		return
	occluder=g.item("button",DISC)
	occluder.position.x+=OFFSETS[v("step",0)]
	g.coin(g.canvas,"back",226,504,_slide.bind(-1),110)
	g.coin(g.canvas,"arrow",1438,504,_slide.bind(1),110)
	g.coin(g.canvas,"check",832,808,_expose,119,true)

func _load_disc(target:Vector2):
	if g.sel!="button" or v("loaded",false):
		g.no()
		return
	await g.use_item(target)
	g.state.loaded=true
	g.open("sun")

func _slide(delta:int):
	if g.busy: return
	var index:int=v("step",0)
	var next=clampi(index+delta,0,OFFSETS.size()-1)
	if next==index:
		g.no()
		return
	g.state.step=next
	g.fx("button")
	g.refresh()
	var target=occluder.position.x
	occluder.position.x+=OFFSETS[index]-OFFSETS[next]
	occluder.create_tween().tween_property(occluder,"position:x",target,.12).set_trans(Tween.TRANS_SINE)

func _expose():
	if g.busy: return
	var phase:int=v("phase",0)
	if v("step",0)!=ALIGN[phase]:
		g.no()
		return
	g.state.phase=phase+1
	g.fx("lamp")
	if phase<2:
		g.refresh()
	else:
		g.state.eclipse=true
		g.fx("accept")
		g.open("")
