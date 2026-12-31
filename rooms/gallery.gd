extends "res://interface.gd"
## Independent illustrations, each with a separate notebook entry.
const TRAIN = preload("res://progress.gd")
const NAMES = {"A":"무인 빨래방", "B":"이발소", "C":"인형극장", "D":"사진관", "E":"재봉실", "F":"여름방학 과학실"}
const PAPER = Color("#f0eadd")
const TYPE = Color("#282b32")
const ACCENT = Color("#ad4029")
const MILK = Color("#fffcf3")
# The previous puzzles had incompatible progress flags. Leave their file intact.
const SAVE = "user://rooms.cfg"
var journal = ConfigFile.new()
var preferences = TRAIN.new()
var page: Control
signal chosen(id:String)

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

func gallery():
	_new_page()
	slab(page,FULL,PAPER)
	var i=0
	for id in NAMES:
		var x=79+(i%3)*510
		var y=53+floori(i/3.0)*365
		var b=hotspot(page,Rect2(x,y,486,335),chosen.emit.bind(id),id,"travel")
		var card=slab(b,Rect2(0,0,486,335),MILK,INVISIBLE,4,5)
		_photo(card,id,Rect2(11,11,464,261))
		txt(card,NAMES[id],Rect2(32,273,422,58),27,TYPE,true)
		var record=journal.get_value(id,"progress",{})
		if not record.is_empty():
			var done=record.get("phase","")=="done"
			var dot=slab(card,Rect2(429,281,42,42),ACCENT if done else TYPE,INVISIBLE,21)
			glyph(dot,"check" if done else "return",Rect2(8,8,26,26),MILK)
		_accent(b,card)
		i+=1
	var cabin=hotspot(page,Rect2(648,794,368,92),_cabin,"Cabin","travel")
	var bar=slab(cabin,Rect2(0,0,368,92),INK,INVISIBLE,46,3)
	glyph(bar,"moon",Rect2(40,23,46,46),CREAM)
	txt(bar,"침대 열차",Rect2(94,0,180,90),29,MILK,true)
	glyph(bar,"check" if preferences.p.finished else "chevron",Rect2(295,29,34,34),CREAM)
	_accent(cabin,bar)
	appear(page,6,.16)

func _cabin():
	get_tree().change_scene_to_file("res://main.tscn")
