extends SceneTree
## Isolated regression and optional input recording. No access to the player's file.
const SCENE := preload("res://game/postcards/postcards.tscn")
const TARGETS := preload("res://game/postcards/targets.gd")
var app
var scratch := "user://postcards-test-%d.cfg" % Time.get_ticks_usec()
var errors := 0
var cursor: Node2D
var capture := ""
var pulse := -1.

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			capture = arg.trim_prefix("--shots=")
	run.call_deferred()

func create() -> void:
	app = SCENE.instantiate()
	app.save_path = scratch
	root.add_child(app)
	if not capture.is_empty():
		cursor = Node2D.new()
		app.add_child(cursor)
		cursor.draw.connect(func():
			if pulse>=0 and pulse<1.:
				cursor.draw_arc(Vector2.ZERO,10+19*pulse,.0,TAU,32,Color(.35,.12,.05,1.-pulse),6,true)
				cursor.draw_arc(Vector2.ZERO,10+19*pulse,.0,TAU,32,Color(1,1,.9,1.-pulse),3.,true))

func _process(delta: float) -> bool:
	if not capture.is_empty() and pulse>=0 and pulse<1.1:
		pulse += delta*2.8
		cursor.queue_redraw()
	return false

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func pause(frames: int) -> void:
	for n in frames: await process_frame

func shot(label: String) -> void:
	print("Frame ", Engine.get_process_frames(), " · ", label)
	if not capture.is_empty():
		root.get_texture().get_image().save_png(capture+"/"+label+".png")

func tap(p: Vector2, touch: bool=true) -> void:
	if not capture.is_empty():
		cursor.position = p
		pulse = 0.
	for on in [true,false]:
		var event
		if touch:
			event = InputEventScreenTouch.new()
			event.index = 0
		else:
			event = InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = on
		event.position = app.to_global(p)
		Input.parse_input_event(event)
		await pause(3)

func click(id: String, touch: bool=true) -> void:
	check(app.zones.has(id),"Missing button "+id)
	if app.zones.has(id): await tap(app.zones[id].get_center(),touch)

func location(p: Vector2) -> Vector2:
	return app.sheet.position+app.sheet.size*p/app.SIZE

const Story = preload("res://game/postcards/story.gd")
const FROG := Vector2(466,1120)

func find(slot: int) -> void:
	await tap(location(TARGETS.point(slot)))

func giraffe() -> void:
	var head := Story.Giraffe.site(app.picture.time)*Vector2(-25,0)
	await tap(location(head),false)

func album() -> void:
	for card in [1,2]:
		await click("next")
		await pause(33)
		check(app.deck==card,"Postcard order")
		shot("1%d-cover"%[4+card*2])
		await click("open")
		await pause(39)
		check(app.reading and not app.picture.playing,"Artwork only")
		check(not app.zones.has("hint") and not app.zones.has("slot0"),"No puzzles on special cards")
		shot("1%d-print"%[5+card*2])
		await pause(40)
		await click("back")
		await pause(23)

func demo() -> void:
	create()
	await pause(16)
	check(app.cards==[0] and not app.zones.has("next"),"No spoilers")
	shot("01-gallery")
	await pause(24)
	await click("open")
	await pause(43)
	shot("02-bakery")
	await find(1)
	await pause(40)
	shot("03-snail")
	await tap(location(FROG))
	await pause(40)
	shot("04-paper")
	await pause(56)
	check(app.story.paper==Story.Paper.CLUE and app.cards==[0],"Only a clue")
	await giraffe()
	await pause(17)
	shot("05-bread")
	await pause(60)
	shot("06-flip")
	await pause(25)
	shot("07-miniature")
	await pause(55)
	check(app.reward==1 and app.cards==[0,1],"Garden postcard")
	shot("08-garden")
	await pause(39)
	await click("keep")
	await pause(43)
	await find(2)
	await pause(25)
	shot("09-roll")
	await pause(49)
	shot("10-pearl")
	await find(0)
	await pause(17)
	shot("11-swat")
	await pause(37)
	shot("12-pick")
	await tap(location(Story.Pearl.PICK))
	await pause(44)
	shot("13-shell")
	await pause(57)
	check(app.reward==2 and app.cards==[0,1,2],"Noon postcard")
	shot("14-noon")
	await pause(37)
	await click("keep")
	await pause(42)
	check(app.stamped and app.found==7,"All normal finds saved")
	await click("back")
	await pause(36)
	shot("15-collection")
	await album()
	await click("next")
	await pause(50)
	check(app.deck==0 and not app.reading,"Back to bakery")
	shot("20-return")

