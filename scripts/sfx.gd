extends Node
## Sound effects. Put res://assets/audio/<name>.wav or .ogg in place to replace
## a synthesised placeholder. A music.ogg file there plays on loop.

const RATE := 22050
const VOICES := 14
# name: [start Hz, end Hz, seconds, noise 0..1, volume dB, minimum gap seconds]
const SOUNDS := {
	"shoot": [820.0, 420.0, 0.06, 0.1, -26.0, 0.07],
	"hit": [300.0, 180.0, 0.04, 0.5, -26.0, 0.05],
	"explode": [190.0, 45.0, 0.28, 0.75, -15.0, 0.05],
	"boom": [120.0, 25.0, 0.9, 0.7, -8.0, 0.2],
	"hurt": [420.0, 90.0, 0.25, 0.35, -9.0, 0.1],
	"pickup": [700.0, 1300.0, 0.08, 0.0, -22.0, 0.05],
	"special": [220.0, 980.0, 0.4, 0.15, -12.0, 0.1],
	"select": [520.0, 780.0, 0.09, 0.0, -18.0, 0.03],
	"warning": [440.0, 400.0, 0.5, 0.0, -12.0, 0.4],
}

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _last := {}
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id: String in SOUNDS:
		var custom := _file(id)
		_streams[id] = custom if custom != null else _synth(SOUNDS[id])
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_players.append(voice)
	var music := _file("music")
	if music != null:
		var track := AudioStreamPlayer.new()
		track.stream = music
		track.volume_db = -14.0
		track.finished.connect(track.play)
		add_child(track)
		track.play()


func play(id: String) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(id, -10.0)) < float(SOUNDS[id][5]):
		return
	_last[id] = now
	var voice := _players[_next]
	_next = (_next + 1) % VOICES
	voice.stream = _streams[id]
	voice.volume_db = SOUNDS[id][4]
	voice.pitch_scale = randf_range(0.94, 1.06)
	voice.play()


func _file(id: String) -> AudioStream:
	for ext: String in ["ogg", "wav", "mp3"]:
		var path := "res://assets/audio/%s.%s" % [id, ext]
		if ResourceLoader.exists(path):
			return load(path)
	return null


func _synth(spec: Array) -> AudioStreamWAV:
	var count := int(RATE * float(spec[2]))
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		phase += lerpf(spec[0], spec[1], t) / RATE
		var tone := 0.5 if fmod(phase, 1.0) < 0.5 else -0.5
		var value := lerpf(tone, randf_range(-1.0, 1.0), spec[3]) * pow(1.0 - t, 1.6)
		data.encode_s16(i * 2, int(value * 26000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav
