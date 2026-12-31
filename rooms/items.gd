extends RefCounted
## A logical item can look entirely different in another room. These are
## native-pixel atlas coordinates, with a gutter for minification.
const EDGES = preload("res://rooms/edges.gdshader")
const RECTS = {
	"A":{"coin":Rect2(198,64,569,593), "towel":Rect2(1131,68,855,597)},
	"B":{"spray":Rect2(111,90,473,590), "towel":Rect2(596,318,582,353),
		"key":Rect2(145,800,952,346)},
	"C":{"gear":Rect2(0,0,1254,1254), "paper_moon":Rect2(817,26,449,461),
		"pass":Rect2(231,520,1054,491)},
	"D":{"scissors":Rect2(80,128,1516,750), "hat":Rect2(677,119,528,384),
		"balloon":Rect2(214,655,203,583), "key":Rect2(652,813,568,228)},
	"E":{"spool":Rect2(46,94,464,364), "button":Rect2(592,93,344,348),
		"butterfly":Rect2(999,56,501,401), "pin":Rect2(91,529,373,436),
		"needle":Rect2(1005,525,472,450), "door_key":Rect2(218,3,1336,446),
		"carrot":Rect2(168,104,682,1270)},
	"F":{"button":Rect2(116,151,395,399), "key":Rect2(925,154,1123,389),
		"door_key":Rect2(174,462,1384,421)},
	"G":{"crank":Rect2(545,66,479,369), "bulb":Rect2(1140,21,266,460),
		"star_key":Rect2(26,537,453,462), "popcorn":Rect2(581,530,364,477),
		"coupon":Rect2(1028,598,494,324)}
}
static var masks := {}

static func sheet(room:String,id:String) -> String:
	if id in ["gear","scissors","carrot"]: return id
	return "extras" if id=="door_key" else "props_"+room

static func place(ui, parent:Control, id:String, dest:Rect2) -> TextureRect:
	var a = AtlasTexture.new()
	a.atlas = ui.texture(sheet(ui.room,id))
	a.region = RECTS[ui.room][id]
	a.filter_clip = true
	var art = ui.picture(parent,a,dest)
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if ui.room=="E" or id=="spray":
		var edges=ShaderMaterial.new()
		edges.shader=EDGES
		edges.set_shader_parameter("felt",ui.room=="E")
		art.material=edges
	return art

static func mask_for(room:String,id:String,tex:Texture2D) -> BitMap:
	var name=room+"/"+id
	if not masks.has(name):
		var mask=BitMap.new()
		mask.create_from_image_alpha(tex.get_image(),.50 if room=="E" else .28)
		masks[name]=mask
	return masks[name]
