extends SceneTree
## Regression walkthrough. Run with --fixed-fps 30 --script res://tests/playthrough.gd
## Optional -- --shots=/absolute/output/directory or --demo for recording.
const MAIN = preload("res://game/main.tscn")
var game
var frame := 0
var shots := ""
var demo := false
var pointer: Node2D
var last_tap := -20
var errors := 0
var directory := "user://walkthrough-%s.cfg" % Time.get_ticks_usec()
var milestones := {
	10:"title", 55:"map", 86:"trip", 159:"stage", 188:"steam", 221:"plant",
	269:"hint",310:"bun",348:"bun_back",396:"galpi",419:"galpi_back",478:"done",
	552:"book",605:"guide",654:"cheer",699:"baker",764:"clean",831:"replay"
}
var taps := {
	32:[275,436], 180:[120,436], 216:[1150,411], 255:[1217,659], 300:[348,474],
	383:[930,490], 529:[651,656], 582:[439,51], 623:[366,236], 643:[799,504],
	681:[1170,85], 690:[628,326], 725:[1211,55], 788:[619,313],
	819:[1215,654], 849:[934,558], 873:[61,53], 891:[259,448],
	912:[346,457], 963:[1138,62],
	1001:[272,442], 1014:[660,492], 1033:[354,474], 1057:[353,474],
	1115:[917,455], 1145:[917,432], 1211:[688,651], 1234:[475,63],
	1244:[357,226], 1259:[1017,505]
}

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
		if arg=="--demo": demo=true
	start.call_deferred()

func start() -> void:
	game=MAIN.instantiate()
	game.save_file=directory
	root.add_child(game)
	if demo:
		pointer=Node2D.new()
		pointer.draw.connect(_pulse)
		game.add_child(pointer)

func _pulse() -> void:
	var k := (frame-last_tap)/15.0
	if k>=1: return
	pointer.draw_arc(Vector2.ZERO,12+24*sqrt(k),0,TAU,48,Color(.33,.16,.07,1-k),5,true)
	pointer.draw_arc(Vector2.ZERO,12+24*sqrt(k),0,TAU,48,Color(1,.96,.84,1-k),3,true)

func click(v: Vector2, down: bool) -> void:
	var p: Vector2 = game.to_global(v)
	if frame>800:
		var touch := InputEventScreenTouch.new()
		touch.position=p
		touch.pressed=down
		touch.index=0
		Input.parse_input_event(touch)
	else:
		var e := InputEventMouseButton.new()
		e.position=p
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		Input.parse_input_event(e)
	if down and demo:
		last_tap = frame
		pointer.position = v

func check(value: bool, msg: String) -> void:
	if not value:
		errors+=1
		push_error("FAILED "+msg)
	else:
		print("PASS ", msg)

func _process(_delta: float) -> bool:
	if not game: return false
	frame += 1
	if demo: pointer.queue_redraw()
	if frame in taps: click(Vector2(taps[frame][0],taps[frame][1]),true)
	var before := frame-2
	if before in taps: click(Vector2(taps[before][0],taps[before][1]),false)
	if shots and frame in milestones:
		snap.call_deferred(milestones[frame])
	match frame:
		159: check(game.stage.visible and game.progress==0,"begins empty")
		200: check(game.stage.age("steam")<1,"steamer")
		240: check(game.stage.age("leaves")<1,"plant")
		269: check(game.stage.hint=="bun","hint")
		346: check(game.progress==1,"bun first")
		477: check(game.progress==3 and not game.award_pending,"complete")
		555: check(game.journal.visible and game.journal.page==-1,"map")
		660: check(game.journal.visible and game.journal.page==1 and game.journal.replay==0,"album replay")
		700: check((game.memories&32)!=0,"baker")
		764: check(game.clean,"free viewing")
		793:
			if demo: game.audio.toggle(true)
		803:
			if demo: return finish()
		830: check(game.progress==0 and (game.memories&5)==5,"replay keeps collection")
		862: check(game.progress==2,"touch finds Galpi first")
		884: check(game.view==0,"home")
		902: check(game.stage.visible and game.progress==2,"resume")
		956: check(game.progress==3,"reversed order complete")
		977:
			game.queue_free()
			start.call_deferred()
		990:
			check(game.audio.muted and game.progress==3 and (game.memories&5)==5,"reload audio, progress and stamps")
		1027: check(game.stage.visible and not game.progress,"return to cleared stage")
		1206: check(game.memories==63,"all six actions recorded")
		1272:
			check(game.journal.page==1 and game.journal.replay==1,"replay alternate Galpi pose")
			return finish()
	return false

func finish() -> bool:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(directory))
	print("Walkthrough failures: ", errors)
	quit(1 if errors>0 else 0)
	return false

func snap(id: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots.path_join(id+".png"))

