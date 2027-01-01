extends "res://tests/cinema.gd"
## Recreate a half-solved evening, then test the visible subjects rather
## than relying on overlays at the corners of the old hit targets.

func _move(point:Vector2):
	var m=InputEventMouseMotion.new()
	m.position=point
	m.global_position=m.position
	root.push_input(m,true)
	await process_frame

func _still(label:String):
	await _move(Vector2(1618,911))
	await f.shot(label)

func _no_markers():
	for elem in g.page.find_children("*","TextureRect",true,false):
		if elem.texture and elem.visible:
			var file=elem.texture.resource_path
			if file.ends_with("/check.svg") or file.ends_with("/star.svg"):
				f.require(false,"Unexpected map badge "+file)

func _run():
	var args=OS.get_cmdline_user_args()
	if not "--test-save" in args or not OS.get_environment("XDG_DATA_HOME").trim_suffix("/").ends_with("cinema-test") or not "cinema-test" in OS.get_user_data_dir():
		quit(2)
		return
	if args.size()>1: f.output=args[1]
	g=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	f.game=g
	f.tree=self
	g.start("G",true)
	await create_timer(.35).timeout
	await _still("Day")
	g.state.running=true
	g.refresh()
	await _move(f.at(1382,510))
	await f.shot("Hint")
	_no_markers()
	g.state.merge({"lit":true,"wound":true,"trade":true,"paid":true,"popped":true,
		"stamps":["ice","cherries","dog"],"spyglass":true,"painter":true,"shadow":true,
		"reflection":true,"glass":true})
	g.refresh()
	await _still("Night")
	_no_markers()
	f.require(g.puzzle.cut.count(0)==3 and g.puzzle.cut.count(2)==3,"G • six tasks restored")
	g.puzzle.view.focus(Vector2(1370,503))
	await create_timer(.6).timeout
	await _still("Window")
	await f.scene(1384,508)
	f.require(g.detail=="glass","G • spectacles open the optical scene at two times zoom")
	await _close()
	g.puzzle.view.reset()
	await f.tap(1581,76)
	await _still("Board")
	await f.tap(991,196)
	await _still("NightBoard")
	await f.tap(361,196)
	_no_markers()
	await f.tap(1340,464)
	f.require(g.detail=="production" and g.puzzle.cut.tab==0,"G • unmet lighting prerequisite")
	await f.tap(832,464)
	f.require(g.detail=="coffee","G • only the unfinished dye")
	await f.tap(726,504)
	var coffee=g.puzzle.coffee
	f.require(coffee.source<0 and coffee.prompt.text=="따를 주전자","G • initial pouring prompt")
	await f.tap(827,568)
	f.require(coffee.source<0,"G • an empty jug cannot be selected as source")
	await f.tap(416,568)
	f.require(coffee.source==0 and coffee.prompt.text=="받을 주전자","G • prompt follows source selection")
	await _still("Pour")
	await f.tap(416,568)
	f.require(coffee.source<0 and coffee.prompt.text=="따를 주전자","G • deselecting restores first prompt")
	await _close()
	for target in [[197,546,"shadow"],[453,799,"reflection"],[1382,510,"glass"],[1128,537,"illusion"],[1209,720,"miniature"]]:
		await f.scene(target[0],target[1])
		f.require(g.detail==target[2],"G • painted subject opens "+str(target[2]))
		_no_markers()
		if g.detail=="glass":
			await f.tap(780,412)
			var optics=g.puzzle.cut.optics
			f.require(is_instance_valid(optics.hint) and optics.lamp<0,"G • missing lens suggests a first action")
			await f.tap(620,790)
			f.require(not is_instance_valid(optics.hint) and optics.lamp==0,"G • selection clears the hint")
			await _still("Lens")
		await _close()
	await f.scene(1135,735)
	f.require(g.detail=="painter","G • painter is separate from the painting")
	await _close()
	await f.scene(1155,587)
	f.require(g.detail=="cat","G • cat is separate from the moon")
	await _close()
	g.state.seat=true
	g.refresh()
	await f.tap(1581,199)
	_no_markers()
	await _still("Record")
	await f.scene(314,319)
	f.require(g.detail=="" and g.puzzle.cut.field.armed,"G • no floating microphone hit box")
	await create_timer(1.75).timeout
	await f.scene(388,375)
	f.require(g.detail=="field" and g.puzzle.cut.field.source=="rain","G • watering can records rain")
	await f.tap(790,478)
	f.require(g.puzzle.cut.field.step==0,"G • wrong prop keeps the correct beat available")
	await f.tap(1200,680)
	await f.tap(790,478)
	f.require(g.state.get("recordings",[])==["rain"],"G • complete the take after a wrong press")
	g.puzzle.cut.field.armed=false
	g.state.recordings=["rain","hooves","thunder","wind","fire"]
	g.open("mixing")
	var mix=g.puzzle.cut.mixing
	await f.tap(1390,324)
	f.require(mix.cue==0 and not g.busy,"G • empty mix previews the first frame")
	await f.tap(412,778)
	f.require(mix.track[0]=="hooves" and mix.picked=="" and mix.cue<0,"G • select frame before sound")
	await f.tap(244,778)
	await f.tap(1088,515)
	f.require(mix.track[3]=="rain" and mix.picked=="" and mix.cue<0,"G • select sound before frame")
	for voice in g.voices: voice.stop()
	for i in 6:
		OS.delay_msec(20)
		await process_frame
	g.queue_free()
	await process_frame
	await process_frame
	print("COMPLETE illustrated cues")
	quit()
