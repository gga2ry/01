extends RefCounted
## Test only through viewport input, including the inventory and map picker.
var game
var tree: SceneTree
var output := ""
var frames_seen := {}
var lights_seen := {}

func require(condition:bool,msg:String):
	if condition:
		print("OK ",msg)
		return
	printerr("FAIL ",msg," | ",game.room," ",game.phase," ",game.detail,
		" inventory=",game.inventory," selected=",game.sel," state=",game.state)
	tree.quit(1)
	assert(false,msg)

func settle():
	await tree.process_frame
	var frames = 0
	while (game.busy or (game.camera_move and game.camera_move.is_valid())) and frames < 480:
		frames+=1
		await tree.process_frame
	if frames>=480: require(false,"Input locked")
	await tree.process_frame

func tap(x:int,y:int):
	var p=Vector2(x,y)
	var motion=InputEventMouseMotion.new()
	motion.position=p
	motion.global_position=p
	tree.root.push_input(motion,true)
	await tree.process_frame
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=p
		e.global_position=p
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		tree.root.push_input(e,true)
		await tree.process_frame
	await settle()
	if game.room and game.phase=="play":
		var shot_data=game.lighting
		frames_seen[Vector3(shot_data.pos.x,shot_data.pos.y,shot_data.z)]=true
		lights_seen[shot_data.tint]=true
		if game.sel and game.selected_tile is TextureRect:
			var art=game.selected_tile.texture
			if art.atlas!=game.texture(game.Items.sheet(game.room,game.sel)) or art.region!=game.Items.RECTS[game.room][game.sel]:
				require(false,"Wrong room art for "+game.sel)

func select(id:String):
	require(game.has_item(id),"acquired "+id)
	if game.sel==id: return
	if not game.expanded: await tap(86,845)
	await tap(249+158*game.inventory.find(id),840)

func clear_item():
	var e=InputEventKey.new()
	e.keycode=KEY_ESCAPE
	e.pressed=true
	tree.root.push_input(e,true)
	e.pressed=false
	tree.root.push_input(e,true)
	await settle()

func at(x:float,y:float) -> Vector2:
	return game.world.get_global_transform_with_canvas()*Vector2(x,y)

func scene(x:float,y:float):
	var p=at(x,y)
	require(game.FULL.has_point(p),"In frame "+str(Vector2(x,y)))
	await tap(roundi(p.x),roundi(p.y))

func shot(label:String):
	if not output: return
	await tree.create_timer(.6).timeout
	await RenderingServer.frame_post_draw
	tree.root.get_texture().get_image().save_png(output+"/"+label+".png")

# Leave after a puzzle changes the room, then read back the on-disk progress.
func revisit():
	var room=game.room
	var contents=game.inventory.duplicate()
	var state=game.state.duplicate(true)
	var view=game.lighting.duplicate()
	await tap(75,71)
	await tap(622,468)
	await tree.create_timer(.24).timeout
	require(not game.room and game.journal.load(game.SAVE)==OK,room+" saved during play")
	var p=game.page.get_node(room).get_global_rect().get_center()
	await tap(roundi(p.x),roundi(p.y))
	await tree.create_timer(.28).timeout
	require(game.room==room and game.state==state and game.inventory==contents
		and game.lighting==view and not game.sel,room+" resumed inventory, puzzle, lighting and framing")
