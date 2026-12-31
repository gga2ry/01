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
	if game.slot:
		await panel.tap(75,71)
		await panel.tap(622,468)
	panel.require(game.slot=="","Picker accessible")

func _select(slot:String):
	var linked = slot.length()>1
	if game.paired!=linked:
		await panel.tap(186 if linked else 350,80)
		await create_timer(.22).timeout
	var button = game.page.find_child(slot,true,false)
	var p = button.get_global_rect().get_center()
	await panel.tap(roundi(p.x),roundi(p.y))
	await create_timer(.28).timeout
	panel.require(game.slot==slot,"Opened "+slot)

func _run():
	var args = OS.get_cmdline_user_args()
	if not "--test-save" in args or not "stages-test" in OS.get_user_data_dir():
		printerr("Refusing to touch user saves. Use XDG_DATA_HOME ending with stages-test and pass -- --test-save.")
		quit(2)
		return
	for path in ["user://room.cfg","user://stages.cfg"]:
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
	panel.require(game.paired and game.slot=="","Default scene shows all three linked pairs")
	await panel.shot("gallery")
	await _select("AB")
	await panel.tap(75,71)
	await panel.tap(762,468)
	panel.require(not game.preferences.sound,"mute")
	await panel.tap(1588,74)
	await panel.move_room()
	await panel.tap(162,680)
	await panel.select("coin")
	panel.require(not game.expanded and game.sel=="coin","Selection folds the bag")
	panel.require(game.pocket.find_child("BagCount",true,false).text=="1","Count replaces notification dot")
	await panel.tap(320,844)
	panel.require(game.sel=="coin" and not game.detail,"Empty floor keeps the item selected")
	await panel.tap(86,845)
	await panel.tap(249,717)
	panel.require(game.overlay=="inspect","Inventory magnifier")
	await _load()
	await _select("AB")
	panel.require(not game.preferences.sound and game.room=="B" and game.has_item("coin"),"Reload partner, sound and bag")
	await _picker()
	await _select("A")
	panel.require(not game.inventory,"No coin leaked to A")
	await _picker()
	await panel.shot("singles")
	await _select("AB")
	await panel.tap(75,71)
	await panel.tap(1042,468)
	await panel.tap(748,558)
	panel.require(game.has_item("coin"),"Rejected restart keeps inventory")
	await panel.tap(75,71)
	await panel.tap(1042,468)
	await panel.tap(916,558)
	panel.require(not game.inventory and game.room=="A","Pair reset")
	await _picker()
	var cases = {"A":coast.solo_a,"B":coast.solo_b,"C":paper.solo_c,"D":paper.solo_d,"E":felt.solo_e,"F":felt.solo_f,
		"AB":coast.both_ab,"CD":paper.both_cd,"EF":felt.both_ef}
	for id in cases:
		await _select(id)
		await panel.shot("start-"+id)
		await cases[id].call()
		panel.require(game.phase=="done",id+" complete")
		await panel.shot("end-"+id)
		await panel.tap(763,833)
		await create_timer(.20).timeout
		panel.require(not game.slot,"Back from "+id)
	await _select("ABCDEF")
	for id in game.DUOS:
		panel.require(game.room==id[0],"Arrived in "+id)
		if id=="CD":
			panel.require(game.inventory==["pass"],"The striped towel contains a theatre ticket")
			await panel.tap(640,402)
			await panel.select("pass")
			await panel.tap(635,582)
			panel.require(not game.inventory and not game.detail,"Admit the fox")
		elif id=="EF":
			panel.require(game.inventory==["spool"] and game.state.thread,"Thread carries over from the print")
		await cases[id].call()
		if id=="EF": break
		panel.require(game.phase=="passage","Reached interlude "+id)
		await panel.shot("after-"+id)
		await _load()
		await _select("ABCDEF")
		panel.require(game.phase=="passage","Resumed interlude "+id)
		await panel.tap(822,445)
	panel.require(game.phase=="done","All six rooms, continuous")
	await _load()
	await _select("ABCDEF")
	panel.require(game.phase=="done","Reopen ending")
	await panel.tap(901,833)
	await panel.tap(916,558)
	panel.require(game.room=="A" and not game.inventory,"Reset complete run")
	await _picker()
	for id in cases:
		panel.require(game.journal.get_value(id,"progress").phase=="done","Other slots preserved "+id)
	game.queue_free()
	await process_frame
	print("COMPLETE all routes")
	quit()
