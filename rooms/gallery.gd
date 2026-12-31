extends "res://interface.gd"
## The title-free stage picker. Each column pairs two rooms, or splits into independent prints.
const TRAIN = preload("res://progress.gd")
const RUN = "ABCDEF"
const DUOS = ["AB", "CD", "EF"]
const NAMES = {"A":"무인 빨래방", "B":"이발소", "C":"인형극장", "D":"사진관", "E":"재봉실", "F":"여름방학 과학실"}
const PAPER = Color("#f0eadd")
const TYPE = Color("#282b32")
const ACCENT = Color("#ad4029")
const MILK = Color("#fffcf3")
const SAVE = "user://stages.cfg"
var journal = ConfigFile.new()
var preferences = TRAIN.new()
var paired := true
var page: Control
signal chosen(slot: String)

func texture(letter: String) -> Texture2D:
	return load("res://rooms/art/" + letter + ".png")

func _new_page():
	if is_instance_valid(page):
		page.hide()
		page.queue_free()
	page = box(self, FULL)

func _photo(parent, id: String, r: Rect2):
	var photo = picture(parent, texture(id), r)
	photo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return photo

func _mark(node, id: String, center: Vector2):
	var record = journal.get_value(id,"progress",{})
	if record.is_empty(): return
	var done = record.get("phase","") == "done"
	var dot = slab(node, Rect2(center - Vector2(20,20),Vector2(40,40)), ACCENT if done else TYPE, INVISIBLE, 20)
	glyph(dot, "check" if done else "return", Rect2(7,7,26,26), MILK)

func _pick_tab(tab: bool):
	if tab == paired: return
	paired = tab
	journal.set_value("settings","linked",paired)
	journal.save(SAVE)
	gallery()

func gallery():
	_new_page()
	slab(page, FULL, PAPER)
	var tabs = slab(page,Rect2(98,44,338,72),Color("#e0d9cb"),INVISIBLE,36)
	for i in 2:
		var active = paired == (i == 0)
		var b = hotspot(tabs,Rect2(5 + i*164,5,164,62),_pick_tab.bind(i == 0),"Linked" if i == 0 else "Single")
		if active: slab(b,Rect2(0,0,164,62),TYPE,INVISIBLE,31)
		var col = MILK if active else TYPE
		glyph(b,"link" if i==0 else "stages",Rect2(34,17,28,28),col)
		txt(b,["연결","개별"][i],Rect2(64,0,78,62),26,col)
	var cabin = hotspot(page, Rect2(1290,40,278,82), _cabin, "Cabin")
	var signboard = slab(cabin,Rect2(0,5,278,72),MILK,INVISIBLE,36)
	glyph(signboard,"moon",Rect2(26,17,38,38),TYPE)
	txt(signboard,"침대 열차",Rect2(62,0,154,72),26,TYPE,true)
	glyph(signboard,"check" if preferences.p.finished else "chevron",Rect2(222,21,30,30),ACCENT)
	_accent(cabin, signboard)
	for col in 3:
		var duo = DUOS[col]
		var x = 97 + col*500
		if paired:
			var b = hotspot(page, Rect2(x,157,470,590), chosen.emit.bind(duo),duo)
			var strip = slab(b,Rect2(0,0,470,590),MILK,INVISIBLE,2,4)
			_photo(strip,duo[0],Rect2(11,11,448,252))
			_photo(strip,duo[1],Rect2(11,270,448,252))
			var badge = slab(strip,Rect2(207,238,56,56),MILK,INVISIBLE,28)
			glyph(badge,"link",Rect2(9,9,38,38),TYPE)
			_mark(strip,duo,Vector2(435,35))
			_accent(b,strip)
			txt(strip,NAMES[duo[0]]+"   ·   "+NAMES[duo[1]], Rect2(0,524,470,62),28,TYPE,true)
		else:
			for row in 2:
				var id = duo[row]
				var b = hotspot(page,Rect2(x,160+row*377,470,333),chosen.emit.bind(id),id)
				var card = slab(b,Rect2(0,0,470,333),MILK,INVISIBLE,2,4)
				_photo(card,id,Rect2(11,11,448,252))
				txt(card,NAMES[id],Rect2(0,263,470,65),28,TYPE,true)
				_mark(card,id,Vector2(435,35))
				_accent(b,card)
	if paired:
		var all = hotspot(page,Rect2(642,797,380,90),chosen.emit.bind(RUN),RUN)
		var bar = slab(all,Rect2(0,0,380,90),TYPE,INVISIBLE,45)
		var phase = journal.get_value(RUN,"progress",{}).get("phase","")
		var title = "여섯 방 이어하기" if phase in ["play","passage"] else "여섯 방 한 번에"
		txt(bar,title,Rect2(20,0,292,90),29,MILK)
		glyph(bar,"check" if phase=="done" else "arrow",Rect2(302,26,38,38),MILK)
		_accent(all,bar)
	appear(page,6,.16)

func _cabin():
	get_tree().change_scene_to_file("res://main.tscn")
