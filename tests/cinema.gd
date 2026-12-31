extends SceneTree
## Run with XDG_DATA_HOME ending in cinema-test and -- --test-save [shots].
var f=preload("res://tests/route_base.gd").new()
var g

func _initialize():
	call_deferred("_run")

func _enter():
	await f.tap(232,270)
	await create_timer(.3).timeout
	f.require(g.room=="G" and not g.detail,"G • enter from gallery")

func _close():
	await f.tap(1588,74)
	f.require(not g.detail,"G • back to town")

func _revisit():
	var state=g.state.duplicate(true)
	var inventory=g.inventory.duplicate()
	var phase=g.phase
	await f.tap(75,71)
	await f.tap(622,468)
	await create_timer(.25).timeout
	f.require(not g.room and g.journal.load(g.SAVE)==OK,"G • read save from disk")
	await _enter()
	f.require(g.phase==phase and g.state==state and g.inventory==inventory and not g.sel,
		"G • resume "+phase+" with exact inventory and puzzle progress")

func _map_controls():
	await f.tap(1600,878)
	await create_timer(.25).timeout
	f.require(is_equal_approx(g.world.scale.x,1.5),"G • zoom controls")
	var p=f.at(665,675)
	var before=g.world.position
	for step in 3:
		var event
		if step==1:
			event=InputEventMouseMotion.new()
			event.button_mask=MOUSE_BUTTON_MASK_LEFT
		else:
			event=InputEventMouseButton.new()
			event.button_index=MOUSE_BUTTON_LEFT
			event.pressed=step==0
		event.position=p if step==0 else p+Vector2(45,0)
		event.global_position=event.position
		root.push_input(event,true)
		await process_frame
	await f.settle()
	f.require(g.world.position.is_equal_approx(before+Vector2(45,0)) and not g.detail,"G • drag across a clickable table")
	await f.scene(665,675)
	f.require(g.detail=="coffee","G • inspect the table after panning")
	await f.shot("G-cafe")
	await _close()
	f.require(g.world.position.is_equal_approx(before+Vector2(45,0)),"G • close-up keeps viewpoint")
	await f.tap(1428,878)
	await create_timer(.24).timeout
	f.require(g.world.position.is_zero_approx() and g.world.scale==Vector2.ONE,"G • fit whole town")
	await f.scene(179,176)
	f.require(g.detail=="spyglass","G • inspect the lighthouse through the spyglass")
	await f.shot("G-gull")
	await _close()
	await f.scene(1131,741)
	f.require(g.detail=="painter","G • inspect the painter")
	await f.shot("G-painter")
	await _close()

func _neighbours():
	await f.scene(112,681)
	f.require(g.detail=="album" and not g.inventory,"G • lemon shows the album")
	await f.shot("G-02-album")
	for p in [Vector2(200,279),Vector2(657,841),Vector2(933,869)]:
		await _close()
		await f.scene(p.x,p.y)
		f.require(g.detail=="album" and not g.has_item("coupon"),"G • sighting "+str(p))
	await f.shot("G-03-coupon")
	await f.tap(832,700)
	f.require(not g.detail and g.has_item("coupon"),"G • collect the completed coupon")
	await f.select("coupon")
	await f.scene(921,560)
	f.require(not g.detail and g.sel=="coupon" and g.has_item("coupon"),"G • wrong target retains coupon")
	await f.scene(1465,306)
	f.require(g.detail=="cart" and not g.has_item("coupon"),"G • exchange at the cart")
	await f.shot("G-04-cart")
	await f.tap(1016,442)
	f.require(not g.detail and g.has_item("popcorn"),"G • collect popcorn")
	await f.select("popcorn")
	await f.scene(921,560)
	f.require(g.detail=="window" and g.inventory==["bulb"],"G • swap popcorn for a bulb")
	await f.shot("G-05-window")
	await _close()
	await _revisit()

