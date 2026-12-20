# Region Manager for Coroa de Eldergard
# Controls world regions, portals, and transitions between maps
extends Node

signal spawn_enemy_requested(enemy_name: String, level: int, position: Vector2)
signal toast_requested(text: String)

const MAP_W := 64
const MAP_H := 44

# Region ids
const REGION_BASE := 0  # mapa base original (castelo, lago, bosque)
const REGION_FOREST := 1  # floresta
const REGION_PLAINS := 2  # planícies
const REGION_MOUNTAINS := 3  # montanhas
const REGION_DESERT := 4  # deserto
const REGION_ICE := 5  # região congelada
const REGION_SWAMP := 6  # pântano
const REGION_DUNGEON := 7  # masmorra dedicada
const REGION_ARENA := 8  # arena de combate dedicada
const REGION_TOWER := 9  # torre dos desafios dedicada

# Track current region and unlocked regions
var current_region: int = REGION_BASE
var region_unlocked: Array[bool] = [true, false, false, false, false, false, false, true, true, true]

const PORTAL_POSITIONS := {
	REGION_BASE: Vector2(32 * 64 + 32, 30 * 64 + 32),
	REGION_FOREST: Vector2(32 * 64 + 32, (44 - 4) * 64 + 32),
	REGION_PLAINS: Vector2((64 - 4) * 64 + 32, 30 * 64 + 32),
	REGION_MOUNTAINS: Vector2(32 * 64 + 32, 30 * 64 + 32),
	REGION_DESERT: Vector2((64 + 4) * 64 + 32, 30 * 64 + 32),
	REGION_ICE: Vector2((128 + 4) * 64 + 32, 30 * 64 + 32),
	REGION_SWAMP: Vector2((192 + 4) * 64 + 32, 30 * 64 + 32),
	REGION_DUNGEON: Vector2(32 * 64 + 32, (44 * 2 + 4) * 64 + 32),
	REGION_ARENA: Vector2((64 + 4) * 64 + 32, (44 * 2 + 4) * 64 + 32),
	REGION_TOWER: Vector2((128 + 4) * 64 + 32, (44 * 2 + 4) * 64 + 32),
}

const REGION_NAMES := {
	REGION_BASE: "Pátio do Castelo",
	REGION_FOREST: "Floresta Sombria",
	REGION_PLAINS: "Planícies de Aethelgard",
	REGION_MOUNTAINS: "Montanhas de Ferro",
	REGION_DESERT: "Deserto de Areia",
	REGION_ICE: "Terras Geladas",
	REGION_SWAMP: "Pântano da Veneno",
	REGION_DUNGEON: "Masmorra",
	REGION_ARENA: "Arena de Combate",
	REGION_TOWER: "Torre dos Desafios",
}

const REGION_MUSIC := {
	REGION_BASE: "field",
	REGION_FOREST: "forest",
	REGION_PLAINS: "plains",
	REGION_MOUNTAINS: "mountains",
	REGION_DESERT: "desert",
	REGION_ICE: "ice",
	REGION_SWAMP: "swamp",
	REGION_DUNGEON: "dungeon",
	REGION_ARENA: "arena",
	REGION_TOWER: "tower",
}

# Enemy chances per region
const ENEMY_CHANCE_FOREST := 0.3
const ENEMY_CHANCE_PLAINS := 0.25
const ENEMY_CHANCE_MOUNTAINS := 0.2
const ENEMY_CHANCE_DESERT := 0.15
const ENEMY_CHANCE_ICE := 0.1
const ENEMY_CHANCE_SWAMP := 0.2

var rng := RandomNumberGenerator.new()
var event_timer := 0.0
const EVENT_INTERVAL_MIN := 30.0
const EVENT_INTERVAL_MAX := 60.0
var last_biome_spawns: Array = []


func _ready() -> void:
	rng.randomize()


# ============================================================
# Region queries
# ============================================================

func unlock_region(region_id: int) -> void:
	if region_id >= 0 and region_id < region_unlocked.size():
		region_unlocked[region_id] = true

func is_region_unlocked(region_id: int) -> bool:
	return region_id >= 0 and region_id < region_unlocked.size() and region_unlocked[region_id]

func get_region_name(region_id: int) -> String:
	return REGION_NAMES.get(region_id, REGION_NAMES[REGION_BASE])

func get_region_music(region_id: int) -> String:
	return REGION_MUSIC.get(region_id, "field")

func get_portal_position(region_id: int) -> Vector2:
	return PORTAL_POSITIONS.get(region_id, PORTAL_POSITIONS[REGION_BASE])

