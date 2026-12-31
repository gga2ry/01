extends RefCounted
const SAVE_PATH := "user://night.cfg"
const ROUTE := ["moon","mountain","lake","house"]
const ARRANGEMENTS = [
	["star","lake","pine","moon","house","mountain"],
	["house","pine","moon","lake","star","mountain"],
	["lake","moon","house","mountain","pine","star"]]
const DIGITS = [6,2,4]
const STATIONS = ["tea","frame","bed"]
const PLACE = ["찻잔","액자","침구"]
const BLANK = {
	"started":false,"dark":false,"curtain":false,"paper":false,"key":false,
	"drawer":false,"letter":false,"read":false,"inserted":false,"accepted":false,
	"opened":false,"finished":false,"photo":false,"tea":false,"bed":false,"frame":false,
	"layout":0}
var p:Dictionary = BLANK.duplicate()
var sound := true
var assist := false
var cfg=ConfigFile.new()

func _init():
	if cfg.load(SAVE_PATH)!=OK: return
	for k in p:
		var val=cfg.get_value("room",k,p[k])
		if typeof(val)==typeof(p[k]): p[k]=val
	p.layout=clampi(p.layout,0,ARRANGEMENTS.size()-1)
	sound=cfg.get_value("play","sound",true)
	assist=cfg.get_value("play","guide",false)

func commit():
	for k in p:
		cfg.set_value("room",k,p[k])
	cfg.set_value("play","sound",sound)
	cfg.set_value("play","guide",assist)
	return cfg.save(SAVE_PATH)==OK

func start():
	var next=(p.layout+1)%ARRANGEMENTS.size() if p.started else 0
	p=BLANK.duplicate()
	p.layout=next
	p.started=true
	commit()

func buttons():
	return ARRANGEMENTS[p.layout]

func goal() -> Array:
	if p.opened:
		return ["복도","문 너머에서 바퀴 소리가 잦아들고 있다.","열린 문 안쪽을 누르면 객실을 떠난다."]
	if p.accepted:
		return ["미닫이문","철컥, 이제 문을 밀 수 있다.","검표기 오른쪽의 세로 손잡이를 눌러 보자."]
	if p.read:
		return ["검표기","표에 떠오른 그림은 검표기 단추와 모양이 같다.","문에 달린 검표기에 표를 넣고 그림을 왼쪽부터 눌러 보자."]
	if not p.paper:
		return ["승차권","짐을 풀면서 읽던 책에 뭔가 끼워 뒀는데…","협탁 위 빨간 여행 일지에 종이가 삐져나와 있다."]
	if not p.key:
		return ["열쇠","표의 나머지 조각은 서랍에 있다. 열쇠는 어디에 뒀더라?","문 오른쪽에 걸린 코트의 주머니를 찾아보자."]
	if not p.drawer and not p.letter:
		return ["서랍","작은 열쇠가 맞을 만한 곳이 하나 있다.","독서등 아래 서랍의 황동 손잡이를 눌러 보자."]
	if not p.letter:
		return ["편지","서랍 안에 하얀 모서리가 살짝 보인다.","열린 서랍 속 편지를 꺼내 읽어 보자."]
	if not p.dark:
		return ["달빛","편지에는 달빛만 남겨 두라고 쓰여 있다.","협탁의 독서등을 눌러 불을 끄자."]
	if not p.curtain:
		return ["커튼","유리창에 표를 대려면 커튼이 좀 더 열려야 한다.","창 양옆의 청록색 커튼 중 하나를 눌러 보자."]
	return ["달맞춤","승차권의 둥근 구멍에 초승달이 꼭 맞을 것 같다.","창문을 누르고, 표를 끌어 구멍을 달에 맞추거나 달을 누르자."]
