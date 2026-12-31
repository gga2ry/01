extends RefCounted
## The slate is a shared progress board. Every button leads to an actual
## scene, and the same completion flags drive the town, board and premiere.
const Field=preload("res://rooms/cinema_field.gd")
const Hats=preload("res://rooms/cinema_hats.gd")
const Optics=preload("res://rooms/cinema_optics.gd")
const Mixing=preload("res://rooms/cinema_mixing.gd")
const Night=preload("res://rooms/cinema_night.gd")
const Art=preload("res://rooms/cinema_hint_art.gd")
const REELS=[
	["running","spyglass","coffee","painter","lamps"],
	["toast","chase","fishhat","dryhat","seat"],
	["shadow","reflection","glass","illusion","miniature"],
	["rain","hooves","thunder","wind","fire"]]
const DIRECT=["chase","fishhat","dryhat","seat"]
const LABELS=[
	["영사기","등대 신호","두 잔의 커피","정물화","무대 조명"],
	["간식 시간","사라진 모자","분수 낚시","바람 한 점","분실물"],
	["그림자 극장","물에 비친 밤","색유리","얼굴 찾기","그림 속 그림"],
	["빗소리","말발굽","천둥","바람","모닥불"]]
const PICTURES=[
	["bulb","signal","coffee","palette","spotlight"],
	["bone","lost","net","blower","chair"],
	["moth","moon","lenses","owl","palette"]]
const TABS=["영사실","모자 소동","밤의 풍경","효과음"]
const MARKS=["film","hat","lenses","deck"]
const INK=Color("#201c2a")
const PAPER=Color("#fff2d0")
const GOLD=Color("#ffd15d")
const VERMILION=Color("#b63621")
const GREEN=Color("#12604e")
const CUTS={
	"lost": Rect2(5,22,407,338),"net": Rect2(26,437,375,349),
	"blower":Rect2(894,425,307,382),"recorder":Rect2(9,845,396,380)}
var g
var field
var hats
var optics
var mixing
var night
var art=Art.new()
var tab:=0

func _init(game):
	g=game
	field=Field.new(g)
	hats=Hats.new(g)
	optics=Optics.new(g)
	mixing=Mixing.new(g)
	night=Night.new(g,self)

func icon(parent,id:String,r:Rect2):
	if id in Field.TOOLS: return field.icon(parent,id,r)
	if id in Night.CUTS: return night.icon(parent,id,r)
	if id in CUTS:
		var a=AtlasTexture.new()
		a.atlas=g.texture("hat_props")
		a.region=CUTS[id]
		a.filter_clip=true
		var pic=g.picture(parent,a,r)
		pic.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		return pic
	art.place(g,parent,id,r)

func ok(id:String)->bool:
	if id in REELS[3]: return id in g.state.get("recordings",[])
	if id=="lamps": return g.state.get("footlights",0)==31
	return g.state.get(id,false)

func count(i:int)->int:
	var done=0
	for id in REELS[i]:
		if ok(id): done+=1
	return done

func missing()->int:
	for i in 4:
		if count(i)<5: return i
	return -1

func badge(parent,center:Vector2,id:String,cb:Callable,tag:String,d:=86.,active:=false):
	var b=g.hotspot(parent,Rect2(center-Vector2.ONE*d*.5,Vector2.ONE*d),cb,tag)
	b.item_target=false
	var card=g.slab(b,Rect2(Vector2.ZERO,b.size),GOLD if active else PAPER,INK,d*.38,4)
	icon(card,id,Rect2(Vector2.ZERO,b.size).grow(-d*.114))
	g._accent(b,card)
	return b

func install():
	night.install()
	if g.detail: return
	if field.armed:
		field.mark()
		return
	var launch=badge(g.page,Vector2(1581,76),"slate",board.bind(-1),"CallSheet",95.,missing()==-1)
	if not ok("mixed"):
		var dot=g.slab(launch,Rect2(65,62,44,44),VERMILION,PAPER,22)
		g.txt(dot,str(count(0)+count(1)+count(2)+count(3)),Rect2(0,-1,44,44),23,PAPER,true)
	if ok("seat"):
		badge(g.page,Vector2(1581,199),"mic",field.arm,"RecordTown",82.,count(3)<5)

func act(id:String)->bool:
	if field.armed:
		field.listen(id)
		return true
	if g.sel: return false
	if id=="shaker":
		hats.chain()
	elif id=="screen" and ok("lamps"):
		if ok("mixed"): g.open("mixing")
		else: board(-1)
	elif id=="toast" and ok("toast") and not ok("chase"):
		g.open("chase")
	elif id=="fountain" and ok("chase") and not ok("fishhat"):
		g.open("fishhat")
	elif id=="seats" and ok("dryhat") and not ok("seat"):
		g.open("seat")
	elif id=="linen" and ok("fishhat") and not ok("dryhat"):
		g.open("dryhat")
	elif id in REELS[2]:
		g.open(id)
	else:
		return false
	return true

func board(index:=-1):
	field.armed=false
	g.sel=""
	tab=index if index>=0 else maxi(0,missing())
	g.fx("paper")
	g.open("production")

func _select(i:int):
	tab=i
	g.fx("click")
	g.refresh()