# Helper to get region from world position
func get_region_from_position(pos: Vector2) -> int:
	var tile_x := int(pos.x / 64.0)
	var tile_y := int(pos.y / 64.0)

	if tile_x < 0 or tile_y < 0:
		return REGION_BASE

	if tile_x == 0 and tile_y == 0:
		return REGION_BASE
	if tile_x == 0 and tile_y > 0:
		return REGION_FOREST

	if tile_y < MAP_H:
		return REGION_BASE

	if tile_x < MAP_W:
		return REGION_PLAINS
	if tile_x < MAP_W * 2:
		return REGION_MOUNTAINS
	if tile_x < MAP_W * 3:
		return REGION_DESERT
	if tile_x < MAP_W * 4:
		return REGION_ICE
	return REGION_SWAMP


# ============================================================
# Biome spawn functions
# ============================================================

func _spawn_biome_trees(region_id: int) -> Array:
	var tree_types: Array = ["oak", "pine", "birch"]
	if region_id == REGION_FOREST:
		tree_types = ["oak", "pine", "birch"]
	elif region_id == REGION_PLAINS:
		tree_types = ["oak", "maple"]
	elif region_id == REGION_MOUNTAINS:
		tree_types = ["pine", "birch"]
	elif region_id == REGION_DESERT:
		tree_types = ["cactus"]
	elif region_id == REGION_ICE:
		tree_types = ["pine"]
	elif region_id == REGION_SWAMP:
		tree_types = ["mangrove"]

	var spawns: Array = []
	for i in maxi(1, int(rng.randf() * 5.0)):
		spawns.append({
			"kind": "tree",
			"type": tree_types[rng.randi_range(0, tree_types.size() - 1)],
			"position": _random_biome_position(region_id),
		})
	return spawns

func _spawn_biome_rocks(region_id: int) -> Array:
	var rock_types: Array = ["rock", "ore1", "ore2"]
	if region_id == REGION_DESERT:
		rock_types = ["sand_rock", "copper_ore"]
	elif region_id == REGION_ICE:
		rock_types = ["ice_rock", "iron_ore"]
	elif region_id == REGION_SWAMP:
		rock_types = ["mud_rock", "herb1"]

	var spawns: Array = []
	for i in maxi(1, int(rng.randf() * 3.0)):
		spawns.append({
			"kind": "rock",
			"type": rock_types[rng.randi_range(0, rock_types.size() - 1)],
			"position": _random_biome_position(region_id),
		})
	return spawns

func _spawn_biome_npcs(region_id: int) -> Array:
	var npcs: Array = []
	if region_id == REGION_FOREST:
		npcs = ["ranger", "hermit"]
	elif region_id == REGION_PLAINS:
		npcs = ["merchant", "farmer"]
	elif region_id == REGION_MOUNTAINS:
		npcs = ["blacksmith", "guide"]
	elif region_id == REGION_DESERT:
		npcs = ["caravan_master", "bandit"]
	elif region_id == REGION_ICE:
		npcs = ["trapper", "ice_gnome"]
	elif region_id == REGION_SWAMP:
		npcs = ["swamp_guide", "poacher"]

	var spawns: Array = []
	for npc_name in npcs:
		spawns.append({
			"kind": "npc",
			"type": npc_name,
			"position": _random_biome_position(region_id),
		})
	return spawns

func _spawn_biome_resources(region_id: int) -> Array:
	var resources: Array = []
	if region_id == REGION_FOREST:
		resources = ["wood", "herb1", "herb2"]
	elif region_id == REGION_PLAINS:
		resources = ["grass", "herb1", "seed"]
	elif region_id == REGION_MOUNTAINS:
		resources = ["iron_ore", "stone", "herb1"]
	elif region_id == REGION_DESERT:
		resources = ["sand", "copper_ore", "herb3"]
	elif region_id == REGION_ICE:
		resources = ["ice_shard", "herb1", "herb4"]
	elif region_id == REGION_SWAMP:
		resources = ["mud", "herb2", "herb5"]

	var spawns: Array = []
	for res in resources:
		spawns.append({
			"kind": "resource",
			"type": res,
			"position": _random_biome_position(region_id),
		})
	return spawns

# Call biome spawns after loading region
func _load_region_map(region_id: int) -> void:
	last_biome_spawns = []
	last_biome_spawns.append_array(_spawn_biome_trees(region_id))
	last_biome_spawns.append_array(_spawn_biome_rocks(region_id))
	last_biome_spawns.append_array(_spawn_biome_npcs(region_id))
	last_biome_spawns.append_array(_spawn_biome_resources(region_id))
	# Start event timer
	event_timer = rng.randf() * (EVENT_INTERVAL_MAX - EVENT_INTERVAL_MIN) + EVENT_INTERVAL_MIN

