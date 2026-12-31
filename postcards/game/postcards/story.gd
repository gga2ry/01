extends RefCounted
## The progress saved here is a resting pose, never a halfway animation.
## Selecting a different postcard does not discard a clue.
const Giraffe = preload("bakery/giraffe.gd")
const Pearl = preload("bakery/pearl.gd")
enum Action { NONE, READ, CAUGHT, SPILL, SWAT, RETURN }
enum Paper { CLOSED, CLUE, SOLVED }
enum Jewel { IN_SHELL, BY_CAT, ON_STREET, SOLVED }
const PAPER_AT := Vector2(530,1162)
const CLAM_AT := Vector2(758,1174)
const TURN_AT := 2.12
const DURATION := [0.,2.65,3.92,1.9,1.2,1.98]

var paper := Paper.CLOSED
var jewel := Jewel.IN_SHELL
var action := Action.NONE
var age := 0.

func restore(file: ConfigFile) -> void:
	paper = clampi(int(file.get_value("bakery","paper",0)),0,Paper.SOLVED) as Paper
	jewel = clampi(int(file.get_value("bakery","pearl",0)),0,Jewel.SOLVED) as Jewel

func save(file: ConfigFile) -> void:
	file.set_value("bakery","paper",paper)
	file.set_value("bakery","pearl",jewel)

func collection() -> Array[int]:
	var cards: Array[int] = [0]
	if paper==Paper.SOLVED: cards.append(1)
	if jewel==Jewel.SOLVED: cards.append(2)
	return cards

func tap(at: Vector2, slot: int, padding: float, time: float) -> Action:
	if action!=Action.NONE: return Action.NONE
	if jewel==Jewel.ON_STREET and at.distance_to(Pearl.PICK)<22.+padding*1.4:
		jewel = Jewel.SOLVED
		action = Action.RETURN
	elif jewel==Jewel.BY_CAT and (slot==0 or at.distance_to(Pearl.REST)<24.+padding):
		jewel = Jewel.ON_STREET
		action = Action.SWAT
	elif slot==2 and jewel==Jewel.IN_SHELL:
		jewel = Jewel.BY_CAT
		action = Action.SPILL
	elif paper==Paper.CLUE and Giraffe.hit(at,time,padding):
		paper = Paper.SOLVED
		action = Action.CAUGHT
	elif paper!=Paper.SOLVED and Rect2(403,1080,166 if paper==Paper.CLOSED else 215,153).grow(padding*.6).has_point(at):
		paper = Paper.CLUE
		action = Action.READ
	age = 0.
	return action

func tick(delta: float) -> int:
	if action==Action.NONE: return 0
	age += delta
	if age<DURATION[action]: return 0
	var reward := 1 if action==Action.CAUGHT else (2 if action==Action.RETURN else 0)
	action = Action.NONE
	return reward

func paper_pose() -> int:
	if action==Action.CAUGHT: return 1 if age<TURN_AT else 2
	return 3 if paper==Paper.SOLVED else int(paper)

func paper_age() -> float:
	if action==Action.CAUGHT and age>=TURN_AT: return age-TURN_AT
	return age if action==Action.READ else 4.

func pearl_pose() -> int:
	if action==Action.RETURN: return 3
	return 4 if jewel==Jewel.SOLVED else int(jewel)

func pearl_age() -> float:
	return age if action in [Action.SPILL,Action.SWAT,Action.RETURN] else 4.

func caught_age() -> float:
	return age if action==Action.CAUGHT and age<1.8 else -1.
