extends RefCounted
## Snapshots come from two printed sheets. Their local coordinates are
## independent of the map and preserve the illustrator's uneven gutters.
const TAKES := [0,311,611,916,1246]
const CROWD := [0,418,831,1254]
const SOUNDS := ["purr","rustle","scoot","purr","popcorn","sneeze","bubble",
	"woof","spritz","button","rustle","key","gull","sneeze","bubble","purr",
	"bell","rustle","cup","spritz","popcorn","knock","sniff","pour","paper"]
const INK := Color("#25202a")
const CREAM := Color("#fff5d9")
var g
var cameo:Control

func _init(game):
	g=game

func region(id:int) -> Rect2:
	var n=id if id<16 else id-16
	var columns=4 if id<16 else 3
	var dx=315.7 if id<16 else 418.
	var cuts=TAKES if id<16 else CROWD
	var j=floori(float(n)/columns)
	return Rect2((n%columns)*dx,cuts[j],dx,cuts[j+1]-cuts[j]).grow(-5)

func still(parent,id:int,rect:Rect2,crop:=Rect2(0,0,1,1)) -> TextureRect:
	var a=AtlasTexture.new()
	a.atlas=g.texture("town_takes" if id<16 else "town_crowd")
	var cell=region(id)
	a.region=Rect2(cell.position+cell.size*crop.position,cell.size*crop.size)
	a.filter_clip=true
	var art=g.picture(parent,a,rect)
	art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return art

func sound(id:int):
	g.fx(SOUNDS[id],-5.)

func pop(id:int,at:Vector2,span:=228.,hold:=1.18,voice:=true):
	# Leave controls exposed, including the object that caused this response.
	if is_instance_valid(cameo):
		cameo.hide()
		cameo.queue_free()
	var margin=span*.5+25.
	var pos=at+Vector2(0,-margin-38.)
	if pos.y<margin: pos.y=at.y+margin+40.
	pos=pos.clamp(Vector2(margin,margin),g.FULL.size-Vector2(margin,margin))
	var side=1. if pos.x<832. else -1.
	var base=Rect2(pos-Vector2.ONE*span*.5,Vector2.ONE*span)
	cameo=g.slab(g.page,base,CREAM,INK,7,6)
	cameo.name="Aside"
	cameo.z_index=3
	var inner=Rect2(Vector2.ZERO,base.size).grow(-10)
	var snap=still(cameo,id,inner)
	cameo.pivot_offset=base.size*.5
	cameo.scale=Vector2(.13,.13)
	cameo.rotation=-side*.18
	var entry=cameo.create_tween()
	entry.tween_property(cameo,"scale",Vector2.ONE,.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	entry.parallel().tween_property(cameo,"rotation",side*.064,.25)
	if id in [2,5,7,9,11,13,19,22]:
		var beat=snap.create_tween()
		beat.tween_interval(.18)
		for x in [-3,3,-2,2,0]:
			beat.tween_property(snap,"position:x",inner.position.x+x,.055)
	entry.tween_interval(hold)
	entry.tween_property(cameo,"position:y",base.position.y-26.,.23)
	entry.parallel().tween_property(cameo,"modulate:a",0.,.23)
	entry.tween_callback(cameo.queue_free)
	if voice: sound(id)
	return cameo
