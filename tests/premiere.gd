extends "res://tests/cinema.gd"
## Real input from a clean save. The ring is a recording overlay only.
class Demonstration extends "res://tests/route_base.gd":
	var steps:=0
	func tap(x:int,y:int):
		steps+=1
		var center=Vector2(x,y)
		var mark=game.slab(game,Rect2(center-Vector2(22,22),Vector2(44,44)),Color(1.,.9,.5,.19),Color("#fff0a6"),22,4)
		mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
		mark.z_index=500
		game.slab(mark,Rect2(-2,-2,48,48),Color.TRANSPARENT,Color("#302333"),24,2)
		mark.pivot_offset=mark.size*.5
		mark.scale=Vector2.ONE*.62
		var t=mark.create_tween().set_trans(Tween.TRANS_SINE)
		t.tween_property(mark,"scale",Vector2.ONE*1.25,.41)
		t.parallel().tween_property(mark,"modulate:a",0.,.21).set_delay(.20)
		t.tween_callback(mark.queue_free)
		await tree.create_timer(.14).timeout
		await super.tap(x,y)

func _run():
	if not "--test-save" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").trim_suffix("/").ends_with("cinema-test") or not "cinema-test" in OS.get_user_data_dir():
		quit(2)
		return
	for path in ["user://room.cfg","user://rooms.cfg"]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	f=Demonstration.new()
	g=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	f.game=g
	f.tree=self
	var route=preload("res://tests/production.gd").new(f)
	route.cue("옥상 영화관")
	await create_timer(.55).timeout
	await _enter()
	await create_timer(.9).timeout
	await f.tap(1343,300)
	await create_timer(4.75).timeout
	route.cue("세 명의 손님과 팝콘")
	await route.clicks([[200,279],[1588,74],[657,841],[1588,74],[933,869],[832,700]])
	await f.select("coupon")
	await f.tap(1465,306)
	for x in [458,458,617,617,458]: await f.tap(x,523)
	await f.tap(1016,442)
	await f.select("popcorn")
	await f.tap(921,560)
	await create_timer(.65).timeout
	await _close()
	route.cue("영사기 수리")
	await f.select("bulb")
	await f.tap(1261,215)
	await _close()
	await f.tap(419,616)
	for x in [821,821,821,975,1075,1075,821]: await f.tap(x,464)
	await f.select("crank")
	await route.clicks([[1261,215],[1076,371]])
	route.complete("running")
	route.cue("밤이 된 광장과 등대")
	await create_timer(2.).timeout
	await route.clicks([[819,137],[531,824],[768,164]])
	await create_timer(2.8).timeout
	for x in [524,1141,1141,524,1141]: await f.tap(x,825)
	route.complete("spyglass")
	route.cue("커피 두 잔")
	await route.clicks([[1030,870],[829,828],[726,504]])
	for i in [0,1,1,2,2,0,1,2,0,1,1,2,2,0]: await f.tap(416+411*i,568)
	route.complete("coffee")
	route.cue("정물화와 무대 조명")
	await route.clicks([[1030,870],[1107,820],[419,685],[665,685],[944,383],[549,575],[665,685],[1231,378],[549,575],[419,685],[1063,611],[1030,870]])
	for x in [338,844,1089]: await f.tap(x,804)
	route.complete("lamps")
	await route.play()
	await create_timer(3.25).timeout
	print("COMPLETE rooftop premiere • ",f.steps," clicks, ",Engine.get_process_frames()," frames")
	for voice in g.voices: voice.stop()
	for step in 6:
		OS.delay_msec(20)
		await process_frame
	g.queue_free()
	await process_frame
	await process_frame
	quit()