func _random_biome_position(region_id: int) -> Vector2:
	var origin_x := 0
	if region_id >= REGION_PLAINS:
		origin_x = (region_id - REGION_PLAINS + 1) * MAP_W
	return Vector2(
		float(origin_x + rng.randi_range(0, MAP_W - 1)) * 64.0 + 32.0,
		float(MAP_H + rng.randi_range(0, MAP_H - 1)) * 64.0 + 32.0
	)

func _spawn_resource(res_type: String, count: int) -> void:
	for i in count:
		var res := Area2D.new()
		res.name = "resource_%s_%d" % [res_type, i]
		res.position = _random_biome_position(current_region)
		res.set_meta("resource", res_type)
		add_child(res)

func _spawn_enemy(enemy_name: String, level: int) -> void:
	spawn_enemy_requested.emit(enemy_name, level, _random_biome_position(current_region))


# ============================================================
# Random events per biome
# ============================================================

func _check_random_events(delta: float) -> void:
	event_timer -= delta
	if event_timer > 0.0:
		return

	var event_chance := rng.randf()
	if event_chance < 0.1:
		match current_region:
			REGION_FOREST:
				_spawn_forest_event(current_region)
			REGION_PLAINS:
				_spawn_plains_event(current_region)
			REGION_MOUNTAINS:
				_spawn_mountains_event(current_region)
			REGION_DESERT:
				_spawn_desert_event(current_region)
			REGION_ICE:
				_spawn_ice_event(current_region)
			REGION_SWAMP:
				_spawn_swamp_event(current_region)

	event_timer = rng.randf() * (EVENT_INTERVAL_MAX - EVENT_INTERVAL_MIN) + EVENT_INTERVAL_MIN

func _spawn_forest_event(_region_id: int) -> void:
	var events := ["herb_boom", "wolf_pack", "deer_spawn"]
	var event: String = events[rng.randi_range(0, events.size() - 1)]
	if event == "herb_boom":
		_spawn_resource("herb1", 3)
	elif event == "wolf_pack":
		for i in 2 + int(rng.randf() * 2.0):
			_spawn_enemy("wolf", 1)
	elif event == "deer_spawn":
		_spawn_enemy("deer", 1)

func _spawn_plains_event(_region_id: int) -> void:
	var events := ["herb_spawn", "merchant_caravan", "treasure_chest"]
	var event: String = events[rng.randi_range(0, events.size() - 1)]
	if event == "herb_spawn":
		_spawn_resource("herb1", 2)
	elif event == "merchant_caravan":
		toast_requested.emit("Merchant caravan arrived!")
	elif event == "treasure_chest":
		_spawn_resource("gold", 1)

func _spawn_mountains_event(_region_id: int) -> void:
	var events := ["ore_vein", "goat_spawn", "rockslide"]
	var event: String = events[rng.randi_range(0, events.size() - 1)]
	if event == "ore_vein":
		_spawn_resource("iron_ore", 2)
	elif event == "goat_spawn":
		_spawn_enemy("goat", 1)
	elif event == "rockslide":
		_spawn_resource("rock", 3 + int(rng.randf() * 3.0))

func _spawn_desert_event(_region_id: int) -> void:
	var events := ["herb3_spawn", "bandit_ambush", "mirage"]
	var event: String = events[rng.randi_range(0, events.size() - 1)]
	if event == "herb3_spawn":
		_spawn_resource("herb3", 2)
	elif event == "bandit_ambush":
		for i in 2 + int(rng.randf() * 2.0):
			_spawn_enemy("bandit", 1)
	elif event == "mirage":
		toast_requested.emit("Mirage observed! No combat.")

func _spawn_ice_event(_region_id: int) -> void:
	var events := ["ice_shard_spawn", "trapped_fox", "blizzard"]
	var event: String = events[rng.randi_range(0, events.size() - 1)]
	if event == "ice_shard_spawn":
		_spawn_resource("ice_shard", 2)
	elif event == "trapped_fox":
		_spawn_enemy("fox", 1)
	elif event == "blizzard":
		toast_requested.emit("Blizzard approaching! Movement speed reduced.")

func _spawn_swamp_event(_region_id: int) -> void:
	var events := ["mud_spawn", "poison_gas", "herb5_spawn"]
	var event: String = events[rng.randi_range(0, events.size() - 1)]
	if event == "mud_spawn":
		_spawn_resource("mud", 2)
	elif event == "poison_gas":
		toast_requested.emit("Poison gas area! Damage over time.")
	elif event == "herb5_spawn":
		_spawn_resource("herb5", 2)
