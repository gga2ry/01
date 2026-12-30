extends Node

const EFFECTS = ["paper", "tap", "stamp", "galpi", "bun", "steam", "leaves", "finish", "hint", "baker"]
var sounds := {}
var muted := false
var loop := AudioStreamPlayer.new()
var voices: Array[AudioStreamPlayer] = []
var index := 0

func _ready() -> void:
	for key in EFFECTS:
		var path := "res://assets/audio/" + str(key) + ".wav"
		if ResourceLoader.exists(path): sounds[key] = load(path)
	for j in range(8):
		var player := AudioStreamPlayer.new()
		add_child(player)
		voices.append(player)
	add_child(loop)
	var wind: AudioStreamWAV = preload("res://assets/audio/ambience.wav")
	wind.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wind.loop_end = roundi(wind.get_length() * wind.mix_rate)
	loop.stream = wind
	loop.volume_db = -6

func toggle(value: bool) -> void:
	muted = value
	if value:
		for p in voices:
			p.stop()
		loop.stop()
	else:
		begin()

func begin() -> void:
	if not muted and not loop.playing:
		loop.play()

func fx(key: String, gain := 0.0) -> void:
	if not muted and sounds.has(key):
		var p := voices[index]
		index = (index + 1) % voices.size()
		p.stream = sounds[key]
		p.volume_db = gain
		p.pitch_scale = randf_range(0.965, 1.045)
		p.play()
