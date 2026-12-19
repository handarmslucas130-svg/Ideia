extends Node
## Gerenciador de áudio: música de fundo, efeitos sonoros e volumes.

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"

var music_player: AudioStreamPlayer
var sfx_players: Array = []
var music_name := ""
var _sfx_cache: Dictionary = {}


func _ready() -> void:
	_ensure_bus("Music")
	_ensure_bus("SFX")
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	add_child(music_player)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		sfx_players.append(p)


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)


func set_music_volume(linear: float) -> void:
	var idx := AudioServer.get_bus_index("Music")
	if idx >= 0:
		var v := clampf(linear, 0.0, 1.0)
		AudioServer.set_bus_mute(idx, v <= 0.001)
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.001)))


func set_sfx_volume(linear: float) -> void:
	var idx := AudioServer.get_bus_index("SFX")
	if idx >= 0:
		var v := clampf(linear, 0.0, 1.0)
		AudioServer.set_bus_mute(idx, v <= 0.001)
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.001)))


func play_music(track: String) -> void:
	if track == music_name and music_player.playing:
		return
	music_name = track
	var path := MUSIC_DIR + track + ".wav"
	if not ResourceLoader.exists(path):
		music_player.stop()
		return
	var s = load(path)
	if s is AudioStreamWAV:
		s = s.duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
		music_player.stream = s
		music_player.play()


func stop_music() -> void:
	music_name = ""
	if music_player != null:
		music_player.stop()


func play_sfx(name: String, pitch: float = 1.0) -> void:
	var path := SFX_DIR + name + ".wav"
	if not ResourceLoader.exists(path):
		return
	if not _sfx_cache.has(name):
		_sfx_cache[name] = load(path)
	var stream: AudioStream = _sfx_cache[name]
	if stream == null:
		return
	var tone := clampf(pitch, 0.5, 2.0)
	for p in sfx_players:
		if not p.playing:
			p.stream = stream
			p.pitch_scale = tone
			p.play()
			return
	# nenhum livre: reaproveita o primeiro
	var player: AudioStreamPlayer = sfx_players[0]
	player.stream = stream
	player.pitch_scale = tone
	player.play()