func reload_app() -> void:
	app.sound.toggle(true)
	app.queue_free()
	await pause(6)
	create()
	await pause(8)

func regression() -> void:
	var old := ConfigFile.new()
	old.set_value("post","card0",2)
	old.set_value("post","card1",7)
	old.set_value("post","index",2)
	old.set_value("post","stamps",7)
	old.set_value("post","secrets",6)
	old.save(scratch)
	create()
	await pause(10)
	check(app.deck==0 and app.cards==[0] and app.found==2 and app.stamped,"Legacy unlock isolation")
	await click("picture",false)
	await pause(16)
	await giraffe()
	await tap(location(app.FLOWERS))
	check(not app.butterflies and app.story.paper==0,"No premature unlock")
	await click("hint")
	check(app.hint==0,"Hint")
	await click("fold")
	await pause(11)
	check(app.immersive and app.zones.size()==1,"Hide tray")
	await find(2)
	await pause(12)
	check(not app.immersive and app.found==2,"No tap through")
	await click("slot2")
	check(app.hint==2,"Specific hint")
	var anchor := location(TARGETS.point(2))
	app._magnify(anchor,2.1)
	check(location(TARGETS.point(2)).distance_to(anchor)<.1,"Zoom anchor")
	await tap(anchor,false)
	await pause(62)
	check(app.found==6 and app.story.jewel==1 and app.cards==[0],"Zoomed skater")
	await reload_app()
	await click("open")
	await pause(13)
	check(app.story.jewel==1,"Pearl restored")
	await find(0)
	await pause(42)
	check(app.found==7 and app.story.jewel==2,"Swat and stamp")
	await tap(location(Story.Pearl.PICK))
	await pause(94)
	check(app.reward==2 and app.cards==[0,2],"Noon first")
	await click("keep")
	await pause(17)
	await tap(location(app.FLOWERS))
	check(app.butterflies,"Flower sighting")
	await click("reset")
	check(app.found==0 and app.stamped and app.cards==[0,2],"Replay keeps rewards")
	await tap(location(FROG))
	await pause(86)
	await click("back")
	await pause(18)
	await click("next")
	await pause(18)
	check(app.deck==2 and not app.zones.has("dot1"),"Skip missing card")
	await click("open")
	await pause(18)
	var still: float = app.picture.time
	await find(0)
	await tap(location(FROG))
	check(app.found==0 and app.picture.time==still and not app.zones.has("hint"),"Static print")
	await click("back")
	await pause(14)
	await click("sound")
	await reload_app()
	check(app.deck==2 and app.cards==[0,2] and app.sound.muted,"Restored collection and sound")
	await click("next")
	await pause(17)
	await click("open")
	await pause(17)
	check(app.story.paper==1,"Clue restored")
	await giraffe()
	await pause(150)
	check(app.reward==1 and app.cards==[0,1,2] and app.found==0,"Paper second without targets")
	await click("keep")
	await pause(18)
	await reload_app()
	check(app.cards==[0,1,2] and app.stamped and app.butterflies,"Both rewards permanent")
	check(app.book.get_value("post","card1")==7 and app.book.get_value("post","secrets")==7,"Legacy data kept")

func run() -> void:
	if not capture.is_empty() or "--demo" in OS.get_cmdline_user_args():
		await demo()
	else:
		await regression()
	app.sound.toggle(true)
	if DisplayServer.get_name()=="headless": OS.delay_msec(220)
	await pause(9)
	app.queue_free()
	await pause(3)
	if FileAccess.file_exists(scratch):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch))
	print("Postcards regression · failures = ",errors)
	quit(0 if errors==0 else 1)
