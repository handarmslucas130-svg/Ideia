# Region Manager for Coroa de Eldergard
# Controls world regions, portals, and transitions between maps
extends Node

# Region constants
const REGION_BASE := Vector2i(0, 0)  # mapa base original (castelo, lago, bosque)
const REGION_FOREST := Vector2i(0, 44)  # floresta (abaixo do mapa)
const REGION_PLAINS := Vector2i(64, 44)  # planícies (direita abaixo)
const REGION_MOUNTAINS := Vector2i(128, 44)  # montanhas
const REGION_DESERT := Vector2i(192, 44)  # deserto
const REGION_ICE := Vector2i(256, 44)  # região congelada
const REGION_SWAMP := Vector2i(320, 44)  # pântano

# Track current region and unlocked regions
var current_region := REGION_BASE
var region_unlocked := Array(true, false, false, false, false, false, false)

# Portal positions (tiles) for each region
const PORTAL_POSITIONS := Dictionary.new()
PORTAL_POSITIONS[REGION_BASE] = Vector2(32 * 64 + 32, 30 * 64 + 32)  # center of spawn tile
PORTAL_POSITIONS[REGION_FOREST] = Vector2(32 * 64 + 32, (44 - 4) * 64 + 32)
PORTAL_POSITIONS[REGION_PLAINS] = Vector2((64 - 4) * 64 + 32, 30 * 64 + 32)
PORTAL_POSITIONS[REGION_MOUNTAINS] = Vector2(32 * 64 + 32, 30 * 64 + 32)
PORTAL_POSITIONS[REGION_DESERT] = Vector2((64 + 4) * 64 + 32, 30 * 64 + 32)
PORTAL_POSITIONS[REGION_ICE] = Vector2((128 + 4) * 64 + 32, 30 * 64 + 32)
PORTAL_POSITIONS[REGION_SWAMP] = Vector2((192 + 4) * 64 + 32, 30 * 64 + 32)

# Region names and music
const REGION_NAMES := Dictionary.new()
REGION_NAMES[REGION_BASE] = "Pátio do Castelo"
REGION_NAMES[REGION_FOREST] = "Floresta Sombria"
REGION_NAMES[REGION_PLAINS] = "Planícies de Aethelgard"
REGION_NAMES[REGION_MOUNTAINS] = "Montanhas de Ferro"
REGION_NAMES[REGION_DESERT] = "Deserto de Areia"
REGION_NAMES[REGION_ICE] = "Terras Geladas"
REGION_NAMES[REGION_SWAMP] = "Pântano da Veneno"

const REGION_MUSIC := Dictionary.new()
REGION_MUSIC[REGION_BASE] = "field"
REGION_MUSIC[REGION_FOREST] = "forest"
REGION_MUSIC[REGION_PLAINS] = "plains"
REGION_MUSIC[REGION_MOUNTAINS] = "mountains"
REGION_MUSIC[REGION_DESERT] = "desert"
REGION_MUSIC[REGION_ICE] = "ice"
REGION_MUSIC[REGION_SWAMP] = "swamp"

# Enemy chances per region
const ENEMY_CHANCE_FOREST := 0.3
const ENEMY_CHANCE_PLAINS := 0.25
const ENEMY_CHANCE_MOUNTAINS := 0.2
const ENEMY_CHANCE_DESERT := 0.15
const ENEMY_CHANCE_ICE := 0.1
const ENEMY_CHANCE_SWAMP := 0.2

# ============================================================
# Region queries
# ============================================================

func unlock_region(region_id: int) -> void:
	if region_id >= 0 and region_id < region_unlocked.size():
		region_unlocked[region_id] = true

func is_region_unlocked(region_id: int) -> bool:
	return region_id >= 0 and region_id < region_unlocked.size() and region_unlocked[region_id]

func get_region_name(region_id: int) -> String:
	return REGION_NAMES.has(region_id) ? REGION_NAMES[region_id] : REGION_NAMES[REGION_BASE]

