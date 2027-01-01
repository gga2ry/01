extends RefCounted
## Use the painter's own palette. Each chosen dab is a bit; a mixture of
## two primaries is independent of the order in which they were picked.
const EASEL = preload("res://rooms/cinema_painter.gdshader")
const PLATE = Rect2(128,72,1408,792)
const PAPER = Vector2(1672,941)
const RED = 1
const YELLOW = 2
const BLUE = 4
const MIXES = [YELLOW|BLUE, RED|BLUE, RED|YELLOW]
const PIGMENTS = [
	Color.WHITE,Color("#ed0712"),Color("#ffda04"),Color("#ff8f02"),
	Color("#0054f8"),Color("#93119e"),Color("#9acb07")
]
const DABS = {
	RED: [415,608,421,581,446,557,478,542,521,541,557,552,577,570,
		582,604,567,631,532,648,481,652,439,644,420,629],
	YELLOW: [270,735,278,704,323,667,356,655,387,663,413,710,
		415,751,397,778,373,791,332,792,287,776],
	BLUE: [566,744,580,701,610,668,642,659,675,670,704,694,
		715,719,706,757,683,781,649,795,609,796,578,782],
	0: [423,717,443,684,472,661,511,655,542,666,562,694,561,726,
		547,753,512,774,470,776,438,762,423,741]
}
const OBJECTS = [
	[861,392,881,350,920,298,938,252,960,239,995,239,1018,258,
		1031,307,1060,352,1069,398,1056,444,1021,481,901,481,872,455],
	[1173,356,1183,333,1211,316,1222,289,1255,274,1333,292,1367,264,
		1401,268,1449,291,1459,329,1434,358,1424,390,1392,405,
		1377,436,1351,450,1321,497,1291,516,1263,501,1235,473,
		1230,438,1204,399,1179,379],
	[912,743,923,585,1170,466,1241,505,1285,558,1281,714,1260,723]
]

var g
var ink:ShaderMaterial
var prompt:Label
var samples:Array

func _init(game):
	g=game

func detail():
	var panel=g.box(g.canvas,Rect2(PLATE.position,PAPER))
	panel.scale=PLATE.size/PAPER
	var art=g._photo(panel,"easel",Rect2(Vector2.ZERO,PAPER))
	if g.state.get("painter",false): return
	art.mouse_filter=Control.MOUSE_FILTER_STOP
	ink=ShaderMaterial.new()
	ink.shader=EASEL
	ink.set_shader_parameter("strength",0.)
	art.material=ink
	var marks:int=g.state.get("painter_marks",0)
	ink.set_shader_parameter("painted",_bits(marks))
	# The two wells remember individual choices even after the white
	# paint on the palette has turned into the final mixed colour.
	var strip=g.slab(g.canvas,Rect2(652,839,360,81),Color("#14151ef8"),g.CREAM,19)
	strip.mouse_filter=Control.MOUSE_FILTER_STOP
	samples.clear()
	for i in 2:
		samples.append(g.slab(strip,Rect2(23+i*74,21,39,39),g.INVISIBLE,g.CREAM,20))
	g.txt(strip,"+",Rect2(61,14,36,51),30)
	prompt=g.txt(strip,"",Rect2(145,0,202,81),31,g.CREAM,true)
	_load_brush(g.state.get("painter_mix",0))
	for dab in DABS:
		g.shaped(panel,DABS[dab],_dip.bind(dab),"Pigment"+str(dab),"action")
	for i in 3:
		if marks & (1<<i): continue
		g.shaped(panel,OBJECTS[i],_paint.bind(i),"StillLife"+str(i),"action")

func _bits(mask:int) -> Vector3:
	return Vector3(mask&1,(mask>>1)&1,(mask>>2)&1)

func _load_brush(mask:int):
	ink.set_shader_parameter("picked",_bits(mask))
	ink.set_shader_parameter("pigment",PIGMENTS[mask])
	prompt.text="칠할 곳" if mask in MIXES else "색 섞기"
	var colors=[]
	for dab in [RED,YELLOW,BLUE]:
		if mask & dab: colors.append(PIGMENTS[dab])
	for i in 2:
		samples[i].get_theme_stylebox("panel").bg_color=colors[i] if i<colors.size() else g.INVISIBLE

func _dip(dab:int):
	if g.busy: return
	var mix:int=g.state.get("painter_mix",0)
	# Tap a selected primary again to lift it, or the white paint to rinse.
	# A third, unused primary starts a fresh blend instead of making mud.
	if dab==0: mix=0
	elif mix in MIXES and not (mix & dab): mix=dab
	else: mix^=dab
	g.state.painter_mix=mix
	_load_brush(mix)
	g.fx("cup" if mix in MIXES else "button",-8.)
	g.save()

func _paint(i:int):
	if g.busy: return
	var mix:int=g.state.get("painter_mix",0)
	var marks:int=g.state.get("painter_marks",0)
	if marks & (1<<i): return
	g.busy=true
	var stroke=g.canvas.create_tween().set_trans(Tween.TRANS_SINE)
	if mix!=MIXES[i]:
		# Let an incorrect stroke withdraw, never spoiling the painting.
		# Touching the sketch with a clean brush glints its two source dabs.
		ink.set_shader_parameter("hint",_bits(MIXES[i]) if mix==0 else Vector3.ZERO)
		ink.set_shader_parameter("trial",_bits(1<<i))
		g.fx("reject" if mix else "paper",-9.)
		stroke.tween_property(ink,"shader_parameter/strength",1.,.18)
		stroke.tween_property(ink,"shader_parameter/strength",0.,.32)
		await stroke.finished
		g.busy=false
		return
	marks|=1<<i
	g.fx("cloth",-4.)
	stroke.tween_property(ink,"shader_parameter/painted",_bits(marks),.43)
	await stroke.finished
	g.state.painter_marks=marks
	g.state.painter_mix=0
	_load_brush(0)
	g.busy=false
	if marks==7:
		g.puzzle.restore_color("painter")
	else:
		g.save()
		g.fx("stamp",-8.)
		g.refresh()
