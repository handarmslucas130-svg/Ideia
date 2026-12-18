extends Control

func _ready() -> void:
	# Initially hidden - shown when player wins
	pass

func show_victory() -> void:
	visible = true
	get_node("NextLevelButton").grab_focus()

func _on_next_level_pressed() -> void:
	# Load next level or advance game state
	get_tree().change_scene_to_file("res://scenes/main/game.tscn")

func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/UI/tela_inicial.tscn")