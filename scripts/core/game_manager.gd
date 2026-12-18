extends NodeGame

# Central game manager that handles game state, 
# progression, and coordination between systems

# Game state enumeration
enum GameState {
	STATE_MENU,
	STATE_PLAYING, 
	STATE_PAUSE,
	STATE_GAME_OVER,
	STATE_victory
}

var current_state := GameState.STATE_MENU
var player: CharacterBody2D
var current_level: int = 1
var total_xp: int = 0

func start_new_game() -> void:
	current_state = GameState.STATE_PLAYING
	current_level = 1
	total_xp = 0
	# Initialize player at starting position
	get_tree().root.find_player().reset_position()
	ui_manager.push_menu("hud")

func go_to_menu() -> void:
	current_state = GameState.STATE_MENU
	get_tree().change_scene_to_file("res://scenes/UI/tela_inicial.tscn")

func game_over() -> void:
	current_state = GameState.STATE_GAME_OVER
	ui_manager.show_screen("game_over")

func victory() -> void:
	current_state = GameState.STATE_victory
	ui_manager.show_screen("victory")

func add_xp(amount: int) -> void:
	total_xp += amount
	check_level_up()

func check_level_up() -> void:
	# Level up every 1000 XP for now
	var xp_needed := current_level * 100
	if total_xp >= xp_needed:
		current_level += 1
		total_xp -= xp_needed
		print("Level up! Now level", current_level)
		# Could grant skill points, etc.