func _panel():
	var page=g.slab(g.canvas,Rect2(140,52,1384,832),INK,Color("#b9915c"),26,10)
	page.mouse_filter=Control.MOUSE_FILTER_STOP
	for j in 2:
		for i in 23:
			g.slab(page,Rect2(33+58*i,22+762*j,34,24),Color("#524241"),g.INVISIBLE,5)
	for i in 4:
		var band=Rect2(209+315*i,130,302,134)
		var button=g.hotspot(g.canvas,band,_select.bind(i),"Reel"+str(i))
		var back=g.slab(button,Rect2(Vector2.ZERO,band.size),GOLD if tab==i else Color("#473a40"),INK,18,4)
		var ink=INK if tab==i else PAPER
		icon(back,MARKS[i],Rect2(22,19,94,92))
		g.txt(back,TABS[i],Rect2(116,15,176,51),30,ink,true)
		g.txt(back,"%d / 5" % count(i),Rect2(129,64,146,49),28,ink)
		g._accent(button,back)
	var row=REELS[tab]
	for i in 5:
		var tag=row[i]
		var done=ok(tag)
		var locked=_requires(tag)
		var hit=g.hotspot(g.canvas,Rect2(206+254*i,320,236,271),_goto.bind(tag),"Task_"+tag,"inspect")
		var card=g.slab(hit,Rect2(Vector2.ZERO,hit.size),PAPER,INK,12,6)
		if tab==3:
			var img=g.picture(card,mixing.shot([3,0,2,1,4][i]),Rect2(9,32,218,143))
			img.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		else:
			icon(card,PICTURES[tab][i],Rect2(28,25,180,142))
		g.slab(card,Rect2(23,187,190,2),Color("#d9bb86"))
		g.txt(card,LABELS[tab][i],Rect2(2,195,232,61),29,INK,true)
		if done or locked:
			if locked and not done: card.modulate=Color(.68,.66,.69)
			var seal=g.slab(hit,Rect2(181,-14,61,61),GREEN if done else VERMILION,PAPER,31,4)
			g.glyph(seal,"check" if done else "lock",Rect2(12,12,37,37))
		g._accent(hit,card)
	var enabled=missing()==-1
	var bar=g.hotspot(g.canvas,Rect2(542,657,580,119),_play,"Premiere")
	var bg=g.slab(bar,Rect2(Vector2.ZERO,bar.size),VERMILION if enabled else Color("#453b42"),GOLD,58,4)
	icon(bg,"slate",Rect2(41,21,82,76))
	g.txt(bg,"다시 상영" if ok("mixed") else "효과음 편집실",Rect2(125,15,324,89),36,PAPER,true)
	g.glyph(bg,"arrow" if enabled else "lock",Rect2(472,29,59,59))
	g._accent(bar,bg)
	if tab==3 and ok("seat"):
		badge(g.canvas,Vector2(1339,716),"mic",field.arm,"RecordTown",102.,true)

func _requires(id:String)->String:
	if ok(id): return ""
	if id in DIRECT:
		for prev in REELS[1]:
			if prev==id: break
			if not ok(prev): return prev
	if id in REELS[2] or id=="lamps":
		if not ok("running"): return "running"
		if id=="lamps":
			for prev in g.puzzle.film.SOURCES:
				if not ok(prev): return prev
	if id in REELS[3] and not ok("seat"): return "seat"
	return ""

func _goto(id:String):
	var lock=_requires(id)
	if lock:
		g.fx("knock")
		var next=0 if lock in REELS[0] else 1
		_select(next)
		var needed=g.canvas.get_node("Task_"+(_requires(lock) if _requires(lock) else lock))
		g.appear(needed,34,.39)
		var task=REELS[next].find(lock)
		if next==1 and _requires(lock): task=REELS[1].find(_requires(lock))
		g.puzzle.notice(LABELS[next][task]+"부터","lock",1.1)
		return
	g.fx("click")
	if id=="running":
		g.open("film" if ok(id) else "machine")
	elif id=="lamps": g.open("film")
	elif id in REELS[3]: field.arm(id)
	else: g.open(id)

func _play():
	var i=missing()
	if i==-1: g.open("mixing")
	else:
		_select(i)
		g.puzzle.notice(TABS[i]+"  "+str(count(i))+" / 5","lock",1.)

func show(id:String)->bool:
	if id=="production":
		_panel()
		return true
	if id in DIRECT: hats.detail(id)
	elif id in REELS[2]: optics.detail(id)
	elif id=="field": field.detail()
	elif id=="mixing": mixing.detail()
	else: return false
	var back=1 if id in DIRECT else 2 if id in REELS[2] else 3
	badge(g.page,Vector2(76,73),"slate",board.bind(back),"CallSheet",84.)
	return true

func solved(id:String):
	g.busy=false
	if id=="lamps": board(-1)
	elif id=="seat":
		board(3)
		g.puzzle.notice("녹음기 획득","sound",1.5)
	elif id in DIRECT: board(1)
	elif id in REELS[2]: board(2)

func mixed():
	if missing()!=-1:
		board(-1)
		return
	if g.phase=="done":
		g.open("")
		return
	g.puzzle.view.reset()
	g.win()
	g.fx("applause",-6)
	g.puzzle.notice("상영이 끝났습니다","check",4.35)

func drop(parent,at:Vector2):
	var pane=g.box(parent,Rect2(at,Vector2(16,24)))
	art.place(g,pane,"drop",Rect2(0,0,16,24))
	pane.hide()
	return pane
