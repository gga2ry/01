extends RefCounted
const SAVE_PATH := "user://room.cfg"
const ROUTE := ["moon","mountain","lake","house"]
const ARRANGEMENTS = [
	["star","lake","pine","moon","house","mountain"],
	["house","pine","moon","lake","star","mountain"],
	["lake","moon","house","mountain","pine","star"]]
const DIGITS = [6,2,4]
const STATIONS = ["tea","frame","bed"]
const BLANK = {
	"started":false,"dark":false,"curtain":false,"paper":false,"dropped":false,"key":false,"unlocked":false,"joined":false,
	"drawer":false,"letter":false,"read":false,"inserted":false,"accepted":false,
	"opened":false,"finished":false,"photo":false,
	"layout":0}
var p:Dictionary = BLANK.duplicate()
var sound := true
var cfg=ConfigFile.new()

func _init():
	if cfg.load(SAVE_PATH)!=OK: return
	for k in p:
		var val=cfg.get_value("room",k,p[k])
		if typeof(val)==typeof(p[k]): p[k]=val
	p.layout=clampi(p.layout,0,ARRANGEMENTS.size()-1)
	sound=cfg.get_value("play","sound",true)

func commit():
	for k in p:
		cfg.set_value("room",k,p[k])
	cfg.set_value("play","sound",sound)
	return cfg.save(SAVE_PATH)==OK

func start():
	var next=(p.layout+1)%ARRANGEMENTS.size() if p.started else 0
	p=BLANK.duplicate()
	p.layout=next
	p.started=true
	commit()

func buttons():
	return ARRANGEMENTS[p.layout]