func get_region_music(region_id: int) -> String:
	return REGION_MUSIC.has(region_id) ? REGION_MUSIC[region_id] : "field"

func get_portal_position(region_id: int) -> Vector2:
	return PORTAL_POSITIONS.has(region_id) ? PORTAL_POSITIONS[region_id] : PORTAL_POSITIONS[REGION_BASE]

# Helper to get region from world position
func get_region_from_position(pos: Vector2) -> int:
	var tile_x := int(pos.x / 64)
	var tile_y := int(pos.y / 64)

	if tile_x < 0 or tile_y < 0:
		return REGION_BASE

	if tile_x == 0 and tile_y == 0:
		return REGION_BASE
	if tile_x == 0 and tile_y > 0:
		return REGION_FOREST
	if tile_x > 0 and tile_y >= 44:
		return REGION_PLAINS
	if tile_x > 2 and tile_y >= 44 and tile_x < 4:
		return REGION_MOUNTAINS
	if tile_x > 3 and tile_y >= 44:
		return REGION_DESERT
	if tile_x > 4 and tile_y >= 44:
		return REGION_ICE
	if tile_x > 5 and tile_y >= 44:
		return REGION_SWAMP

	return REGION_BASE
# END of get_region_from_position

# ============================================================
# Biome spawn functions
# ============================================================

func _spawn_biome_trees(region_id: int) -> void:
	var tree_types := []
	if region_id == REGION_FOREST:
		tree_types := ["oak", "pine", "birch"]
	elif region_id == REGION_PLAINS:
		tree_types := ["oak", "maple"]
	elif region_id == REGION_MOUNTAINS:
		tree_types := ["pine", "birch"]
	elif region_id == REGION_DESERT:
		tree_types := ["cactus"]
	elif region_id == REGION_ICE:
		tree_types := ["pine"]
	elif region_id == REGION_SWAMP:
		tree_types := ["mangrove"]

	# Spawn trees at random valid positions
	for i in max(1, int(rng.random * 5)):
		var pos := Vector2i(rng.random * MAP_W, rng.random * MAP_H + 44)
		var tree := Tree.new()
		tree.set_type(tree_types.pick_random())
		add_child(tree)
		tree.global_position = pos * 64 + Vector2(32, 32)

func _spawn_biome_rocks(region_id: int) -> void:
	var rock_types := ["rock", "ore1", "ore2"]
	if region_id == REGION_DESERT:
		rock_types := ["sand_rock", "copper_ore"]
	elif region_id == REGION_ICE:
		rock_types := ["ice_rock", "iron_ore"]
	elif region_id == REGION_SWAMP:
		rock_types := ["mud_rock", "herb1"]

	# Spawn rocks at random valid positions
	for i in max(1, int(rng.random * 3)):
		var pos := Vector2i(rng.random * MAP_W, rng.random * MAP_H + 44)
		var rock := RigidBody2D.new()
		rock.set_type(rock_types.pick_random())
		add_child(rock)
		rock.global_position = pos * 64 + Vector2(32, 32)

func _spawn_biome_npcs(region_id: int) -> void:
	var npcs := []
	if region_id == REGION_FOREST:
		npcs := ["ranger", "hermit"]
	elif region_id == REGION_PLAINS:
		npcs := ["merchant", "farmer"]
	elif region_id == REGION_MOUNTAINS:
		npcs := ["blacksmith", "guide"]
	elif region_id == REGION_DESERT:
		npcs := ["caravan_master", "bandit"]
	elif region_id == REGION_ICE:
		npcs := ["trapper", "ice_gnome"]
	elif region_id == REGION_SWAMP:
		npcs := ["swamp_guide", "poacher"]

	for npc_name in npcs:
		var npc := NPC.new()
		npc.set_name(npc_name)
		add_child(npc)
		npc.global_position = Vector2i(rng.random * MAP_W, rng.random * MAP_H + 44) * 64 + Vector2(32, 32)

