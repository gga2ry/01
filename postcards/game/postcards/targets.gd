extends RefCounted

## Silhouettes, focus points and hit areas share native illustration coordinates.
## The thumbnails sample the page directly, so no rectangular crop is visible.
const SHEET := preload("res://game/postcards/bakery/art/Street.png")
const LABELS := ["낮잠 자는 고양이", "밀가루를 나르는 달팽이", "롤러스케이트를 탄 조개"]
const FOCUS := [Vector2(183,1324), Vector2(479,486), Vector2(757,1174)]
# Outlines run around the object itself. Concavities between feet, around
# the handle and between the claws leave the card's paper showing through.
const OUTLINES := [
	[
		90,1350,86,1347,85,1341,90,1331,93,1315,96,1313,101,1321,110,1317,122,1317,
		132,1305,135,1305,136,1320,154,1310,170,1304,193,1301,224,1303,248,1305,
		263,1310,276,1320,290,1325,324,1339,343,1344,349,1348,349,1353,345,1356,
		336,1357,319,1352,294,1340,294,1345,290,1347,282,1347,273,1343,265,1343,
		259,1346,232,1346,228,1343,211,1346,185,1346,178,1350,156,1354,146,1360,
		134,1360,133,1357,104,1355,99,1359,88,1359,87,1356,
	], [
		441,513,454,509,449,502,451,489,458,478,453,473,451,460,457,458,467,451,
		474,444,479,447,491,457,497,459,496,472,491,476,502,489,507,483,511,464,
		508,461,510,455,514,453,518,455,519,461,514,465,511,480,519,463,519,457,
		524,453,529,455,530,460,526,464,519,486,519,499,517,510,509,513,487,514,
		476,518,443,517,
	], [
		709,1150,720,1139,734,1133,750,1127,777,1123,794,1130,801,1132,807,1140,
		818,1149,821,1158,826,1164,825,1174,829,1183,825,1190,813,1195,803,1196,
		790,1204,791,1208,804,1213,809,1211,811,1215,808,1217,813,1223,810,1229,
		803,1230,801,1234,795,1236,790,1234,789,1240,782,1241,780,1237,781,1232,
		778,1231,782,1220,780,1216,781,1213,773,1209,759,1212,736,1210,732,1219,
		732,1225,735,1230,731,1234,732,1241,728,1246,722,1247,719,1244,717,1249,
		711,1250,707,1248,699,1249,695,1245,698,1238,696,1234,698,1229,706,1223,
		719,1217,726,1205,713,1199,706,1191,698,1184,698,1178,705,1178,709,1175,
		702,1171,698,1166,699,1158,703,1154,
	],
]
static var _icons: Array[Dictionary] = []

static func _get_icon(key:int) -> Dictionary:
	if _icons.is_empty():
		_icons.resize(OUTLINES.size())
	if _icons[key].is_empty():
		var polygon := PackedVector2Array()
		var uv := PackedVector2Array()
		var coords: Array = OUTLINES[key]
		var artwork: Texture2D = SHEET
		for i in range(0,coords.size(),2):
			var p := Vector2(coords[i],coords[i+1])
			polygon.append(p)
			uv.append(p / artwork.get_size())
		var box := Rect2(polygon[0],Vector2.ZERO)
		for p in polygon:
			box = box.expand(p)
		_icons[key] = {"poly":polygon,"uv":uv,"box":box,"texture":artwork}
	return _icons[key]

static func draw_icon(canvas:CanvasItem,slot:int,center:Vector2,extent:float) -> void:
	var icon := _get_icon(slot)
	var box: Rect2 = icon.box
	var ratio := extent / maxf(box.size.x,box.size.y)
	var anchor := box.get_center().lerp(point(slot),0.20)
	var transform := Transform2D(Vector2.RIGHT*ratio,Vector2.DOWN*ratio,center-anchor*ratio)
	canvas.draw_polygon(transform * icon.poly,PackedColorArray([Color.WHITE]),icon.uv,icon.texture)

static func point(slot:int) -> Vector2:
	return FOCUS[slot]

static func label(slot:int) -> String:
	return LABELS[slot]

static func hit(p:Vector2,padding:float) -> int:
	for slot in 3:
		var icon := _get_icon(slot)
		var box: Rect2 = icon.box
		if not box.grow(padding+1.0).has_point(p):
			continue
		var polygon: PackedVector2Array = icon.poly
		if Geometry2D.is_point_in_polygon(p,polygon):
			return slot
		for i in polygon.size():
			var nearest := Geometry2D.get_closest_point_to_segment(p,polygon[i-1],polygon[i])
			if nearest.distance_squared_to(p) <= padding*padding:
				return slot
	return -1
