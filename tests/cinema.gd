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
	await f.scene(921,560)
	await f.shot("G-01a-wait")
	await _close()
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
	f.require(g.page.has_node("Aside"),"G • neighbour reacts to the wrong item")
	await f.scene(1465,306)
	f.require(g.detail=="cart" and not g.has_item("coupon"),"G • exchange at the cart")
	f.require(not g.state.get("popped",false),"G • coupon opens the kettle")
	await f.shot("G-04-kettle")
	await f.tap(617,523)
	f.require(g.state.get("pop_heat")==0,"G • a cold kettle cannot pop a batch")
	for x in [458,458]: await f.tap(x,523)
	await _close()
	await _revisit()
	await f.scene(1465,306)
	f.require(g.state.get("pop_batch")==1 and g.state.get("pop_heat")==10,"G • kettle retains its heat")
	for x in [617,617,458]: await f.tap(x,523)
	f.require(g.state.get("popped",false),"G • pop three batches")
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
	await f.scene(1343,300) # The projectionist accepts parts, too.
	f.require(g.detail=="machine" and not g.has_item("crank"),"G • crank mounted")
	await f.shot("G-08-projector")
	await f.tap(1076,371)
	f.require(not g.detail and g.state.get("running",false) and g.phase=="play",
		"G • night falls with a faded film")
	await f.shot("G-09-night")

func _restore_print():
	await f.scene(819,137)
	f.require(g.detail=="film" and not g.state.has("footlights"),"G • a faded print needs the three dyes")
	await f.shot("G-10-film")
	await f.tap(531,824)
	await f.tap(1128,829)
	f.require(g.detail=="spyglass" and not g.state.get("single_eye",false),"G • the uncovered eye sees double")
	await f.tap(768,164)
	f.require(g.state.get("single_eye",false),"G • eye patch removes the reflected lighthouse")
	await f.shot("G-10a-signals")
	for i in 5: await f.tap(524,825)
	f.require(not g.state.get("spyglass",false),"G • incorrect flashes replay the call")
	await f.tap(380,827)
	for bit in [0,1,1,0,1]: await f.tap(524+617*bit,825)
	f.require(g.state.get("spyglass",false),"G • lamp reply recovers blue")
	await f.tap(1030,870)
	f.require(g.detail=="film","G • film shortcut")
	await f.shot("G-10b-blue")
	await f.tap(829,828)
	await f.tap(726,504)
	await f.shot("G-10c-pour")
	for i in [0,1,1,2]: await f.tap(416+411*i,568)
	f.require(g.state.get("measures")==[3,2,3],"G • coffee volumes conserved")
	await _close()
	await _revisit()
	await f.scene(665,675)
	f.require(g.state.get("measures")==[3,2,3],"G • pours survive leaving the square")
	await f.tap(1398,203)
	f.require(not g.state.has("measures"),"G • refill the large pitcher")
	for i in [0,1,1,2,2,0,1,2,0,1,1,2,2,0]: await f.tap(416+411*i,568)
	f.require(g.state.get("coffee",false) and g.state.get("measures")==[4,4,0],"G • split the coffee, recover red")
	await f.tap(1030,870)
	await f.tap(1107,820)
	await f.tap(549,575)
	await f.tap(944,383)
	f.require(g.detail=="painter" and not g.state.get("painter_marks",0),"G • red alone does not paint the pear")
	await f.tap(542,675)
	for p in [Vector2(419,685),Vector2(665,685),Vector2(944,383)]: await f.tap(p.x,p.y)
	f.require(g.state.get("painter_marks")==1,"G • green pear")
	await f.shot("G-10d-easel")
	await _close()
	await _revisit()
	await f.scene(1131,741)
	for p in [Vector2(549,575),Vector2(665,685),Vector2(1231,378),Vector2(549,575),Vector2(419,685),Vector2(1063,611)]:
		await f.tap(p.x,p.y)
	f.require(g.state.get("painter_marks")==7 and g.state.get("painter",false),"G • grapes and cheese restore the third dye")
	await f.shot("G-10e-paint")
	await f.tap(1030,870)

