extends "res://rooms/puzzle.gd"
## Both sizes of the mirror use the same illustrated decals and cleaning path.
const FACES = [Rect2(1160,32,156,147),Rect2(1161,195,155,150),Rect2(1162,362,155,153)]
const ORDER = [2,0,1]
const SOAP = Rect2(0,64,1024,416)
const STREAK = Rect2(0,572,1024,416)
const BEADS = Rect2(0,1060,1024,416)
const DRY_OPACITY = .84
const WET_OPACITY = .29
var pane:Control
var marks:Control
var prints:Rect2

func show_glass(clue:Rect2):
	# Register the dirty patch to the glass above the reflected headrest.
	var scale=clue.size.x/448.
	var area=Rect2(clue.position-Vector2(20,53)*scale,Vector2(488,208)*scale)
	prints=Rect2(clue.position-area.position,clue.size)
	pane=g.box(g.canvas,area)
	marks=_layer(v("coast_clean"),v("coast_smudge"),v("coast_mist"))

func _decal(src:Rect2,holder:Control,opacity:float):
	var mark=g.crop("mirror_marks",src,Rect2(Vector2.ZERO,pane.size))
	mark.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mark.modulate.a=opacity
	mark.reparent(holder,false)
	return mark

func _layer(clean:bool,smudged:bool,wet:bool) -> Control:
	var layer=g.box(pane,Rect2(Vector2.ZERO,pane.size))
	if clean:
		for i in 3:
			var width=prints.size.x/3.
			var r=Rect2(prints.position+Vector2(width*i,0),Vector2(width,prints.size.y))
			var photo=g.crop("B",FACES[ORDER[i]],r)
			photo.flip_h=true
			photo.modulate=Color(.91,.94,1,.93)
			photo.reparent(layer,false)
	else:
		_decal(STREAK if smudged else SOAP,layer,WET_OPACITY if wet else DRY_OPACITY)
		if wet: _decal(BEADS,layer,1.)
	return layer

func _in_hand() -> Control:
	g.busy=true
	g.selected_tile.hide()
	return g._prop_at(g.sel,g.BAG)

func spray():
	var bottle=_in_hand()
	var area=pane.get_global_rect()
	var nozzle=area.position+area.size*Vector2(.96,.53)
	var t=bottle.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(bottle,"position",nozzle-bottle.pivot_offset+Vector2(19,60),.28)
	t.parallel().tween_property(bottle,"rotation",.19,.28)
	await t.finished
	g.fx("spritz",-7.)
	# Only the droplets spread out from the nozzle. The residue stays put.
	var wet=_decal(BEADS,pane,0.)
	wet.pivot_offset=pane.size*Vector2(.96,.53)
	wet.scale=Vector2(.55,.66)
	var spritz=bottle.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	spritz.tween_property(bottle,"rotation",.05,.12)
	spritz.tween_property(marks,"modulate:a",WET_OPACITY/DRY_OPACITY,.28)
	spritz.tween_property(wet,"modulate:a",1.,.25)
	spritz.tween_property(wet,"scale",Vector2.ONE,.32)
	spritz.tween_property(bottle,"modulate:a",0.,.14).set_delay(.22)
	await spritz.finished
	g.take("spray")
	g.state.coast_mist=true
	g.busy=false
	g.refresh()

func wipe():
	var wet:bool=v("coast_mist")
	var towel=_in_hand()
	var area=pane.get_global_rect()
	var start=area.position+area.size*Vector2(0,.71)-towel.pivot_offset
	var finish=start+area.size*Vector2(1.,-.31)
	# Two complementary clips follow the cloth. Neither layer slides over
	# the reflection and the portraits never appear during a dry pass.
	var before=g.box(pane,Rect2(Vector2.ZERO,pane.size))
	before.clip_contents=true
	marks.reparent(before,false)
	var after=g.box(pane,Rect2(0,0,0,pane.size.y))
	after.clip_contents=true
	_layer(wet,true,false).reparent(after,false)
	var t=towel.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(towel,"position",start,.24)
	t.parallel().tween_property(towel,"rotation",-.24,.24)
	t.parallel().tween_property(towel,"scale",Vector2.ONE*clampf(area.size.x/480.,1.,1.65),.24)
	t.tween_callback(g.fx.bind("cloth"))
	t.tween_property(towel,"position",finish,.54)
	t.parallel().tween_property(towel,"rotation",.09,.54)
	t.parallel().tween_property(before,"position:x",pane.size.x,.54)
	t.parallel().tween_property(marks,"position:x",-pane.size.x,.54)
	t.parallel().tween_property(after,"size:x",pane.size.x,.54)
	if wet:
		t.tween_property(towel,"modulate:a",0.,.15)
	else:
		t.tween_property(towel,"position",finish.lerp(start,.42),.21)
		t.parallel().tween_property(towel,"rotation",-.18,.21)
		t.tween_property(towel,"position",g.BAG-towel.pivot_offset,.31)
		t.parallel().tween_property(towel,"scale",Vector2.ONE*.30,.31)
	await t.finished
	g.busy=false
	if wet:
		g.take("towel")
		g.state.coast_clean=true
		g.state.erase("coast_smudge")
		if g.detail=="reflection": g.refresh()
		else: g.open("reflection")
	else:
		g.state.coast_smudge=true
		g.sel=""
		g.refresh()
