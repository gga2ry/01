extends SceneTree
const Test = preload("res://tests/route_base.gd")
const Coast = preload("res://tests/laundry.gd")
const Paper = preload("res://tests/paper.gd")
const Felt = preload("res://tests/felt.gd")
var panel = Test.new()
var game
var suite = []

func _initialize():
	call_deferred("_run")

func _load():
	if is_instance_valid(game):
		game.queue_free()
		await process_frame
	var start = ProjectSettings.get_setting("application/run/main_scene")
	game = load(start).instantiate()
	root.add_child(game)
	for flow in suite:
		flow.game = game
		flow.tree = self
		flow.output = panel.output
	await create_timer(.25).timeout

func _picker():
	await panel.tap(75,71)
	await panel.tap(622,468)
	await create_timer(.22).timeout
	panel.require(not game.room and not game.cursor_item(),"Back to gallery without a held prop")

func _select(id:String):
	var button = game.page.find_child(id,true,false)
	var p = button.get_global_rect().get_center()
	await panel.tap(roundi(p.x),roundi(p.y))
	await create_timer(.28).timeout
	panel.require(game.room==id,"Opened "+id)

func _check_art():
	var count=0
	for room in game.ROOMS:
		for id in game.Items.RECTS[room]:
			var sheet=game.texture(game.Items.sheet(room,id))
			var bounds=Rect2(Vector2.ZERO,sheet.get_size())
			var a=AtlasTexture.new()
			a.atlas=sheet
			a.region=game.Items.RECTS[room][id]
			var mask=game.Items.mask_for(room,id,a)
			var size=mask.get_size()
			var clear=true
			for p in [Vector2i.ZERO,Vector2i(size.x-1,0),Vector2i(0,size.y-1),size-Vector2i.ONE]:
				clear=clear and not mask.get_bitv(p)
			panel.require(bounds.encloses(a.region) and Vector2(size)==a.region.size and clear and mask.get_true_bit_count()>0,
				room+" cutout "+id)
			count+=1
	panel.require(count==27,"All 27 room-specific cutouts")

func _check_save():
	await _select("B")
	await panel.tap(75,71)
	await panel.tap(762,468)
	panel.require(not game.preferences.sound,"Mute")
	await panel.tap(1588,74)
	await panel.scene(965,477)
	await panel.select("spray")
	panel.require(not game.expanded and game.sel=="spray","Selection folds the bag")
	panel.require(game.pocket.find_child("BagCount",true,false).text=="1","Count replaces notification dot")
	await panel.tap(320,844)
	panel.require(game.sel=="spray" and not game.detail,"Empty floor keeps the item selected")
	await panel.tap(86,845)
	await panel.tap(249,717)
	panel.require(game.overlay=="inspect","Inventory magnifier")
	await panel.shot("B-spray")
	await _load()
	await _select("B")
	panel.require(not game.preferences.sound and game.inventory==["spray"],"Reload sound and bag")
	await _picker()
	await _select("A")
	panel.require(not game.inventory,"No item leakage")
	await _picker()
	await _select("B")
	await panel.tap(75,71)
	await panel.tap(1042,468)
	await panel.tap(748,558)
	panel.require(game.has_item("spray"),"Rejected restart keeps inventory")
	await panel.tap(75,71)
	await panel.tap(1042,468)
	await panel.tap(916,558)
	panel.require(not game.inventory and game.room=="B","Restart clears current room")
	await create_timer(.26).timeout
	await _picker()

func _run():
	var args = OS.get_cmdline_user_args()
	if not "--test-save" in args or not "stages-test" in OS.get_user_data_dir():
		printerr("Refusing to touch user saves. Use XDG_DATA_HOME ending with stages-test and pass -- --test-save.")
		quit(2)
		return
	for path in ["user://room.cfg","user://rooms.cfg"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if args.size()>1:
		panel.output = args[1]
		DirAccess.make_dir_recursive_absolute(panel.output)
	var coast = Coast.new()
	var paper = Paper.new()
	var felt = Felt.new()
	suite = [panel,coast,paper,felt]
	await _load()
	panel.require(game.page.find_children("*","Button",true,false).size()==8 and game.page.has_node("Cabin") and game.page.has_node("G"),"Seven rooms and cabin")
	game.start("AB")
	game.start("ABCDEF")
	panel.require(not game.room,"Retired routes cannot start")
	await panel.shot("gallery")
	_check_art()
	await _check_save()
	await felt.tray_compatibility()
	await _picker()
	var cases = {"A":coast.solo_a,"B":coast.solo_b,"C":paper.solo_c,"D":paper.solo_d,"E":felt.solo_e,"F":felt.solo_f}
	for id in cases:
		var test=cases[id].get_object()
		test.frames_seen.clear()
		test.lights_seen.clear()
		await _select(id)
		await panel.shot("start-"+id)
		await cases[id].call()
		panel.require(game.phase=="done" and not game.cursor_item(),id+" complete")
		panel.require(test.frames_seen.size()>=3 and test.lights_seen.size()>=3,
			"%s framing and lighting transitions (%d views / %d tints)" % [id,test.frames_seen.size(),test.lights_seen.size()])
		await panel.shot("end-"+id)
		await panel.tap(763,833)
		await create_timer(.20).timeout
		panel.require(not game.room,"Back from "+id)
	await _load()
	await panel.shot("gallery-clear")
	await _select("F")
	panel.require(game.phase=="done","Reopen ending")
	await panel.tap(901,833)
	await panel.tap(916,558)
	panel.require(game.room=="F" and game.phase=="play" and not game.inventory and not game.state,"Restart from ending")
	for id in ["A","B","C","D","E"]:
		panel.require(game.journal.get_value(id,"progress").phase=="done","Other slots preserved "+id)
	game.queue_free()
	await process_frame
	print("COMPLETE all six independent rooms")
	quit()
