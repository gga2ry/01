extends RefCounted
## Content for one pair. All mutable puzzle state lives in the active save slot.
var g

func _init(game):
	g = game

func v(field: String, fallback = false):
	return g.state.get(field, fallback)

func paint():
	pass

func detail(_id: String):
	pass

func act(_id: String):
	pass

func combine(_a: String, _b: String) -> String:
	return ""