func _screening():
	await _restore_print()
	f.require(g.detail=="film" and g.phase=="play","G • complete print, lamps still dim")
	await f.shot("G-10f-lamps")
	await f.tap(592,792)
	f.require(g.state.get("footlights")==9,"G • one lamp control changes its two neighbours")
	await f.tap(1524,804)
	for x in [338,844,1089]: await f.tap(x,804)
	await preload("res://tests/production.gd").new(f).play(_revisit)
	f.require(g.phase=="done" and not g.detail and g.state.get("footlights")==31
		and not g.state.get("encore",false),"G • completed screening keeps town interactive")
	var notice=g.page.get_node_or_null("CinemaNotice")
	f.require(notice!=null and notice.is_visible_in_tree() and notice.modulate.a>.9
		and notice.get_node("Caption").text=="상영이 끝났습니다"
		and g.pointer_at(Vector2(933,869))=="action","G • completion caption allows map input")
	await f.shot("G-11-screening")
	await f.scene(1158,591)
	f.require(not g.page.has_node("CinemaNotice"),"G • the next close-up clears the caption")
	f.require(not g.has_item("star_key") and not g.state.get("dream",false),"G • no key until the cat's wish comes true")
	await f.tap(781,219)
	await create_timer(.53).timeout
	f.require(not g.detail and g.world.scale.x==2.,"G • the fish points to the fountain")
	await f.scene(455,830)
	f.require(g.detail=="fountain","G • discover the night fountain")
	await f.shot("G-11a-wish")
	var stars=[Vector2(660,466),Vector2(674,339),Vector2(785,212),Vector2(819,331),
		Vector2(1000,248),Vector2(1246,186),Vector2(1176,329),Vector2(1042,432),
		Vector2(878,520),Vector2(746,539),Vector2(969,364)]
	for i in [0,5]: await f.tap(stars[i].x,stars[i].y)
	f.require(g.state.get("dream_path")==[0],"G • cannot jump between unconnected stars")
	await f.tap(1445,803)
	for i in [0,1,2,3,0,9,8]: await f.tap(stars[i].x,stars[i].y)
	await f.tap(1330,803)
	f.require(g.state.get("dream_path")==[0,1,2,3,0,9],"G • undo one segment")
	await _close()
	await _revisit()
	await f.scene(455,830)
	for i in [8,7,6,5,4,3,10,6]: await f.tap(stars[i].x,stars[i].y)
	f.require(g.state.get("dream",false),"G • flight in one stroke")
	await create_timer(.94).timeout
	await f.shot("G-11b-flight")
	await _close()
	await f.scene(1158,591)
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

func _earlier_editions():
	# Only the isolated test journal receives fixtures from the old release.
	g.journal.set_value("G","progress",{"phase":"play","state":{"paid":true,"trade":true,
		"running":true,"sequence":[2,4,3,0,1]}})
	g.start("G")
	f.require(g.state.popped and not g.state.has("sequence") and not g.state.has("dream"),
		"G • existing projection goes straight to color recovery")
	await f.scene(819,137)
	f.require(g.detail=="film" and g.phase=="play","G • old incomplete print remains playable")
	g.journal.set_value("G","progress",{"phase":"done","state":{"paid":true,"trade":true,
		"running":true,"sequence":[0,1,2,3,4]}})
	g.start("G")
	f.require(g.state.footlights==31 and g.state.dream and g.phase=="done",
		"G • preserve earlier completion and pending postcard reward")
	await f.scene(1158,591)
	await f.tap(786,610)
	f.require(g.has_item("star_key"),"G • old completion still offers a key")
	g.start("G",true)
	f.require(g.phase=="play" and not g.inventory and not g.state.has("dream")
		and not g.state.has("footlights") and not g.state.has("paid"),"G • restart includes the new puzzles")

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
	await f.tap(1581,76)
	await f.tap(979,196)
	await f.tap(324,464)
	f.require(g.detail=="production" and g.puzzle.cut.tab==0,"G • night scene points to the projector in daylight")
	await f.tap(1294,196)
	await f.tap(324,464)
	f.require(g.detail=="production" and g.puzzle.cut.tab==1,"G • a missing recorder leads back to the hat")
	await _close()
	await _neighbours()
	await _projector()
	await _screening()
	await _earlier_editions()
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
