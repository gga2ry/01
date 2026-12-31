extends RefCounted
## Test only through viewport input, including the inventory and map picker.
var game
var tree: SceneTree
var output := ""

func require(condition:bool,msg:String):
	if condition:
		print("OK ",msg)
		return
	printerr("FAIL ",msg," | ",game.slot,":",game.room," ",game.phase," ",game.detail,
		" inventory=",game.inventory," selected=",game.sel," state=",game.state)
	tree.quit(1)
	assert(false,msg)

func settle():
	await tree.process_frame
	var frames = 0
	while game.busy and frames < 480:
		frames+=1
		await tree.process_frame
	if game.busy: require(false,"Input locked")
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

func move_room():
	var old=game.room
	await tap(1567,842)
	require(game.room!=old,old+" → "+game.room)

func shot(label:String):
	if not output: return
	await tree.create_timer(.6).timeout
	await RenderingServer.frame_post_draw
	tree.root.get_texture().get_image().save_png(output+"/"+label+".png")
