extends RefCounted
## Items use exactly the ink from the bag. The remaining pictures are
## close-up sprites or hand-inked cues on a single transparent sheet.
const Toast = preload("res://rooms/cinema_toast.gd")
const Cups = preload("res://rooms/cinema_cups.gd")
const Garden = preload("res://rooms/cinema_garden.gd")
const Painter = preload("res://rooms/cinema_painter.gd")
const Tower = preload("res://rooms/cinema_clock.gd")
const CLUES := {
	"turn":Rect2(21,54,272,260), "heat":Rect2(334,49,260,271),
	"signal":Rect2(627,35,310,298), "coffee":Rect2(939,116,310,166),
	"palette":Rect2(4,341,303,277), "inks":Rect2(361,354,220,279),
	"spotlight":Rect2(619,351,329,295), "stars":Rect2(949,365,302,231),
	"water":Rect2(46,664,219,245), "bell":Rect2(317,641,289,276),
	"kittens":Rect2(609,647,336,275), "listen":Rect2(958,649,286,258),
	"prints":Rect2(4,959,311,274), "camera":Rect2(318,953,288,273),
	"rub":Rect2(635,940,303,292), "wind":Rect2(940,969,310,259)
}
const CUTS := {
	"ice":["festival",Rect2(204,222,402,395)],
	"cherries":["festival",Rect2(624,222,414,395)],
	"dog":["festival",Rect2(1055,222,412,395)],
	"bee":["garden_sprites",Garden.CELLS[3]],
	"drop":["garden_sprites",Garden.CELLS[5]],
	"bubble_cat":["cups_bubbles",Cups.FORMS[3]],
	"bubble_rabbit":["cups_bubbles",Cups.FORMS[4]],
	"pendulum":["tower_parts",Tower.FRAMES[1]]
}

# Hold the two frequently reused atlases while the square is open.
# Godot otherwise releases the last reference every time a balloon closes.
var clues:Texture2D
var items:Texture2D

func place(g,parent:Control,id:String,r:Rect2):
	if id.begins_with("cue_"):
		g.puzzle.cut.icon(parent,id.trim_prefix("cue_"),r)
		return
	if id.begins_with("swatch"):
		var mix=Painter.MIXES[int(id[-1])]
		g.glyph(parent,"wish_ink",r,Painter.PIGMENTS[mix])
		g.glyph(parent,"wish_glint",r,Color.WHITE)
		return
	if g.Items.RECTS.G.has(id):
		items=g.Items.place(g,parent,id,r).texture.atlas
		return
	var tex=AtlasTexture.new()
	if id in CLUES:
		if not clues: clues=g.texture("cinema_clues")
		tex.atlas=clues
		tex.region=CLUES[id]
	elif id in Toast.PIECES:
		tex.atlas=g.texture("toast_table")
		tex.region=Toast.PIECES[id]
	else:
		tex.atlas=g.texture(CUTS[id][0])
		tex.region=CUTS[id][1]
	tex.filter_clip=true
	var view=g.picture(parent,tex,r)
	view.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
