extends Node
## All game audio. One-shots come from a small voice pool; the crypt ambience
## and the dirge each have a dedicated looping player.
## Every sound is designed and baked by tools/build_sfx.gd.

const DIR := "res://assets/audio/"
const VOICES := 12

var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _ambience: AudioStreamPlayer
var _music: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["SFX", "Ambience", "Music"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_voices.append(p)
	_ambience = _looper("amb_crypt", "Ambience")
	_music = _looper("music_dirge", "Music")
	SaveData.settings_changed.connect(_apply_volumes)
	_apply_volumes()


func _looper(sound: String, bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	var s := _stream(sound)
	if s is AudioStreamWAV:
		var w := (s as AudioStreamWAV).duplicate() as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
		s = w
	p.stream = s
	add_child(p)
	return p


func _apply_volumes() -> void:
	var master := 0.0 if SaveData.muted else SaveData.master_volume
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(maxf(SaveData.sfx_volume, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambience"), linear_to_db(maxf(SaveData.ambience_volume, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(SaveData.music_volume, 0.0001)))


## M during play. Remembered between sessions like every other setting.
func toggle_mute() -> void:
	SaveData.muted = not SaveData.muted
	SaveData.save()
	_apply_volumes()


func _stream(sound: String) -> AudioStream:
	if _streams.has(sound):
		return _streams[sound]
	var stream: AudioStream = null
	if ResourceLoader.exists(DIR + sound + ".wav"):
		stream = load(DIR + sound + ".wav")
	_streams[sound] = stream
	return stream


## Plays a one-shot. `variants` picks one of sound_0..sound_{n-1} at random.
func play(sound: String, volume_db := 0.0, pitch := 1.0, variants := 0) -> void:
	if variants > 0:
		sound = "%s_%d" % [sound, randi() % variants]
	var s := _stream(sound)
	if s == null:
		return
	var p := _voices[_next]
	_next = (_next + 1) % VOICES
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(0.97, 1.03)
	p.play()


func start_loops() -> void:
	if not _ambience.playing:
		_ambience.play()
	if not _music.playing:
		_music.play()
