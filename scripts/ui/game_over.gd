extends Control

func _ready() -> void:
	# Initially hidden - shown when player dies
	pass

func show_game_over() -> void:
	visible = true
	# Focus the restart button
	get_node("RestartButton").grab_focus()

func _on_restart_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main/game.tscn")

func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/UI/tela_inicial.tscn")