func _spawn_biome_resources(region_id: int) -> void:
	var resources := []
	if region_id == REGION_FOREST:
		resources := ["wood", "herb1", "herb2"]
	elif region_id == REGION_PLAINS:
		resources := ["grass", "herb1", "seed"]
	elif region_id == REGION_MOUNTAINS:
		resources := ["iron_ore", "stone", "herb1"]
	elif region_id == REGION_DESERT:
		resources := ["sand", "copper_ore", "herb3"]
	elif region_id == REGION_ICE:
		resources := ["ice_shard", "herb1", "herb4"]
	elif region_id == REGION_SWAMP:
		resources := ["mud", "herb2", "herb5"]

	for res in resources:
		var res_node := Area2D.new()
		res_node.set_name("resource_" + res)
		add_child(res_node)
		res_node.global_position = Vector2i(rng.random * MAP_W, rng.random * MAP_H + 44) * 64 + Vector2(32, 32)

# Call biome spawns after loading region
func _load_region_map(region_id: int) -> void:
	_spawn_biome_trees(region_id)
	_spawn_biome_rocks(region_id)
	_spawn_biome_npcs(region_id)
	_spawn_biome_resources(region_id)
	# Start event timer
	event_timer = randf() * (EVENT_INTERVAL_MAX - EVENT_INTERVAL_MIN) + EVENT_INTERVAL_MIN

# ============================================================
# Random events per biome
# ============================================================

var event_timer := 0.0
const EVENT_INTERVAL_MIN := 30.0
const EVENT_INTERVAL_MAX := 60.0

func _check_random_events(delta: float) -> void:
	event_timer -= delta
	if event_timer > 0.0:
		return

	var region_id := current_region
	var event_chance := rng.random

	if region_id == REGION_FOREST and event_chance < 0.1:
		_spawn_forest_event(region_id)
	elif region_id == REGION_PLAINS and event_chance < 0.1:
		_spawn_plains_event(region_id)
	elif region_id == REGION_MOUNTAINS and event_chance < 0.1:
		_spawn_mountains_event(region_id)
	elif region_id == REGION_DESERT and event_chance < 0.1:
		_spawn_desert_event(region_id)
	elif region_id == REGION_ICE and event_chance < 0.1:
		_spawn_ice_event(region_id)
	elif region_id == REGION_SWAMP and event_chance < 0.1:
		_spawn_swamp_event(region_id)

	event_timer = randf() * (EVENT_INTERVAL_MAX - EVENT_INTERVAL_MIN) + EVENT_INTERVAL_MIN

func _spawn_forest_event(region_id: int) -> void:
	var events := ["herb_boom", "wolf_pack", "deer_spawn"]
	var event := events.pick_random()
	if event == "herb_boom":
		for i in 3:
			var res := Area2D.new()
			res.set_name("resource_herb1")
			add_child(res)
			res.global_position = Vector2i(rng.random * MAP_W, rng.random * MAP_H + 44) * 64 + Vector2(32, 32)
	elif event == "wolf_pack":
		var count := 2 + int(rng.random * 2)
		for i in count:
			var e := spawn_enemy("wolf", 1, Vector2i(rng.random * MAP_W, rng.random * MAP_H + 44) * 64 + Vector2(32, 32))
			add_child(e)
	elif event == "deer_spawn":
		var e := spawn_enemy("deer", 1, Vector2i(rng.random * MAP_W, rng.random * MAP_H + 44) * 64 + Vector2(32, 32))
		add_child(e)

