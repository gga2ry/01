extends RefCounted
## Original illustrations, atlas regions in native pixels. Never stretch a prop.
const SHEET = preload("res://rooms/art/objects.png")
const RECTS = {
	"coin":Rect2(40,48,287,292), "towel":Rect2(357,51,342,294),
	"spray":Rect2(747,22,303,322), "paper_moon":Rect2(34,398,299,304),
	"spool":Rect2(412,393,254,317), "balloon":Rect2(777,378,229,373),
	"hat":Rect2(14,755,345,304), "button":Rect2(384,757,289,293),
	"butterfly":Rect2(692,768,386,285), "pin":Rect2(32,1086,291,335),
	"needle":Rect2(350,1086,304,338), "pass":Rect2(678,1133,397,248),
	"key":Rect2(171,976,866,278)
}

static func place(ui, parent:Control, id:String, dest:Rect2) -> TextureRect:
	var a = AtlasTexture.new()
	a.atlas = ui.PROPS if id=="key" else SHEET
	a.region = RECTS[id]
	a.filter_clip = true
	var art = ui.picture(parent, a, dest)
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return art
