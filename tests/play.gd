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
	if FileAccess.file_exists("user://room.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://room.cfg"))
	await load_game()
	check(game.screen=="room" and game._items().is_empty(),"no title or items")
	check(game.ui.find_children("*","Label",true,false).is_empty(),"no overlay text")
	var key=InputEventKey.new()
	key.keycode=KEY_H
	key.pressed=true
	root.push_input(key,true)
	await wait_for()
	check(game.screen=="room","H inactive")
	await shot("01-room")
	await tap(75,71)
	await tap(692,468)
	check(not game.story.sound,"muted")
	await tap(692,468)
	await tap(1588,74)
	await tap(1450,430)
	check(not game.p.opened,"locked door")
	await tap(975,655,.25)
	await tap(907,570,.83)
	check(game.p.paper and not game.expanded and not game.selected,"pickup stays in closed bag")
	await tap(900,556)
	await shot("02-book")
	await tap(1588,74)
	await tap(1575,483,1.03)
	check(game.p.dropped and not game.p.key and game.floor_key.visible,"key falls")
	await shot("03-drop")
	await reload()
	check(game.floor_key.visible and game.p.paper,"save preserves dropped key")
	await tap(1555,830,.9)
	check(game.p.key,"pick up key")
	await tap(975,656,.26)
	check(not game.p.unlocked,"owning key does not open drawer")
	await tap(86,845)
	await tap(255,837)
	await shot("04-bag")
	await tap(255,715)
	await shot("05-key")
	await tap(1588,74)
	await tap(1055,560,.31)
	check(game.selected=="key" and not game.p.unlocked,"wrong target retains key")
	await tap(86,845)
	check(game.selected=="key" and not game.expanded,"held while collapsed")
	await tap(975,656,1.35)
	check(game.p.unlocked and game.p.drawer and not "key" in game._items(),"unlock consumes key")
	await tap(975,656,.95)
	check(game.screen=="page" and game.p.letter and not game.p.joined,"pieces remain separate")
	await shot("06-note")
	await tap(1588,74)
	await tap(86,845)
	await tap(421,837)
	await shot("07-parts")
	await tap(255,837,.76)
	check(game.screen=="inspect" and game.p.joined and game.selected=="ticket","combine stub first")
	await shot("08-ticket")
	await tap(832,828,.37)
	await shot("09-back")
	await tap(1588,74)
	await tap(1275,305)
	await tap(830,435,.32)
	check(not game.p.inserted,"unexposed ticket refused")
	await tap(1588,74)
	await tap(524,402,.63)
	await tap(240,206,.63)
	check(game.screen=="align","offer ticket to window")
	await shot("10-day")
	await tap(524,283,1.24)
	check(not game.p.read,"light prevents exposure")
	await tap(1588,74,.58)
	await tap(991,438,.54)
	check(game.p.curtain and game.p.dark,"light and curtains")
	await shot("11-night")
	await tap(86,845)
	await tap(255,837)
	await tap(240,206,.66)
	await shot("12-drag")
	await mouse(865,606,true)
	await motion(794,250)
	await mouse(794,250,false)
	await wait_for(1.65)
	check(game.p.read and game.screen=="revealed","drag moon registration")
	await shot("13-route")
	await tap(1588,74,.58)
	await tap(1280,300)
	await tap(830,435,.32)
	check(not game.p.inserted,"no automatic insertion")
	await tap(86,845)
	await tap(255,837)
	await shot("14-insert")
	await tap(830,435,.92)
	check(game.p.inserted and not "ticket" in game._items(),"manual slot consumes ticket")
	await reload()
	await tap(1280,300)
	await tap(830,435)
	check(game.screen=="inspect","review inserted ticket")
	await tap(1588,74)
	await tap(696,580)
	await tap(1176,423)
	check(game.code.is_empty(),"undo machine key")
	for i in 4: await tap(696,580)
	await wait_for(.82)
	check(not game.p.accepted and game.code.is_empty(),"reject incorrect route")
	await tap(695,722)
	await tap(967,722)
	await shot("15-code")
	await tap(831,580)
	await tap(831,722,1.5)
	check(game.p.accepted and not game.p.opened,"validator accepted, door stays closed")
	await tap(1452,441,1.25)
	check(game.p.opened and not game.p.photo,"manual door, suitcase optional")
	await shot("16-open")
	await tap(1290,441,2.0)
	check(game.screen=="ending" and game.p.finished,"exit without optional item")
	await shot("17-end")
	await tap(766,831)
	for target in [[1051,560,"18-cup"],[845,310,"19-frame"],[645,551,"20-pillow"]]:
		await tap(target[0],target[1],.61)
		check(game.screen=="detail",target[2])
		await shot(target[2])
		await tap(1588,74)
	await tap(824,140)
	await wait_for(.25)
	await shot("21-case")
	for j in 3:
		for k in [6,2,4][j]:
			await tap(662+168*j,537,.20)
	await wait_for(.75)
	check(game.p.photo and game.screen=="inspect","suitcase")
	await shot("22-photo")
	await tap(1588,74)
	await tap(1290,441,2.1)
	check(game.screen=="ending" and game.p.finished and game.p.photo,"optional ending")
	await shot("23-end")
	await reload()
	check(game.screen=="ending" and game.p.photo,"end restored")
	await tap(898,831)
	await tap(916,544,.32)
	check(game.screen=="room" and not game.p.finished and game._items().is_empty() and not game.p.dropped and game.p.layout==1,"replay")
	await shot("24-reset")
	# Reverse discovery and combination order on a clean replay.
	await tap(1575,482,1.0)
	await tap(1555,830,.85)
	await tap(86,845)
	await tap(255,837)
	await tap(255,837)
	check(game.selected=="","deselect item")
	await tap(255,837)
	await tap(975,656,1.37)
	await tap(975,656,.9)
	await tap(1588,74)
	await tap(907,570,.87)
	check(game._items()==["paper","stub","note"],"reverse discovery")
	await tap(86,845)
	await tap(255,837)
	await tap(421,837,.73)
	check(game.screen=="inspect" and game.p.joined,"combine paper first")
	await tap(1588,74)
	await tap(991,438,.48)
	await tap(240,206,.68)
	await tap(240,206,.71)
	await tap(524,283,1.65)
	check(game.p.read and game.screen=="revealed","tap moon alternative")
	await reload()
	check(game.p.read and game._items()==["ticket","note"],"joined ticket restored")
	game.queue_free()
	await process_frame
	OS.delay_msec(160)
	await wait_for(.18)
	print("COMPLETE ",failures)
	quit(failures)

func reload():
	game.queue_free()
	await process_frame
	await load_game()
