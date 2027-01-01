extends RefCounted
## Second half of the live cinema route. Use the same clickable controls in
## the regression test and in the recording, with no writes to the save.
var f
var g
var alternate:bool

func _init(route, outtakes:=true):
	f=route
	g=f.game
	alternate=outtakes

func cue(label:String):
	print("CUE ",Engine.get_process_frames()," ",label)

func expect(panel:String):
	f.require(g.detail==panel,"G • "+(panel if panel else "map"))

func clicks(points:Array):
	for point in points: await f.tap(point[0],point[1])

func complete(task:String):
	f.require(g.puzzle.cut.ok(task),"G • solved "+task)

func play(revisit:=Callable()):
	expect("production")
	await f.tap(832,718)
	f.require(g.phase=="play" and g.detail=="production" and g.puzzle.cut.tab==1,"G • lights alone do not end the screening")
	cue("식빵 신사와 강아지")
	await f.tap(324,464)
	expect("toast")
	await clicks([[930,305],[634,675],[1310,685],[1310,710],[370,236],[1310,710]])
	await f.tree.create_timer(.72).timeout
	complete("toast")
	await clicks([[1588,74],[1581,76],[578,464]])
	expect("chase")
	await clicks([[370,236],[928,305]])
	complete("chase")
	await f.tap(832,464)
	expect("fishhat")
	await clicks([[370,762],[1070,555]])
	complete("fishhat")
	await f.tap(1086,464)
	expect("dryhat")
	await clicks([[1300,540],[800,500],[800,500]])
	complete("dryhat")
	await f.tap(1340,464)
	expect("seat")
	await clicks([[1005,600],[832,465]])
	complete("seat")
	await f.shot("G-12-deck")
	if revisit.is_valid():
		await f.tap(1588,74)
		await revisit.call()
		await f.tap(1581,76)
		f.require(g.puzzle.cut.tab==2,"G • resume at the remaining optical puzzles")
	var ids=["shadow","reflection","glass","illusion","miniature"]
	var labels=["그림자 극장","물에 비친 밤","색유리","얼굴 찾기","그림 속 그림"]
	var subjects=[[197,546],[453,799],[1382,510],[1128,537],[1209,720]]
	var moves=[
		[[382,783],[682,783],[982,783],[1282,783]],
		[[992,534],[352,534],[1312,534]],
		[[620,790],[536,283],[832,790],[1083,370],[1044,790],[810,571]],
		[[832,790],[832,790],[832,790],[832,145],[632,343],[625,521]],
		[[1064,616],[1100,417],[1241,143],[675,378]]]
	for i in 5:
		cue(labels[i])
		expect("production")
		await clicks([[1588,74],subjects[i]])
		expect(ids[i])
		await f.shot("G-13-"+ids[i])
		if i==1 and revisit.is_valid():
			await clicks([moves[i][0],[1588,74]])
			await revisit.call()
			await clicks([subjects[i]])
			f.require(g.puzzle.cut.optics.step>0,"G • first reflection was saved")
			await clicks(moves[i].slice(1))
		else: await clicks(moves[i])
		complete(ids[i])
	cue("거리에서 효과음 만들기")
	await clicks([[1294,196],[324,464]])
	var sounds=["rain","hooves","thunder","wind","fire","gull","woof","sneeze"]
	var sources=[[388,375],[302,729],[421,629],[654,673],[1465,306],[98,41],[933,869],[1343,300]]
	var takes=[
		[[1200,680],[790,478]],
		[[812,588],[1265,588],[812,588],[1265,588]],
		[[1055,458],[1055,458],[1055,458]],
		[[780,620],[1180,555]],
		[[745,735],[1100,585]],
		[[1050,560]],[[1020,520]],[[1050,494]]]
	for i in (8 if alternate else 5):
		if i==5: cue("갈매기와 강아지, 재채기")
		expect("")
		await clicks([sources[i]])
		expect("field")
		f.require(g.puzzle.cut.field.source==sounds[i],"G • record "+sounds[i])
		await f.shot("G-14-"+sounds[i])
		await clicks(takes[i])
		f.require(sounds[i] in g.state.get("recordings",[]),"G • saved "+sounds[i])
	await f.tap(1581,76)
	f.require(g.puzzle.cut.missing()==-1 and g.phase=="play","G • edit is available after four reels")
	cue("효과음 편집실")
	await f.tap(832,718)
	expect("mixing")
	var edit=[5,3,6,0,4] if alternate else [1,3,2,0,4]
	for i in 5: await clicks([[244+168*edit[i],778],[320+256*i,515]])
	await f.shot("G-15-mix")
	if alternate:
		cue("엉뚱한 시사회")
		await f.tap(1390,324)
		f.require(g.phase=="play" and not g.state.get("mixed",false) and g.detail=="mixing","G • comedy cut can be repaired")
		await f.shot("G-16-fixes")
		if revisit.is_valid():
			await f.tap(1588,74)
			await revisit.call()
			await clicks([[1581,76],[832,718]])
			f.require(g.puzzle.cut.mixing.track==["gull","wind","woof","rain","fire"] and g.puzzle.cut.mixing.marks==31,
				"G • recording bank, cue sheet and review marks survive a revisit")
		await clicks([[412,778],[320,515],[580,778],[832,515]])
	cue("본 상영")
	await f.tap(1390,324)
	f.require(g.phase=="done" and g.state.get("mixed",false),"G • all five sounds matched to the film")
