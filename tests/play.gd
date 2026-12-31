extends SceneTree
# Run with an isolated XDG_DATA_HOME and a --test-save flag. Never overwrite a player's file.
var game
var out=""
var failures=0

func _initialize():
	call_deferred("_run")

func wait_for(sec:=0.1):
	await create_timer(sec).timeout
	await process_frame

func check(ok:bool,msg):
	if not ok:
		printerr("FAIL ",msg,"  screen=",game.screen,"  state=",game.p)
		failures+=1
		quit(1)
	else:
		print("OK ",msg)

func shot(name:String):
	if out.is_empty():return
	await wait_for(.18)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+"/"+name+".png")

func motion(x:int,y:int):
	var e=InputEventMouseMotion.new()
	e.position=Vector2(x,y)
	e.global_position=e.position
	root.push_input(e,true)
	await process_frame

func mouse(x:int,y:int,down:bool):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=Vector2(x,y)
	e.global_position=e.position
	e.pressed=down
	root.push_input(e,true)
	await process_frame

func tap(x:int,y:int,delay:=.11):
	await motion(x,y)
	await mouse(x,y,true)
	await mouse(x,y,false)
	await wait_for(delay)

func load_game():
	var start_scene=ProjectSettings.get_setting("application/run/main_scene")
	if start_scene!="res://main.tscn":
		printerr("Wrong project startup scene: ",start_scene)
		quit(1)
		return
	game=load(start_scene).instantiate()
	root.add_child(game)
	await wait_for(.4)

func _run():
	if not "--test-save" in OS.get_cmdline_user_args() or not "night-test" in OS.get_user_data_dir():
		printerr("Use XDG_DATA_HOME ending with night-test and pass -- --test-save")
		quit(2)
		return
	if OS.get_cmdline_user_args().size()>1:
		out=OS.get_cmdline_user_args()[1]
		DirAccess.make_dir_recursive_absolute(out)
	if FileAccess.file_exists("user://night.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://night.cfg"))
	await load_game()
	await shot("01-title")
	await tap(375,654)
	check(game.screen=="brief","title")
	await shot("02-intro")
	await tap(812,833)
	await shot("03-room")
	await tap(1586,72)
	await tap(805,533)
	await shot("04-hint")
	await tap(811,688)
	await tap(1490,73)
	await tap(971,655)
	check(not game.p.drawer,"locked drawer")
	await shot("05-locked")
	await tap(1297,337)
	await tap(1061,580)
	check(not game.p.accepted and not game.p.inserted,"machine requires ticket")
	await shot("06-reader")
	await tap(1580,78)
	await tap(893,569,.82)
	await shot("07-paper")
	check(game.p.paper,"ticket")
	await tap(835,802)
	await tap(1568,502,.86)
	check(game.screen=="key","coat")
	await shot("08-key")
	await tap(840,794)
	await tap(964,660,1.05)
	await shot("09-drawer")
	await tap(973,655,.71)
	await shot("10-letter")
	check(game.p.letter,"envelope")
	await tap(832,848)
	await tap(1000,420,.62)
	await tap(51,420,.72)
	await shot("11-night")
	await tap(285,288,.8)
	check(game.screen=="align","window")
	await shot("12-align")
	await mouse(960,620,true)
	await motion(911,430)
	await motion(892,267)
	await mouse(890,266,false)
	await wait_for(1.4)
	check(game.p.read,"moon alignment via dragging")
	await shot("13-reveal")
	await tap(835,800,.46)
	await tap(1289,288)
	await shot("14-machine")
	await tap(1193,441,.92)
	check(game.p.inserted,"insert")
	await shot("15-stamps")
	for i in 4: await tap(1060,580)
	await wait_for(.67)
	check(not game.p.accepted and game.code.is_empty(),"reset on incorrect input")
	await shot("16-error")
	game.queue_free()
	await process_frame
	await load_game()
	await tap(375,654)
	check(game.p.read and game.p.inserted and game.p.drawer and game.p.dark,"resume")
	await tap(1297,337)
	await tap(1061,580)
	await tap(460,831)
	check(game.code.is_empty(),"undo punch")
	for at in [Vector2i(1060,720),Vector2i(1332,720),Vector2i(1193,582),Vector2i(1193,723)]:
		await tap(at.x,at.y)
	await wait_for(1.42)
	check(game.p.accepted,"stamp sequence")
	await shot("17-unlocked")
	await tap(1451,453,1.27)
	check(game.p.opened,"open door")
	await shot("18-door")
	await tap(1337,369,2.5)
	check(game.p.finished and game.screen=="ending","normal ending")
	await shot("19-arrival")
	await tap(1002,839)
	await shot("20-case")
	check(game.screen=="case" and not game.p.finished,"return for optional photo")
	await tap(1002,803,.38)
	check(not game.p.photo,"case rejects wrong number")
	await tap(610,802,.38)
	check(game.screen=="journal","combination clue")
	await tap(835,855)
	check(game.screen=="case","back to suitcase")
	await tap(1586,72)
	for at in [Vector2i(1055,550),Vector2i(829,296),Vector2i(480,757)]:
		await tap(at.x,at.y,.48)
		check(game.screen=="mark","find optional number")
		await tap(824,782)
	await tap(890,570,.4)
	await shot("21-journal")
	await tap(838,854)
	await tap(821,128)
	for i in 3:
		for k in [6,2,4][i]: await tap(568+258*i,438,.035)
	await shot("22-combo")
	await tap(1002,803,.63)
	check(game.p.photo,"photo")
	await shot("23-memory")
	await tap(835,859)
	await tap(1341,446,2.7)
	check(game.p.finished and game.p.photo,"secret ending")
	await shot("24-special")
	await tap(995,849)
	check(game.screen=="brief" and not game.p.accepted and not game.p.photo and game.p.layout==1,"restart")
	await tap(826,838)
	await tap(1560,429,.45)
	await tap(835,792)
	await tap(953,653,1.1)
	await tap(953,653,.53)
	await tap(835,849)
	check(game.p.letter and not game.p.paper,"letter first")
	await tap(900,559,.59)
	check(game.p.paper,"paper second")
	await tap(826,809)
	await tap(270,273,.55)
	await tap(979,417,.51)
	await tap(307,289,.61)
	await tap(523,283,1.46)
	check(game.p.read,"moon alignment by tapping")
	game.queue_free()
	await process_frame
	OS.delay_msec(160)
	await wait_for(.18)
	print("COMPLETE")
	quit(failures)
