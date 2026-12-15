extends Node
## Звук синтезируется кодом, поэтому аудиофайлы не нужны.

const POOL_SIZE: int = 10
const RATE: int = 22050

var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
var _sounds: Dictionary = {}
var _music: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: String in ["Music", "SFX"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for i: int in POOL_SIZE:
		_pool.append(_make_player("SFX"))
	# имя: [начальная частота, конечная, длительность, доля шума]
	var spec: Dictionary = {
		"hit": [180.0, 60.0, 0.09, 0.6], "cast": [500.0, 900.0, 0.15, 0.1],
		"boom": [120.0, 30.0, 0.35, 0.7], "gold": [1200.0, 1600.0, 0.08, 0.0],
		"item": [700.0, 1050.0, 0.2, 0.0], "hurt": [220.0, 110.0, 0.15, 0.3],
		"level": [440.0, 1320.0, 0.6, 0.0], "potion": [300.0, 600.0, 0.3, 0.15],
	}
	for key: String in spec.keys():
		var s: Array = spec[key]
		_sounds[key] = _synth(s[0], s[1], s[2], s[3])
	_music = _make_player("Music")
	_music.stream = _drone()
	EventBus.settings_changed.connect(_on_settings_changed)


func play(sound: String) -> void:
	if not _sounds.has(sound):
		return
	var player: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	player.stream = _sounds[sound]
	player.pitch_scale = randf_range(0.92, 1.08)
	player.play()


func start_music() -> void:
	if not _music.playing:
		_music.play()


func _make_player(bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


func _synth(from_hz: float, to_hz: float, length: float, noise: float) -> AudioStreamWAV:
	var count: int = int(RATE * length)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	for i: int in count:
		var t: float = float(i) / count
		phase += TAU * lerpf(from_hz, to_hz, t) / RATE
		var sample: float = lerpf(sin(phase), randf_range(-1.0, 1.0), noise) * (1.0 - t)
		bytes.encode_s16(i * 2, int(sample * 9000.0))
	return _wav(bytes)


## Тихий зацикленный гул подземелья.
func _drone() -> AudioStreamWAV:
	var seconds: int = 8
	var count: int = RATE * seconds
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i: int in count:
		var t: float = float(i) / RATE
		var swell: float = 0.6 + 0.4 * sin(TAU * t / seconds)
		var sample: float = sin(TAU * 55.0 * t) + 0.5 * sin(TAU * 82.5 * t) + 0.25 * sin(TAU * 110.25 * t)
		bytes.encode_s16(i * 2, int(sample * swell * 2500.0))
	var wav: AudioStreamWAV = _wav(bytes)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	return wav


func _wav(bytes: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav


func _on_settings_changed(settings: Dictionary) -> void:
	_set_volume("Music", settings["music_volume"])
	_set_volume("SFX", settings["sfx_volume"])


func _set_volume(bus: String, linear: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), linear_to_db(clampf(linear, 0.0001, 1.0)))