func _projector():
	await f.scene(1261,215)
	f.require(g.detail=="machine","G • inspect projector")
	await f.select("bulb")
	await f.tap(744,400)
	f.require(g.state.get("lit",false) and not g.has_item("bulb")
		and not g.state.get("running",false),"G • power alone cannot run the projector")
	await _close()
	await f.scene(419,616)
	f.require(g.detail=="tin","G • the bicycle workshop")
	await f.shot("G-06-tin")
	for x in [821,821,821,975,1075]: await f.tap(x,464)
	f.require(g.state.get("rings")==[0,0,7] and not g.state.get("tin_open",false),
		"G • independent rings stay locked until all three align")
	await f.tap(1075,464)
	f.require(g.state.get("tin_open",false),"G • lid opens")
	await f.shot("G-07-crank")
	await f.tap(821,464)
	f.require(not g.detail and g.has_item("crank"),"G • collect crank")
	await f.select("crank")
	await f.scene(1261,215)
	f.require(g.detail=="machine" and not g.has_item("crank"),"G • crank mounted")
	await f.shot("G-08-projector")
	await f.tap(1076,371)
	f.require(not g.detail and g.state.get("running",false) and g.phase=="play",
		"G • night falls with the film still scrambled")
	await f.shot("G-09-night")

func _screening():
	await f.scene(819,137)
	f.require(g.detail=="film","G • inspect the strip")
	await f.shot("G-10-film")
	# [2,4,3,0,1] -> [0,4,3,2,1] -> [0,1,3,2,4] -> [0,1,2,3,4]
	for i in [0,3,1,4,2,3]:
		await f.tap(272+280*i,470)
	f.require(g.phase=="done" and not g.detail and g.state.get("sequence")==[0,1,2,3,4]
		and not g.state.get("encore",false),"G • completed screening keeps town interactive")
	var notice=g.page.get_node_or_null("CinemaNotice")
	f.require(notice!=null and notice.is_visible_in_tree() and notice.modulate.a>.9
		and notice.get_node("Caption").text=="상영이 끝났습니다"
		and g.pointer_at(Vector2(933,869))=="action","G • completion caption allows map input")
	await f.shot("G-11-screening")
	await f.scene(1158,591)
	f.require(not g.page.has_node("CinemaNotice"),"G • the next close-up clears the caption")
	await f.tap(786,610)
	f.require(not g.detail and g.has_item("star_key"),"G • find the cat's key after screening")
	await f.select("star_key")
	await f.scene(1547,779)
	f.require(g.detail=="encore" and g.state.get("encore",false) and not g.has_item("star_key"),
		"G • mailbox unlocks a bonus postcard")
	f.require(g.page.has_node("CinemaNotice"),"G • postcard arrival announced")
	await f.shot("G-12-encore")
	await _close()
	await _revisit()
	f.require(not g.page.has_node("CinemaNotice"),"G • completion notice does not replay on entry")
	await f.scene(1547,779)
	f.require(g.detail=="encore" and not g.page.has_node("CinemaNotice"),"G • postcard can be reread without a notice")
	await _close()

func _run():
	var args=OS.get_cmdline_user_args()
	if not args or args[0]!="--test-save" or not OS.get_environment("XDG_DATA_HOME").trim_suffix("/").ends_with("cinema-test") or not "cinema-test" in OS.get_user_data_dir():
		printerr("Use an isolated XDG_DATA_HOME ending in cinema-test and -- --test-save [shots].")
		quit(2)
		return
	for path in ["user://room.cfg","user://rooms.cfg"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if args.size()>1:
		f.output=args[1]
		DirAccess.make_dir_recursive_absolute(f.output)
	g=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	f.game=g
	f.tree=self
	await create_timer(.25).timeout
	await _enter()
	await f.shot("G-01-town")
	await _map_controls()
	await _neighbours()
	await _projector()
	await _screening()
	# The audio thread uses wall time even during accelerated tests.
	for voice in g.voices: voice.stop()
	for step in 6:
		OS.delay_msec(20)
		await process_frame
	g.queue_free()
	await process_frame
	await process_frame
	print("COMPLETE rooftop cinema and encore")
	quit()
