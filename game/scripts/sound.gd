extends Node
## Autoload "Sound": musik latar, efek suara, dan suara mesin motor.
## Volume diatur lewat bus "Musik" dan "Efek" sesuai GameData.settings.

const SFX := {
	"klik": preload("res://assets/audio/klik.wav"),
	"ding": preload("res://assets/audio/ding.wav"),
	"ambil": preload("res://assets/audio/ambil.wav"),
	"sukses": preload("res://assets/audio/sukses.wav"),
	"gagal": preload("res://assets/audio/gagal.wav"),
	"tabrak": preload("res://assets/audio/tabrak.wav"),
	"naik_level": preload("res://assets/audio/naik_level.wav"),
}
const MUSIC: AudioStreamWAV = preload("res://assets/audio/musik.wav")
const ENGINE: AudioStreamWAV = preload("res://assets/audio/mesin.wav")
const POOL_SIZE := 6

var _music: AudioStreamPlayer
var _engine: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("Musik")
	_ensure_bus("Efek")

	_music = AudioStreamPlayer.new()
	_music.stream = _looped(MUSIC)
	_music.bus = "Musik"
	_music.volume_db = -4.0
	add_child(_music)

	_engine = AudioStreamPlayer.new()
	_engine.stream = _looped(ENGINE)
	_engine.bus = "Efek"
	add_child(_engine)

	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "Efek"
		add_child(p)
		_pool.append(p)
	apply_volumes()


func play(name: String, pitch := 1.0) -> void:
	if not SFX.has(name):
		return
	var p := _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = SFX[name]
	p.pitch_scale = pitch
	p.play()


func play_music() -> void:
	if not _music.playing:
		_music.play()


## Suara mesin: nyala/mati dan tinggi nada mengikuti kecepatan (0-1).
func set_engine(active: bool, speed_ratio := 0.0) -> void:
	if not active:
		if _engine.playing:
			_engine.stop()
		return
	if not _engine.playing:
		_engine.play()
	var r := clampf(speed_ratio, 0.0, 1.0)
	_engine.pitch_scale = 0.75 + r * 1.1
	_engine.volume_db = lerpf(-16.0, -6.0, r)


func apply_volumes() -> void:
	_set_bus_volume("Musik", float(GameData.settings["music"]))
	_set_bus_volume("Efek", float(GameData.settings["sfx"]))


func _set_bus_volume(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	AudioServer.set_bus_mute(idx, linear <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.001)))


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")


static func _looped(stream: AudioStreamWAV) -> AudioStreamWAV:
	var s: AudioStreamWAV = stream.duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	return s
