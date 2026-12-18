extends AudioServer

# Audio manager for the game
# Handles music, sound effects, and volume control

# Music tracks by scene
enum SceneMusic {
	SCENE_MENU,
	SCENE_GAME,
	SCENE_BOSS,
	SCENE_VICTORY
}

var current_music := SceneMusic.SCENE_MENU
var music_volume := 0.7
var sfx_volume := 0.8

# Sound effect players (auto-free after playing)
var _sfx_players := []

# Load sound effects
func load_sfx(name: String, path: String) -> AudioStreamPlayer2D:
	var player = AudioStreamPlayer2D.new()
	player.stream = load(path)
	player.volume_db = decibel_to_linear(sfx_volume) * 80 # 0-80db range
	add_player(name, player)
	return player

func add_player(name: String, player: AudioStreamPlayer2D) -> void:
	_sfx_players[name] = player
	player.connect("finished", player, "queue_free")

# Play sound effect
func play_sfx(name: String, position: Vector2 = Vector2.ZERO) -> void:
	var player = _sfx_players.get(name)
	if player == null:
		print("Sound effect not found:", name)
		return
	player.position = position
	player.play()

# Set music volume
func set_music_volume(volume: float) -> void:
	music_volume = clamp(volume, 0.0, 1.0)
	apply_music_volume()

# Set SFX volume
func set_sfx_volume(volume: float) -> void:
	sfx_volume = clamp(volume, 0.0, 1.0)
	# Update any currently playing SFX
	for player in _sfx_players.values():
		player.volume_db = decibel_to_linear(sfx_volume) * 80

# Apply music volume to current track
func apply_music_volume() -> void:
	# Implementation depends on current music player
	pass

# Start music for a scene
func start_music(scene: SceneMusic) -> void:
	current_music = scene
	# Stop current music if different
	stop_music()
	
	# Play appropriate music based on scene
	var music_path := ""
	var loop := true
	
	match scene:
		SCENE_MENU: music_path = "res://assets/audio/music/menu.ogg"
		SCENE_GAME: music_path = "res://assets/audio/music/game.ogg"
		SCENE_BOSS: music_path = "res://assets/audio/music/boss.ogg"
		SCENE_VICTORY: music_path = "res://assets/audio/music/victory.ogg"
	
	if music_path != "":
		var music = load(music_path)
		if music:
			var player = AudioStreamPlayer2D.new()
			player.stream = music
			player.loop = loop
			player.volume_db = decibel_to_linear(music_volume) * 20
			get_tree().get_audio_server().add_sound_player(player, get_tree().root)
			player.play()

# Stop current music
func stop_music() -> void:
	# Get all audio players and stop music-related ones
	var audio_server = get_tree().get_audio_server()
	var players = audio_server.get_active_players()
	for player in players:
		if player.is_playing():
			# Simple check - could be more specific
			player.stop()