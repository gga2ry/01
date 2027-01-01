extends SceneTree
## Six independent episodes and the photograph, via real viewport input.
var f=preload("res://tests/route_base.gd").new()
var g

func _initialize():
	call_deferred("_run")

func tap(x:int,y:int,pause:=.35):
	await f.tap(x,y)
	if pause: await create_timer(pause).timeout

func check(id:String):
	f.require(g.detail==id,"G • open "+id)

func done(id:String):
	f.require(g.state.get(id,false),"G • finish "+id)

func sheet():
	await tap(76,73,.61)
	check("shorts")

func garden():
	await tap(382,367,.8)
	check("garden")
	await tap(430,490,1.)
	await tap(760,560,.48)
	await tap(760,560,.48)
	await tap(1340,560,4.92)
	for x in [1340,760,1050]: await tap(x,560,.52)
	await tap(1340,560,2.3)
	done("garden")
	await sheet()

func cups():
	await tap(832,240,.6)
	check("cups")
	await tap(474,568,.4)
	for x in [692,832,972]: await tap(x,740,.24)
	f.require(not g.state.get("cups",false),"G • mixed ears do not count")
	await tap(1218,610,.45)
	for x in [692,832,832,692,972,972]: await tap(x,740,.27)
	done("cups")
	await tap(650,245,.6)
	await sheet()

func toast():
	await tap(1144,240,.65)
	check("toast")
	await tap(930,305)
	done("toast_sniff")
	await tap(634,675)
	await tap(969,675)
	await tap(1310,685)
	done("toast_open")
	await tap(1310,710)
	f.require(not g.state.get("toast",false),"G • still hot")
	await tap(370,236)
	done("toast_cool")
	await tap(1310,710,.68)
	done("toast")
	await sheet()

func bell():
	await tap(520,556,.65)
	check("clocktower")
	await tap(832,640,.72)
	f.require(not g.state.get("clocktower",false),"G • no resonance")
	await tap(434,348,.43)
	await tap(1230,348,.43)
	await tap(832,640,2.04)
	done("clocktower")
	await tap(832,312,1.3)
	await sheet()

func kittens():
	await tap(832,556,1.)
	check("kittens")
	for i in 3:
		f.require(g.canvas.has_node("Clue"+str(i)), "G • working landmark "+str(i))
	await tap(832,264,1.46)
	await tap(1588,74,.56)
	await tap(278,132,1.71)
	done("kit_0")
	await tap(1429,78,1.71)
	done("kit_1")
	await tap(1380,705,3.19)
	done("kittens")
	await tap(181,71,.48)
	check("shorts")
	await tap(832,795,.53)
	check("shorts")
	await tap(1588,74,.42)

func audience():
	await tap(970,326,.85)
	check("audience")
	await tap(281,514,1.2)
	f.require(not g.state.get("noises",0),"G • no penalty for trying a sound")
	await tap(633,87,.7)
	for x in [567,1118,281,1366,845]: await tap(x,514,.57)
	done("audience")
	await sheet()
	f.require(g.puzzle.street.ready(),"G • all six negatives")

func rub(a:Vector2,b:Vector2):
	const STEPS=29
	for i in STEPS+2:
		var ev
		if i==0 or i==STEPS+1:
			ev=InputEventMouseButton.new()
			ev.button_index=MOUSE_BUTTON_LEFT
			ev.pressed=i==0
		else:
			ev=InputEventMouseMotion.new()
			ev.button_mask=MOUSE_BUTTON_MASK_LEFT
			ev.relative=(b-a)/STEPS
		ev.position=a.lerp(b,minf(1.,float(i)/STEPS))
		ev.global_position=ev.position
		root.push_input(ev,true)
		await process_frame
	await f.settle()
	await create_timer(.48).timeout

func picture():
	await tap(832,795,1.)
	check("party")
	await rub(Vector2(153,220),Vector2(1510,220))
	f.require(g.state.has("party_mask") and not g.state.has("party"),"G • partial print")
	if DisplayServer.get_name()=="headless":
		var progress=g.state.party_mask.duplicate()
		await tap(1588,74)
		await tap(75,100)
		await tap(622,468)
		f.require(not g.room and g.journal.load(g.SAVE)==OK,"G • read partial print from disk")
		await tap(232,270)
		await tap(181,71)
		await tap(832,795)
		check("party")
		f.require(g.state.party_mask==progress,"G • same exposure after reopening")
	await rub(Vector2(1510,510),Vector2(153,510))
	done("party")
	f.require(not g.state.has("party_mask"),"G • exposure plate retired")
	await tap(240,454,1.47)
	await tap(614,561,1.47)
	await tap(1370,754,2.55)
	await tap(1140,268,1.)
	f.require(g.page.has_node("Aside"),"G • slate starts a retake")
	await create_timer(5.72).timeout
	f.require(g.phase=="play" and g.inventory.is_empty(),"G • no screening prerequisites or rewards consumed")
	f.require(g.journal.load(g.SAVE)==OK and g.journal.get_value("G","progress").state==g.state,"G • all episodes saved")

func _run():
	var args=OS.get_cmdline_user_args()
	if not args or args[0]!="--test-save" or not OS.get_environment("XDG_DATA_HOME").trim_suffix("/").ends_with("cinema-test") or not "cinema-test" in OS.get_user_data_dir():
		printerr("Use an isolated XDG_DATA_HOME ending in cinema-test and -- --test-save.")
		quit(2)
		return
	g=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	f.game=g
	f.tree=self
	g.start("G",true)
	await create_timer(1.).timeout
	await tap(98,41,.52)
	f.require(not g.overlay and g.page.has_node("Aside"),"G • gull clear of menu")
	await create_timer(1.04).timeout
	await tap(194,553,1.5)
	done("lamp_on")
	await tap(1343,300,1.5)
	await tap(462,827,1.5)
	await garden()
	await cups()
	await toast()
	await bell()
	await kittens()
	await audience()
	await picture()
	for voice in g.voices: voice.stop()
	for step in 6:
		OS.delay_msec(20)
		await process_frame
	g.queue_free()
	await process_frame
	await process_frame
	print("COMPLETE six rooftop shorts and cast print")
	quit()
