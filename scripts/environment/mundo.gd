extends Node2D

# World/Level manager
# Handles tilemap, enemies, and level progression

# Tile sizes
const TILE_SIZE := 64.0
const MAP_WIDTH := 50
const MAP_HEIGHT := 30

# Layer indices
enum Layer {
	LAYER_GROUND,
	LAYER_WALLS,
	LAYER_ENTITIES,
	LAYER_INTERACTABLE
}

var tilemap: TileMap2D
var spawn_points := []
var current_level := 1

func _ready() -> void:
	# Initialize tilemap
	tilemap = $TileMap
	
	# Set up map dimensions
	tilemap.map_size = Vector2(MAP_WIDTH, MAP_HEIGHT)
	tilemap.tile_size = Vector2(TILE_SIZE, TILE_SIZE)
	
	# Load terrain tiles
	load_terrain_tiles()
	
	# Set up spawn points
	setup_spawn_points()
	
	# Generate initial enemies
	spawn_initial_enemies()

func load_terrain_tiles() -> void:
	# Ground layer - grass by default
	var grass_tex = load("res://assets/tilesets/terreno/grama_com_folhas.png")
	tilemap.set_modulate(Layer.GROUND, Color.WHITE)
	
	# Add some variety - add dirt and stone patches
	# This is simplified - real game would have a proper level editor
	for x in range(0, MAP_WIDTH, 10):
		for y in range(0, MAP_HEIGHT, 10):
			if randf() > 0.7:
				tilemap.set_tile(
					Layer.GROUND,
					Vector2i(x, y),
					get_tile_id_for_texture(tilemap, "grass")
				)

func get_tile_id_for_texture(tilemap: TileMap2D, texture_path: String) -> int:
	# Simple lookup - in real project would use a tile set database
	var tex = load(texture_path)
	if tex == null:
		return 0
	# Return first available tile index
	return 1

func setup_spawn_points() -> void:
	# Define player spawn points across the map
	spawn_points = [
		Vector2i(2, 2),
		Vector2i(45, 2),
		Vector2i(2, 25),
		Vector2i(45, 25)
	]

func spawn_initial_enemies() -> void:
	# Spawn a few enemies at random valid positions
	var enemy_scene = preload("res://scripts/enemies/slime.gd")
	for i in range(3):
		var spawn := spawn_points.rand()
		var enemy = enemy_scene.instance()
		enemy.position = tilemap.map_to_local(spawn * TILE_SIZE + Vector2(TILE_SIZE/2, TILE_SIZE/2))
		add_child(enemy)

func on_player_enter_area(area: Node2D) -> void:
	# Check if player entered an interactable area
	if area.is_in_group("interactable"):
		print("Entered interactable area:", area.name)

func save_current_progress() -> void:
	# Save level progress, player position, etc.
	var save_data = {
		"level": current_level,
		"player_pos": get_tree().root.find_player().global_position,
		"enemies_defeated": Enumerate()
	}
	# Would use SaveManager here
	print("Saved progress for level", current_level)

func next_level() -> void:
	current_level += 1
	print(" advancing to level", current_level)
	# Recursively generate next level
	_queue_free()
	_ready()