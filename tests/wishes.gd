extends SceneTree
## Hover the same viewport targets as real clicks, including disjoint contours.
var f=preload("res://tests/route_base.gd").new()
var g
var balloon

func _initialize():
	call_deferred("_run")

func move(x:float,y:float):
	var motion=InputEventMouseMotion.new()
	motion.position=Vector2(x,y)
	motion.global_position=motion.position
	root.push_input(motion,true)

func hover(x:float,y:float,expected:Array):
	move(x,y)
	await create_timer(.55).timeout
	var shown=balloon.icons if balloon.is_visible_in_tree() else []
	f.require(shown==expected and balloon.visible!=expected.is_empty(),
		"G • %s at %s expects %s, saw %s" % [g.detail,Vector2(x,y),expected,shown])

	if shown:
		f.require(g.FULL.encloses(balloon.get_rect()),"G • whole bubble in frame")
		for c in balloon.get_children():
			if c.visible and c.mouse_filter!=Control.MOUSE_FILTER_IGNORE:
				f.require(false,"G • artwork intercepted input")

func _square():
	move(921,560)
	await create_timer(.1).timeout
	f.require(not balloon.visible,"G • no flicker in passing")
	await hover(921,560,["popcorn"])
	await f.tap(921,560)
	f.require(g.detail=="window","G • click passes through hover feedback")
	await hover(750,430,["popcorn"])
	await hover(1100,202,["popcorn"])
	await hover(1588,74,[])
	await f.tap(1588,74)
	await hover(1465,306,["coupon"])
	await f.tap(1465,306)
	await hover(528,364,["coupon"])
	await f.tap(1588,74)
	await hover(1547,779,["star_key"])
	await hover(75,100,[])
	await hover(804,656,[])
	await f.tap(1600,878)
	await create_timer(.3).timeout
	var p=f.at(921,560)
	f.require(g.world.scale.x>1.,"G • zoomed square")
	await hover(p.x,p.y,["popcorn"])
	await f.tap(1428,878)
	await create_timer(.3).timeout

func _projector():
	await hover(1261,215,["bulb","crank"])
	await hover(1343,300,["bulb","crank"])
	await f.tap(1261,215)
	await hover(744,400,["bulb"])
	await hover(1076,371,["crank"])
	await f.tap(1588,74)
	g.inventory=["bulb"]
	g.refresh()
	await f.select("bulb")
	await hover(921,560,["popcorn"])
	f.require(g.sel=="bulb","G • unrelated hint keeps the held item")
	await hover(1261,215,["bulb","crank"])
	await f.tap(1261,215)
	f.require(g.state.get("lit",false),"G • install while hovering")
	await f.tap(1588,74)
	await hover(1261,215,["crank"])
	g.state.lit=false
	g.state.wound=true
	g.refresh()
	await hover(1261,215,["bulb"])

func _progress():
	await hover(300,730,["bubble_cat"])
	g.state.cups_cat=true
	g.refresh()
	await hover(300,730,["bubble_rabbit"])
	g.state.cups=true
	g.state.trade=true
	g.state.encore=true
	g.refresh()
	await hover(300,730,[])
	await hover(921,560,[])
	await hover(1547,779,[])

func _episodes():
	g.start("G",true)
	await hover(112,681,["ice","cherries","dog"])
	g.state.stamps=["dog","ice"]
	await hover(112,681,["cherries"])
	await hover(508,153,["bell","bell"])
	await hover(1158,591,["kittens"])
	await hover(973,326,["listen"])
	await hover(831,808,["bone"])
	await f.tap(381,367)
	await hover(1050,590,["drop","drop","drop"])
	await f.tap(760,560)
	await hover(1050,590,["drop","drop"])
	await f.tap(1588,74)
	await f.tap(1131,741)
	await hover(943,370,["swatch0"])
	await hover(1230,389,["swatch1"])
	await f.tap(1588,74)
	g.state.running=true
	g.refresh()
	await hover(1382,510,["cue_lenses"])
	g.state.glass=true
	await hover(1382,510,[])
	await hover(1128,537,["cue_town"])
	await hover(1209,720,["cue_painting"])
	await hover(832,141,["signal","coffee","palette"])
	g.state.coffee=true
	await hover(832,141,["signal","palette"])
	g.state.spyglass=true
	g.state.painter=true
	await hover(832,141,["spotlight"])
	g.phase="done"
	g.refresh()
	await hover(832,141,[])
	await hover(1158,591,["stars"])
	g.start("B",true)
	await hover(921,560,[])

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
	balloon=g.get_node("Pointer/Wishes")
	g.start("G",true)
	await create_timer(.3).timeout
	f.require(balloon.mouse_filter==Control.MOUSE_FILTER_IGNORE,"G • passive balloon")
	await _square()
	await _projector()
	await _progress()
	await _episodes()
	for voice in g.voices: voice.stop()
	# The audio thread releases the last sample in real time.
	for step in 6:
		OS.delay_msec(20)
		await process_frame
	g.queue_free()
	await process_frame
	await process_frame
	print("COMPLETE rooftop wishes")
	quit()
