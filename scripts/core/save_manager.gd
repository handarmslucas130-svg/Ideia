extends Node

# Save/Load system for player progress
# Uses Godot's built-in storage

const PLAYER_FILE = "user:save/savefile"

func save_game(player_data: Dictionary) -> void:
	var storage = Storage.open(PLAYER_FILE)
	if storage == null:
		print("Error: Could not open save file")
		return
	
	storage.store_var("player_level", player_data.get("level", 1))
	storage.store_var("player_gold", player_data.get("gold", 0))
	storage.store_var("player_xp", player_data.get("xp", 0))
	storage.store_var("player_hp", player_data.get("hp", 100))
	storage.store_var("player_class", player_data.get("class", "warrior"))
	storage.store_var("inventory", player_data.get("inventory", []))
	storage.store_var("quests", player_data.get("quests", []))
	storage.store_var("last_save", os.get_timestamp())
	storage.close()
	print("Game saved successfully")

func load_game() -> Dictionary:
	var storage = Storage.open(PLAYER_FILE)
	if storage == null:
		# Return default player data if no save file exists
		var default_data = {
			"level": 1,
			"gold": 0, 
			"xp": 0,
			"hp": 100,
			"class": "warrior",
			"inventory": [],
			"quests": [],
			"last_save": 0
		}
		return default_data
	
	var data = {
		"level": storage.get_var("player_level"),
		"gold": storage.get_var("player_gold"),
		"xp": storage.get_var("player_xp"),
		"hp": storage.get_var("player_hp"),
		"class": storage.get_var("player_class"),
		"inventory": storage.get_var("inventory", []),
		"quests": storage.get_var("quests", []),
		"last_save": storage.get_var("last_save")
	}
	
	storage.close()
	return data