func _spawn_plains_event(region_id: int) -> void:
	var events := ["herb_spawn", "merchant_caravan", "treasure_chest"]
	var event := events.pick_random()
	if event == "herb_spawn":
		for i in 2:
			var res := Area2D.new()
			res.set_name("resource_herb1")
			add_child(res)
			res.global_position = Vector2i(rng.random * MAP_W, rng.random * MAP_H + 44) * 64 + Vector2(32, 32)
	elif event == "merchant_caravan":
		var npc := NPC.new()
		npc.set_name("merchant")
		add_child(npc)
		npc.global_position = Vector2i(rng.random * MAP_W, rng.random * MAP_H + 44) * 64 + Vector2(32, 32)
	elif event == "treasure_chest":
		var chest := Area2D.new()
		chest.set_name("resource_gold")
		add_child(chest)
		chest.global_position = Vector2i(rng.random * MAP_W, rng.random * MAP_H + 44) * 64 + Vector2(32, 32)

func _spawn_mountains_event(region_id: int) -> void:
	var events := ["ore_vein", "goat_spawn", "rockslide"]
	var event := events.pick_random()
	if event == "ore_vein":
		for i in 2:
			var res := Area2D.new()
			res.set_name("resource_iron_ore")
			add_child(res)
			res.global_position = Vector2i(rng.random * MAP_W, rng.random * MAP_H + 44) * 64 + Vector2(32, 32)
	elif event == "goat_spawn":
		var e := spawn_enemy("goat", 1, Vector2i(rng.random * MAP_W, rng.random * MAP_H + 44) * 64 + Vector2(32, 32))
		add_child(e)
	elif event == "rockslide":
		var count := 3 + int(rng.random * 3)
		for i in count:
			var rock := RigidBody2D.new()
			rock.set_type("rock")
			add_child(rock)
			rock.global_position = Vector2i(rng.random * MAP_W, rng.random * MAP_H + 44) * 64 + Vector2(32, 32)

func _spawn_desert_event(region_id: int) -> void:
	var events := ["herb3_spawn", "bandit_ambush", "mirage"]
	var event := events.pick_random()
	if event == "herb3_spawn":
		for i in 2:
			var res := Area2D.new()
			res.set_name("resource_herb3")
			add_child(res)
			res.global_position = Vector2i(rng.random * MAP_W, rng.random * MAP_H + 44) * 64 + Vector2(32, 32)
	elseif event == "bandit_ambush":
		var count := 2 + int(rng.random * 2)
		for i in count:
			var e := spawn_enemy("bandit", 1, Vector2i(rng.random * MAP_W, rng.random * MAP_H + 44) * 64 + Vector2(32, 32))
			add_child(e)
	elif event == "mirage":
		# Visual effect only - toast message
		toast_event.show("Mirage observed! No combat.")

func _spawn_ice_event(region_id: int) -> void:
	var events := ["ice_shard_spawn", "trapped_fox", "blizzard"]
	var event := events.pick_random()
	if event == "ice_shard_spawn":
		for i in 2:
			var res := Area2D.new()
			res.set_name("resource_ice_shard")
			add_child(res)
			res.global_position = Vector2i(rng.random * MAP_W, rng.random * MAP_H + 44) * 64 + Vector2(32, 32)
	elseif event == "trapped_fox":
		var e := spawn_enemy("fox", 1, Vector2i(rng.random * MAP_W, rng.random * MAP_H + 44) * 64 + Vector2(32, 32))
		add_child(e)
	elif event == "blizzard":
		toast_event.show("Blizzard approaching! Movement speed reduced.")

func _spawn_swamp_event(region_id: int) -> void:
	var events := ["mud_spawn", "poison_gas", "herb5_spawn"]
	var event := events.pick_random()
	if event == "mud_spawn":
		for i in 2:
			var res := Area2D.new()
			res.set_name("resource_mud")
			add_child(res)
			res.global_position = Vector2i(rng.random * MAP_W, rng.random * MAP_H + 44) * 64 + Vector2(32, 32)
	elseif event == "poison_gas":
		toast_event.show("Poison gas area! Damage over time.")
	elseif event == "herb5_spawn":
		for i in 2:
			var res := Area2D.new()
			res.set_name("resource_herb5")
			add_child(res)
			res.global_position = Vector2i(rng.random * MAP_W, rng.random * MAP_H + 44) * 64 + Vector2(32, 32)