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

func run() -> void:
	create()
	await pause(10)
	shot("01-gallery")
	if not capture.is_empty():
		await pause(32)
		for i in 3:
			await click("next")
			await pause(19)
			shot("card-%d"%app.deck)
			await pause(27)
		await click("open")
		await pause(30)
		shot("02-bakery")
		await pause(27)
		await click("slot1")
		await pause(27)
		shot("03-hint")
		await tap(location(TARGETS.point(0,1)))
		await pause(47)
		await click("fold")
		await pause(26)
		shot("04-picture")
		await pause(35)
		await click("fold")
		await pause(30)
		await tap(location(TARGETS.point(0,0)))
		await pause(43)
		await tap(location(TARGETS.point(0,2)))
		await pause(22)
		shot("05-stamp")
		await pause(33)
		await tap(location(app.FLOWERS[0]))
		await pause(82)
		shot("06-changed")
		await click("back")
		await pause(40)
		shot("07-return")
		check(app.stamps==1 and app.secrets==1 and not app.reading,"Demo progression")
	else:
		for i in 3:
			check(app.deck==i,"Card order")
			await click("picture",false)
			await pause(14)
			check(app.reading,"Entry")
			await tap(location(app.FLOWERS[i]))
			check(app.secrets & (1<<i)==0,"Secret unlocked early")
			await click("hint")
			check(app.hint==0,"Initial hint")
			await tap(location(TARGETS.point(i,2)))
			check(app.found[i]==4,"First find")
			await tap(location(TARGETS.point(i,2)))
			check(app.found[i]==4,"Duplicate find")
			await click("fold")
			await pause(11)
			check(app.immersive and app.zones.size()==1,"Hide target tray")
			await tap(location(TARGETS.point(i,1)))
			await pause(11)
			check(not app.immersive and app.found[i]==4,"Return without accidental tap")
			await click("slot1")
			check(app.hint==1,"Specific hint")
			var anchor := location(TARGETS.point(i,1))
			app._magnify(anchor,2.1)
			check(location(TARGETS.point(i,1)).distance_to(anchor)<.1,"Zoom anchor")
			await tap(anchor,false)
			check(app.found[i]==6,"Zoomed find")
			await click("hint")
			check(app.zoom==1. and app.hint==0,"Reframe hint")
			await tap(location(TARGETS.point(i,0)))
			check(app.found[i]==7 and app.stamps&(1<<i)!=0,"Completion stamp")
			await tap(location(app.FLOWERS[i]))
			check(app.secrets&(1<<i)!=0,"Hidden visit")
			await click("reset")
			check(app.found[i]==0 and app.stamps&(1<<i)!=0,"Replay keeps stamp")
			await tap(location(TARGETS.point(i,1)))
			await click("back")
			await pause(14)
			if i!=2:
				await click("next")
				await pause(16)
		await click("sound")
		app.queue_free()
		await pause(8)
		create()
		await pause(4)
		check(app.found==[2,2,2] and app.deck==2,"Restored partial cards")
		check(app.stamps==7 and app.secrets==7 and app.sound.muted,"Restored awards and sound")
	app.sound.toggle(true)
	# Even with --fixed-fps the audio mixer releases stopped voices on its own clock.
	if DisplayServer.get_name()=="headless": OS.delay_msec(220)
	await pause(9)
	app.queue_free()
	await pause(3)
	if FileAccess.file_exists(scratch):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch))
	print("Postcards regression · failures = ",errors)
	quit(0 if errors==0 else 1)
