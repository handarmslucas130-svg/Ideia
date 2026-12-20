class_name World
extends Node2D
## Mundo do jogo: mapa tile-based, jogador, inimigos, NPCs, baús, santuários,
## loot, efeitos, missão e chefe.

const ItemDB = preload("res://scripts/game/item_db.gd")
const QuestDB = preload("res://scripts/game/quest_db.gd")

signal player_died
signal victory
signal toast_event(text: String)

const TILE := 64
const MAP_W := 64
const MAP_H := 44
const QUEST_TARGET := 8
const SHRINE_TOTAL := 3

const SPAWN_TILE := Vector2i(32, 30)
const ELDER_TILE := Vector2i(29, 26)
const MERCHANT_TILE := Vector2i(35, 26)
## Praça central de serviços ao redor do Ancião (tiles 21..41 x 19..32).
const PLAZA_TILES := Rect2i(21, 19, 21, 14)
## Área mantida livre de árvores, rochas e inimigos para comportar a praça.
const PLAZA_CLEAR_RECT := Rect2(1312.0, 1104.0, 1408.0, 1120.0)
const FOUNTAIN_TILE := Vector2(32.5, 27.2)
const LAMP_TILES := [Vector2(21.7, 21.0), Vector2(28.0, 22.4), Vector2(34.0, 22.4), Vector2(40.3, 21.2), Vector2(21.7, 27.6), Vector2(40.3, 26.9)]
const BENCH_TILES := [Vector2(30.5, 28.0), Vector2(34.6, 28.0)]
## Estruturas da praça: todas ficam ao redor do Ancião e abrem telas existentes.
const STRUCTURE_DEFS := [
	{"id": "tower", "title_key": "hub_tower_name", "desc_key": "hub_tower_desc", "texture": "res://assets/sprites/structures/tower.png", "tile": Vector2(23.5, 20.0), "hit_offset": Vector2(0, 84), "hit_radius": 46.0, "interact_offset": Vector2(0, 104), "interact_radius": 118.0, "sign_offset": Vector2(-92, 108), "prompt_offset": Vector2(0, 28)},
	{"id": "team", "title_key": "hub_team_name", "desc_key": "hub_team_desc", "texture": "res://assets/sprites/structures/team_hall.png", "tile": Vector2(27.0, 20.0), "hit_offset": Vector2(0, 54), "hit_radius": 50.0, "interact_offset": Vector2(0, 82), "interact_radius": 110.0, "sign_offset": Vector2(92, 100), "prompt_offset": Vector2(0, 16)},
	{"id": "portal", "title_key": "hub_portal_name", "desc_key": "hub_portal_desc", "texture": "res://assets/sprites/structures/dungeon_portal.png", "tile": Vector2(31.0, 20.0), "hit_offset": Vector2(0, 68), "hit_radius": 44.0, "interact_offset": Vector2(0, 104), "interact_radius": 120.0, "sign_offset": Vector2(106, 110), "prompt_offset": Vector2(0, -92), "portal": true, "sign": "portal"},
	{"id": "arena", "title_key": "hub_arena_name", "desc_key": "hub_arena_desc", "texture": "res://assets/sprites/structures/arena.png", "tile": Vector2(36.0, 19.5), "hit_offset": Vector2(0, 56), "hit_radius": 76.0, "interact_offset": Vector2(0, 112), "interact_radius": 122.0, "sign_offset": Vector2(-152, 104), "prompt_offset": Vector2(0, 8)},
	{"id": "heroes", "title_key": "hub_heroes_name", "desc_key": "hub_heroes_desc", "texture": "res://assets/sprites/structures/hero_hall.png", "tile": Vector2(22.0, 25.0), "hit_offset": Vector2(0, 52), "hit_radius": 50.0, "interact_offset": Vector2(0, 82), "interact_radius": 112.0, "sign_offset": Vector2(-84, 108), "prompt_offset": Vector2(0, 18), "sign": "hall"},
	{"id": "market", "title_key": "hub_market_name", "desc_key": "hub_market_desc", "texture": "res://assets/sprites/structures/market.png", "tile": Vector2(39.5, 24.5), "hit_offset": Vector2(0, 44), "hit_radius": 52.0, "interact_offset": Vector2(0, 70), "interact_radius": 110.0, "sign_offset": Vector2(-112, 86), "prompt_offset": Vector2(0, 4)},
	{"id": "achievements", "title_key": "hub_achievements_name", "desc_key": "hub_achievements_desc", "texture": "res://assets/sprites/structures/achievements_shrine.png", "tile": Vector2(23.0, 29.0), "hit_offset": Vector2(0, 56), "hit_radius": 40.0, "interact_offset": Vector2(0, 76), "interact_radius": 98.0, "sign_offset": Vector2(64, 88), "prompt_offset": Vector2(0, 10)},
	{"id": "ranking", "title_key": "hub_ranking_name", "desc_key": "hub_ranking_desc", "texture": "res://assets/sprites/structures/ranking_obelisk.png", "tile": Vector2(39.5, 28.5), "hit_offset": Vector2(0, 50), "hit_radius": 36.0, "interact_offset": Vector2(0, 64), "interact_radius": 94.0, "sign_offset": Vector2(60, 80), "prompt_offset": Vector2(0, 8)},
	{"id": "options", "title_key": "hub_options_name", "desc_key": "hub_options_desc", "texture": "res://assets/sprites/structures/options_kiosk.png", "tile": Vector2(36.5, 31.0), "hit_offset": Vector2(0, 52), "hit_radius": 40.0, "interact_offset": Vector2(0, 66), "interact_radius": 96.0, "sign_offset": Vector2(-68, 86), "prompt_offset": Vector2(0, 10)},
	{"id": "credits", "title_key": "hub_credits_name", "desc_key": "hub_credits_desc", "texture": "res://assets/sprites/structures/credits_monument.png", "tile": Vector2(26.5, 31.0), "hit_offset": Vector2(0, 52), "hit_radius": 42.0, "interact_offset": Vector2(0, 66), "interact_radius": 96.0, "sign_offset": Vector2(72, 84), "prompt_offset": Vector2(0, 10)},
	{"id": "postgame", "title_key": "hub_postgame_name", "desc_key": "hub_postgame_desc", "texture": "res://assets/sprites/structures/postgame_altar.png", "tile": Vector2(29.5, 31.5), "hit_offset": Vector2(0, 44), "hit_radius": 44.0, "interact_offset": Vector2(0, 60), "interact_radius": 98.0, "sign_offset": Vector2(-68, 84), "prompt_offset": Vector2(0, 8), "flame": true, "pulse": true},
]
const CASTLE_TILE := Vector2i(54, 4)
const BOSS_TILE := Vector2i(54, 10)
const SHRINE_TILES := [Vector2i(10, 8), Vector2i(58, 34), Vector2i(9, 40)]
## Region constants for world expansion
const REGION_WORLD := Vector2i(MAP_W, MAP_H)
const REGION_BASE := Vector2i(0, 0)  # mapa base original (castelo, lago, bosque)
const REGION_FOREST := Vector2i(0, MAP_H)  # floresta adjacente
const REGION_PLAINS := Vector2i(MAP_W, MAP_H)  # planícies adjacente
const REGION_MOUNTAINS := Vector2i(MAP_W * 2, MAP_H)  # montanhas adjacente
const REGION_DESERT := Vector2i(MAP_W * 3, MAP_H)  # deserto adjacente
const REGION_ICE := Vector2i(MAP_W * 4, MAP_H)  # região congelada adjacente
const REGION_SWAMP := Vector2i(MAP_W * 5, MAP_H)  # pântano adjacente
## Modos especiais: cada um ocupa uma faixa dedicada do mapa (linha 2).
const REGION_DUNGEON := Vector2i(0, MAP_H * 2)  # masmorra dedicada
const REGION_ARENA := Vector2i(MAP_W, MAP_H * 2)  # arena dedicada
const REGION_TOWER := Vector2i(MAP_W * 2, MAP_H * 2)  # torre dos desafios dedicada

## ----- Expansão: regiões jogáveis, marcos, recursos, endgame
const REGION_TOTAL := 6
const REGION_KILLS_TO_UNLOCK := 8
## Portais para as regiões no mapa base (tiles).
const REGION_PORTAL_TILES := {1: Vector2i(32, 41), 2: Vector2i(61, 20), 3: Vector2i(46, 41), 4: Vector2i(34, 2), 5: Vector2i(2, 20), 6: Vector2i(2, 41)}
const REGION_BIOME := {1: "forest", 2: "plains", 3: "cave", 4: "ruins", 5: "frozen", 6: "swamp"}
const REGION_FLOOR := {1: 7, 2: 1, 3: 4, 4: 6, 5: 4, 6: 7}
const REGION_FLOOR_ALT := {1: 0, 2: 0, 3: 5, 4: 2, 5: 3, 6: 6}
const REGION_WORLD_BOSS := {1: "troll", 2: "golem", 3: "golem", 4: "demon", 5: "troll", 6: "demon"}
const REGION_RESOURCES := {
	1: ["wood", "herb1", "wood", "herb2"],
	2: ["herb1", "wood", "stone"],
	3: ["iron_ore", "stone", "iron_ore"],
	4: ["sand", "copper_ore", "herb3"],
	5: ["ice_shard", "herb4", "ice_shard"],
	6: ["mud", "herb2", "herb5"],
}
const LANDMARK_KINDS := ["town", "temple", "gate", "cave", "ruin", "secret"]
const LANDMARK_NAMES := {"town": "lm_town", "temple": "lm_temple", "gate": "lm_gate", "cave": "lm_cave", "ruin": "lm_ruin", "secret": "lm_secret"}
const REGION_SURVIVAL_UNLOCK := 1
const INFINITE_TOWER_MAX_LEVEL := 80

## Posições de portais entre regiões (tiles)
const PORTAL_FOREST := Vector2i(32, MAP_H - 4)
const PORTAL_PLAINS := Vector2i(MAP_W - 4, 30)
const PORTAL_MOUNTAINS := Vector2i(32, 30)
const PORTAL_DESERT := Vector2i(MAP_W + 4, 30)
const PORTAL_ICE := Vector2i(MAP_W * 2 + 4, 30)
const PORTAL_SWAMP := Vector2i(MAP_W * 3 + 4, 30)

## Posições de saída de dungeon (retorno ao mapa de origem)
const DUNGEON_RETURN_X := 32
const DUNGEON_RETURN_Y := 30

## Indice da região atual
var current_region := REGION_BASE

## Parallax global por região
var region_parallax_scales: Dictionary = {
	REGION_BASE: Vector2(0.2, 0.2),
	REGION_FOREST: Vector2(0.15, 0.15),
	REGION_PLAINS: Vector2(0.25, 0.25),
	REGION_MOUNTAINS: Vector2(0.3, 0.3),
	REGION_DESERT: Vector2(0.35, 0.35),
	REGION_ICE: Vector2(0.4, 0.4),
	REGION_SWAMP: Vector2(0.25, 0.25),
	REGION_DUNGEON: Vector2(0.1, 0.1),
	REGION_ARENA: Vector2(0.2, 0.2),
	REGION_TOWER: Vector2(0.15, 0.15),
}

## Inimigos por região (chance de spawn por nível)
const ENEMY_CHANCE_FOREST := 0.3
const ENEMY_CHANCE_PLAINS := 0.25
const ENEMY_CHANCE_MOUNTAINS := 0.2
const ENEMY_CHANCE_DESERT := 0.15
const ENEMY_CHANCE_ICE := 0.1
const ENEMY_CHANCE_SWAMP := 0.2

## Textos de região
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

## Música por região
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

## Parallax: 3 camadas de fundo entre o tilemap (z -5) e as entidades (z 1).
## Cada uma acompanha a câmera com uma velocidade diferente (scroll_scale).
const PARALLAX_DEFS := [
	{"name": "ParallaxFar", "tex": "res://assets/parallax/far_haze.png", "scroll": Vector2(0.2, 0.2), "z": -4},
	{"name": "ParallaxMid", "tex": "res://assets/parallax/mid_shade.png", "scroll": Vector2(0.45, 0.45), "z": -3},
	{"name": "ParallaxNear", "tex": "res://assets/parallax/near_mist.png", "scroll": Vector2(0.75, 0.75), "z": -2},
]
const PARALLAX_TILE := 1024.0
const CHEST_TILES := [Vector2i(24, 18), Vector2i(40, 20), Vector2i(50, 26), Vector2i(18, 36), Vector2i(55, 38), Vector2i(44, 12)]

var data: Dictionary = {}
var player: Player = null
var tiles: TileMapLayer = null
var entities: Node2D = null
var enemies: Array = []
var npcs: Array = []
var chests: Array = []
var structures: Array = []
var structure_by_id: Dictionary = {}
var team_ids: Array = []
var shrines: Array = []
var pickups: Array = []
var damage_numbers: Array = []
var fx_list: Array = []
## VFX de habilidades ativos (SkillVfx). Limite para não travar no Android.
const MAX_VFX := 10
var vfx_nodes: Array = []
var vfx_spawned_total := 0

## 12 biomas temáticos: cada um tem o seu conjunto de monstros (ver Enemy).
const BIOME_POOLS := {
	"plains": [["slime", 0.35], ["wolf", 0.4], ["goblin", 0.25]],
	"forest": [["goblin", 0.35], ["wolf", 0.35], ["spider", 0.3]],
	"cave": [["goblin", 0.3], ["spider", 0.4], ["golem", 0.3]],
	"dungeon": [["skeleton", 0.4], ["zombie", 0.3], ["corrupted_knight", 0.3]],
	"graveyard": [["zombie", 0.45], ["skeleton", 0.35], ["wraith", 0.2]],
	"ruins": [["golem", 0.4], ["skeleton", 0.35], ["corrupted_knight", 0.25]],
	"castle": [["corrupted_knight", 0.4], ["orc", 0.35], ["skeleton", 0.25]],
	"frozen": [["wolf", 0.35], ["ice_elemental", 0.5], ["troll", 0.15]],
	"volcanic": [["fire_elemental", 0.5], ["demon", 0.35], ["dragon", 0.15]],
	"swamp": [["slime", 0.4], ["zombie", 0.35], ["spider", 0.25]],
	"shadow": [["wraith", 0.4], ["demon", 0.35], ["corrupted_knight", 0.25]],
	"boss": [["troll", 0.35], ["dragon", 0.65]],
}
const BIOME_ORDER := ["plains", "forest", "cave", "dungeon", "graveyard", "ruins", "castle", "frozen", "volcanic", "swamp", "shadow", "boss"]
## Minibosses de dungeon por bioma (o chefe principal continua a ser o "boss").
const DUNGEON_MINIBOSS := ["corrupted_knight", "golem", "troll", "demon", "dragon"]
var parallax_layers: Array = []

var rng := RandomNumberGenerator.new()
var map_seed := 20261218
var world_px := Vector2(MAP_W * TILE, MAP_H * TILE)
var camera: Camera2D = null
var clock := 0.0
var shake_t := 0.0
var shake_amp := 0.0

var quest_state := 0  # 0 = não aceita, 1 = ativa, 2 = concluída
var quest_kills := 0
var kills := 0
var shrines_found := 0
var boss_defeated := false
var boss: Enemy = null
var finished := false
var summon_t := 0.0
var summon_power := 0.0
var summon_tick := 0.0

var _autosave_t := 0.0
var _water_cells: Dictionary = {}
var _reserved: Array = []


func setup(char_id: int, saved: Dictionary = {}) -> void:
	data = GameData.get_character(char_id)
	rng.seed = map_seed
	_build_tiles()
	_build_parallax()
	entities = Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)
	_build_reserved()
	_spawn_objects()
	_spawn_structures()
	_spawn_enemies()

	player = Player.new()
	player.world = self
	entities.add_child(player)
	player.setup(data, saved)
	player.global_position = cell_center(SPAWN_TILE.x, SPAWN_TILE.y)
	if saved.has("pos") and typeof(saved["pos"]) == TYPE_ARRAY and (saved["pos"] as Array).size() >= 2:
		player.global_position = Vector2(float(saved["pos"][0]), float(saved["pos"][1]))
	player.died.connect(_on_player_died)

	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(world_px.x)
	camera.limit_bottom = int(world_px.y)
	camera.zoom = Vector2(1.15, 1.15)
	player.add_child(camera)
	camera.make_current()

	_connect_region_manager()
	_restore(saved)
	_resume_active_mode()
	AudioManager.play_music(_current_region_music())


func cell_center(tx: float, ty: float) -> Vector2:
	return Vector2((tx + 0.5) * TILE, (ty + 0.5) * TILE)


# ------------------------------------------------------------------ mapa
func _make_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/tiles/tileset.png")
	src.texture_region_size = Vector2i(TILE, TILE)
	for i in range(8):
		src.create_tile(Vector2i(i % 4, i / 4))
	ts.add_source(src, 0)
	return ts


func _build_tiles() -> void:
	tiles = TileMapLayer.new()
	tiles.tile_set = _make_tileset()
	tiles.z_index = -5
	add_child(tiles)
	_generate_map()


func _build_parallax() -> void:
	## Camadas tileáveis 1024x1024 repetidas ao redor da câmera. O Parallax2D
	## desloca o conteúdo em (1 - scroll_scale) vezes o movimento da câmera:
	## 0.2 = quase parada (distante), 0.75 = quase acompanha o chão (próxima).
	parallax_layers.clear()
	for d in PARALLAX_DEFS:
		if not ResourceLoader.exists(str(d["tex"])):
			continue
		var layer := Parallax2D.new()
		layer.name = str(d["name"])
		layer.scroll_scale = d["scroll"]
		layer.repeat_size = Vector2(PARALLAX_TILE, PARALLAX_TILE)
		layer.repeat_times = 8
		layer.z_index = int(d["z"])
		layer.z_as_relative = false
		var spr := Sprite2D.new()
		spr.name = "Layer"
		spr.texture = load(str(d["tex"]))
		spr.centered = false
		layer.add_child(spr)
		add_child(layer)
		parallax_layers.append(layer)


func _set_tile(tx: int, ty: int, idx: int) -> void:
	if tx < 0 or ty < 0 or tx >= MAP_W or ty >= MAP_H:
		return
	tiles.set_cell(Vector2i(tx, ty), 0, Vector2i(idx % 4, idx / 4))


func _generate_map() -> void:
	_water_cells.clear()
	# base: grama e variações
	for y in range(MAP_H):
		for x in range(MAP_W):
			_set_tile(x, y, 1 if rng.randf() < 0.16 else 0)
	# lago a oeste
	var lake := Vector2i(12, 23)
	for y in range(lake.y - 6, lake.y + 7):
		for x in range(lake.x - 8, lake.x + 9):
			var dx := float(x - lake.x) / 8.0
			var dy := float(y - lake.y) / 6.0
			if dx * dx + dy * dy <= 1.0:
				_set_tile(x, y, 3)
				_water_cells[Vector2i(x, y)] = true
	# bosque a sudoeste
	for i in range(90):
		var bx := rng.randi_range(2, 18)
		var by := rng.randi_range(29, MAP_H - 3)
		if _water_cells.has(Vector2i(bx, by)) or _water_cells.has(Vector2i(bx + 1, by)) or _water_cells.has(Vector2i(bx, by + 1)):
			continue
		_set_tile(bx, by, 7)
		if rng.randf() < 0.5:
			_set_tile(bx + 1, by, 7)
	# praia ao redor do lago
	for y in range(lake.y - 7, lake.y + 8):
		for x in range(lake.x - 9, lake.x + 10):
			if _water_cells.has(Vector2i(x, y)):
				continue
			var dx := float(x - lake.x) / 9.0
			var dy := float(y - lake.y) / 7.0
			if dx * dx + dy * dy <= 1.0 and rng.randf() < 0.8:
				_set_tile(x, y, 6)
	# pátio do castelo (nordeste)
	for y in range(2, 13):
		for x in range(46, 62):
			_set_tile(x, y, 4 if (x + y) % 5 != 0 else 5)
	# caminhos de terra
	var targets: Array = [ELDER_TILE, MERCHANT_TILE, CASTLE_TILE + Vector2i(0, 8),
		SHRINE_TILES[0], SHRINE_TILES[1], SHRINE_TILES[2],
		CHEST_TILES[0], CHEST_TILES[1], CHEST_TILES[2],
		CHEST_TILES[3], CHEST_TILES[4], CHEST_TILES[5]]
	for t in targets:
		_carve_path(SPAWN_TILE, t, 2)
	_build_plaza()


func _build_plaza() -> void:
	## Piso de pedra da praça central, com borda, anel ao redor da fonte e
	## faixas de acesso ligando o portal sul (spawn) ao Ancião e às estruturas.
	var r := PLAZA_TILES
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if _water_cells.has(Vector2i(x, y)):
				continue
			var edge := x == r.position.x or y == r.position.y or x == r.end.x - 1 or y == r.end.y - 1
			var idx := 4
			var dx := float(x) - FOUNTAIN_TILE.x
			var dy := float(y) - FOUNTAIN_TILE.y
			var dist := sqrt(dx * dx + dy * dy)
			if edge or (dist >= 3.6 and dist <= 4.4):
				idx = 5
			elif (x + y) % 9 == 0 and dist > 4.8:
				idx = 5
			# faixa central que preserva o caminho do portal sul até o Ancião
			if x >= 31 and x <= 33 and y >= 29:
				idx = 5 if edge else 4
			_set_tile(x, y, idx)
	# caminhos de pedra do spawn até as entradas das estruturas do norte
	for target in [Vector2i(24, 23), Vector2i(27, 22), Vector2i(31, 22), Vector2i(36, 22)]:
		_carve_path(Vector2i(32, 28), target, 4)


func _carve_path(a: Vector2i, b: Vector2i, tile_idx: int = 2) -> void:
	var x := a.x
	var y := a.y
	while x != b.x:
		x += signi(b.x - x)
		_carve_cell(x, y, tile_idx)
	while y != b.y:
		y += signi(b.y - y)
		_carve_cell(x, y, tile_idx)


func _carve_cell(x: int, y: int, tile_idx: int) -> void:
	if x < 1 or y < 1 or x >= MAP_W - 1 or y >= MAP_H - 1:
		return
	if _water_cells.has(Vector2i(x, y)):
		return
	_set_tile(x, y, tile_idx)


# ------------------------------------------------------------------ objetos
func _build_reserved() -> void:
	_reserved = [
		cell_center(SPAWN_TILE.x, SPAWN_TILE.y),
		cell_center(ELDER_TILE.x, ELDER_TILE.y),
		cell_center(MERCHANT_TILE.x, MERCHANT_TILE.y),
		cell_center(CASTLE_TILE.x, CASTLE_TILE.y),
		cell_center(BOSS_TILE.x, BOSS_TILE.y),
	]
	for t in SHRINE_TILES:
		_reserved.append(cell_center(t.x, t.y))
	for t in CHEST_TILES:
		_reserved.append(cell_center(t.x, t.y))
	for rid in REGION_PORTAL_TILES:
		var ptile: Vector2i = REGION_PORTAL_TILES[rid]
		_reserved.append(cell_center(ptile.x, ptile.y))


func _is_reserved(pos: Vector2, radius: float) -> bool:
	if PLAZA_CLEAR_RECT.has_point(pos):
		return true
	for r in _reserved:
		if pos.distance_to(r) < radius:
			return true
	return false


func _add_sprite_texture(path: String, pos: Vector2, scale_val: float, parent: Node = null) -> Sprite2D:
	var spr := Sprite2D.new()
	if ResourceLoader.exists(path):
		spr.texture = load(path)
	spr.scale = Vector2(scale_val, scale_val)
	spr.position = pos
	if parent != null:
		parent.add_child(spr)
	return spr


func _add_static(tex_path: String, pos: Vector2, radius: float, scale_val: float = 1.0) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = pos
	body.z_index = 1
	var spr := _add_sprite_texture(tex_path, Vector2.ZERO, scale_val, body)
	spr.name = "Sprite"
	if radius > 0.0:
		var col := CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = radius
		col.shape = shape
		body.add_child(col)
	entities.add_child(body)
	_base_entity_nodes.append(body)
	return body


func _add_decoration(tex_path: String, pos: Vector2, scale_val: float = 1.0) -> Node2D:
	var node := Node2D.new()
	node.position = pos
	node.z_index = 1
	_add_sprite_texture(tex_path, Vector2.ZERO, scale_val, node)
	entities.add_child(node)
	_base_entity_nodes.append(node)
	return node


func _add_npc(kind: String, tex_path: String, pos: Vector2, label_text: String) -> void:
	var node := Node2D.new()
	node.position = pos
	node.z_index = 1
	_add_sprite_texture(tex_path, Vector2.ZERO, 1.0, node)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.position = Vector2(-60.0, -54.0)
	lbl.size = Vector2(120.0, 18.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.75))
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
	lbl.add_theme_constant_override("outline_size", 4)
	node.add_child(lbl)
	entities.add_child(node)
	_base_entity_nodes.append(node)
	npcs.append({"kind": kind, "pos": pos, "node": node})


func _spawn_objects() -> void:
	# castelo
	_add_static("res://assets/sprites/objects/castle.png", cell_center(CASTLE_TILE.x, CASTLE_TILE.y), 95.0, 1.0)
	# NPCs
	_add_npc("elder", "res://assets/sprites/objects/npc_elder.png", cell_center(ELDER_TILE.x, ELDER_TILE.y), Loc.t("elder_name"))
	_add_npc("merchant", "res://assets/sprites/objects/npc_merchant.png", cell_center(MERCHANT_TILE.x, MERCHANT_TILE.y), Loc.t("merchant_name"))
	# santuários
	for t in SHRINE_TILES:
		var pos := cell_center(t.x, t.y)
		var node := _add_static("res://assets/sprites/objects/shrine.png", pos, 26.0, 1.0)
		shrines.append({"pos": pos, "found": false, "node": node})
	# baús
	for t in CHEST_TILES:
		var pos := cell_center(t.x, t.y)
		var node := _add_decoration("res://assets/sprites/objects/chest.png", pos, 0.9)
		chests.append({"pos": pos, "opened": false, "node": node})
	# árvores e rochas decorativas (com colisão)
	var tree_tex := "res://assets/sprites/objects/tree.png"
	var rock_tex := "res://assets/sprites/objects/rock.png"
	var placed := 0
	var guard := 0
	while placed < 95 and guard < 900:
		guard += 1
		var tx := rng.randi_range(1, MAP_W - 2)
		var ty := rng.randi_range(1, MAP_H - 2)
		if _water_cells.has(Vector2i(tx, ty)):
			continue
		var pos := cell_center(tx, ty)
		if _is_reserved(pos, 150.0):
			continue
		if rng.randf() < 0.72:
			_add_static(tree_tex, pos, 16.0, 0.9)
		else:
			_add_static(rock_tex, pos, 20.0, 0.9)
		placed += 1
	# portais para as regiões do mundo (visíveis só no mapa base)
	for rid in REGION_PORTAL_TILES:
		var ptile: Vector2i = REGION_PORTAL_TILES[rid]
		var portal_pos := cell_center(ptile.x, ptile.y)
		var pnode := _add_decoration("res://assets/sprites/structures/portal_energy.png", portal_pos, 0.7)
		var plbl := Label.new()
		plbl.text = Loc.t("region_%d" % rid)
		plbl.position = Vector2(-90.0, -58.0)
		plbl.size = Vector2(180.0, 18.0)
		plbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plbl.add_theme_font_size_override("font_size", 11)
		plbl.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
		plbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
		plbl.add_theme_constant_override("outline_size", 4)
		pnode.add_child(plbl)


func _spawn_structures() -> void:
	## Praça central: estruturas interativas, fonte e objetos decorativos.
	structures.clear()
	structure_by_id.clear()
	for def in STRUCTURE_DEFS:
		var tile: Vector2 = def["tile"]
		var pos := cell_center(tile.x, tile.y)
		var hs := HubStructure.new()
		hs.name = "Hub_" + str(def["id"])
		entities.add_child(hs)
		var d: Dictionary = (def as Dictionary).duplicate()
		d["title"] = Loc.t(str(def["title_key"]))
		d["desc"] = Loc.t(str(def["desc_key"]))
		hs.configure(d, pos)
		structures.append(hs)
		structure_by_id[hs.structure_id] = hs
		_base_entity_nodes.append(hs)

	# fonte central (com colisão no tanque)
	var fountain_pos := cell_center(FOUNTAIN_TILE.x, FOUNTAIN_TILE.y)
	var fountain_body := StaticBody2D.new()
	fountain_body.name = "Fountain"
	fountain_body.position = fountain_pos
	fountain_body.z_index = 1
	_add_sprite_texture("res://assets/sprites/structures/fountain.png", Vector2.ZERO, 1.0, fountain_body)
	var fcol := CollisionShape2D.new()
	var fshape := CircleShape2D.new()
	fshape.radius = 42.0
	fcol.shape = fshape
	fcol.position = Vector2(0, 26)
	fountain_body.add_child(fcol)
	entities.add_child(fountain_body)
	_base_entity_nodes.append(fountain_body)

	# iluminação e bancos
	for t in LAMP_TILES:
		_add_decoration("res://assets/sprites/structures/lamp_post.png", cell_center(t.x, t.y), 1.0)
	for t in BENCH_TILES:
		_add_decoration("res://assets/sprites/structures/bench.png", cell_center(t.x, t.y), 1.0)


# ------------------------------------------------------------------ inimigos
func _spawn_enemies() -> void:
	var spawn_pos := cell_center(SPAWN_TILE.x, SPAWN_TILE.y)
	var castle_pos := cell_center(CASTLE_TILE.x, CASTLE_TILE.y)
	var count := 0
	var guard := 0
	while count < 26 and guard < 800:
		guard += 1
		var tx := rng.randi_range(2, MAP_W - 3)
		var ty := rng.randi_range(2, MAP_H - 3)
		if _water_cells.has(Vector2i(tx, ty)):
			continue
		var pos := cell_center(tx, ty)
		if pos.distance_to(spawn_pos) < 420.0:
			continue
		if pos.distance_to(castle_pos) < 300.0:
			continue
		if _is_reserved(pos, 90.0):
			continue
		var lvl := clampi(1 + int(pos.distance_to(spawn_pos) / 420.0), 1, 8)
		var biome := "plains"
		var r := rng.randf()
		if lvl >= 7 and r < 0.18:
			biome = str(["volcanic", "shadow", "frozen", "ruins"][rng.randi_range(0, 3)])
		elif lvl >= 5 and r < 0.48:
			biome = str(["castle", "graveyard", "cave", "frozen", "volcanic"][rng.randi_range(0, 4)])
		elif lvl >= 3 and r < 0.72:
			biome = str(["forest", "cave", "ruins", "graveyard", "swamp"][rng.randi_range(0, 4)])
		else:
			biome = str(["plains", "forest", "swamp"][rng.randi_range(0, 2)])
		spawn_enemy(get_enemy_for_biome(biome), lvl, pos, biome)
		count += 1
	# chefe no pátio do castelo (não volta depois de derrotado)
	if not boss_defeated:
		spawn_enemy("boss", 1, cell_center(BOSS_TILE.x, BOSS_TILE.y))


func spawn_enemy(kind: String, lvl: int, pos: Vector2, biome: String = "", rarity: String = "normal") -> Enemy:
	var e := Enemy.new()
	e.world = self
	e.setup(kind, lvl, biome, rarity)
	entities.add_child(e)
	e.global_position = pos
	enemies.append(e)
	if kind == "boss":
		boss = e
	return e


func clamp_enemy(e: Enemy) -> void:
	e.global_position.x = clampf(e.global_position.x, 24.0, world_px.x - 24.0)
	e.global_position.y = clampf(e.global_position.y, 24.0, world_px.y - 24.0)


# ------------------------------------------------------------------ loop
func _process(delta: float) -> void:
	if player == null:
		return
	clock += delta
	if not finished and not player.dead:
		_autosave_t += delta
		if _autosave_t >= 20.0:
			_autosave_t = 0.0
			SaveManager.save_game(build_save())
	if shake_t > 0.0:
		shake_t -= delta
		if camera != null:
			camera.offset = Vector2(rng.randf_range(-shake_amp, shake_amp), rng.randf_range(-shake_amp, shake_amp))
	elif camera != null and camera.offset != Vector2.ZERO:
		camera.offset = Vector2.ZERO

	if player.gold >= 100:
		_unlock("ach_rich")

	_update_structure_prompts()
	_update_pickups(delta)
	_update_shrines()
	_update_summon(delta)
	_update_damage_numbers(delta)
	_update_fx(delta)
	if active_region > 0 and active_mode == "none" and not finished and not player.dead:
		_update_resources(delta)
		_update_escort(delta)
		if is_instance_valid(RegionManager):
			RegionManager._check_random_events(delta)
	if active_dungeon >= 0 and active_mode == "dungeon":
		_update_traps(delta)

	if boss != null and is_instance_valid(boss) and boss.alive and not finished:
		if player.global_position.distance_to(boss.global_position) < 800.0:
			if AudioManager.music_name != "boss":
				AudioManager.play_music("boss")
		elif AudioManager.music_name == "boss":
			AudioManager.play_music(_current_region_music())
	if active_mode != "none" and AudioManager.music_name == "boss" and (boss == null or not is_instance_valid(boss) or not boss.alive):
		AudioManager.play_music(_current_region_music())


func start_shake(amp: float, time: float) -> void:
	if not bool(SaveManager.settings.get("shake", true)):
		return
	shake_amp = maxf(shake_amp, amp)
	shake_t = maxf(shake_t, time)


func _spawn_fx_ring(pos: Vector2, radius: float, color: Color, dur: float) -> void:
	var ring := FxRing.new()
	ring.radius = radius
	ring.color = color
	ring.position = pos
	ring.z_index = 4
	add_child(ring)
	fx_list.append({"node": ring, "t": 0.0, "dur": dur})

func spawn_particles(pos: Vector2, amount: int = 16, color: Color = Color(1.0, 0.9, 0.5), speed: float = 140.0, lifetime: float = 0.45, gravity: Vector2 = Vector2(0.0, 120.0)) -> void:
	var p := CPUParticles2D.new()
	p.name = "Particles"
	p.position = pos
	p.z_index = 5
	p.one_shot = true
	p.emitting = true
	p.amount = maxi(4, amount)
	p.lifetime = lifetime
	p.explosiveness = 1.0
	p.spread = 180.0
	p.direction = Vector2(0.0, -1.0)
	p.initial_velocity_min = speed * 0.45
	p.initial_velocity_max = speed
	p.gravity = gravity
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	p.color = color
	add_child(p)
	p.finished.connect(p.queue_free)


func spawn_hit_particles(pos: Vector2, color: Color = Color(1.0, 0.85, 0.45)) -> void:
	spawn_particles(pos, 12, color, 150.0, 0.35)


func spawn_damage_number(pos: Vector2, amount: int, is_crit: bool = false, color: Color = Color(1.0, 1.0, 1.0)) -> void:
	if not bool(SaveManager.settings.get("damage_numbers", true)):
		return
	var lbl := Label.new()
	lbl.text = str(amount) + ("!" if is_crit else "")
	lbl.add_theme_font_size_override("font_size", 22 if is_crit else 16)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.position = pos + Vector2(-8.0, -18.0)
	lbl.z_index = 10
	add_child(lbl)
	damage_numbers.append({"node": lbl, "t": 0.0})


func _update_damage_numbers(delta: float) -> void:
	for d in damage_numbers.duplicate():
		var node = d["node"]
		if node == null or not is_instance_valid(node):
			damage_numbers.erase(d)
			continue
		d["t"] = float(d["t"]) + delta
		node.position.y -= 46.0 * delta
		node.modulate.a = clampf(1.0 - float(d["t"]) / 0.8, 0.0, 1.0)
		if float(d["t"]) >= 0.8:
			node.queue_free()
			damage_numbers.erase(d)


func _update_fx(delta: float) -> void:
	for f in fx_list.duplicate():
		var node = f["node"]
		if node == null or not is_instance_valid(node):
			fx_list.erase(f)
			continue
		f["t"] = float(f["t"]) + delta
		node.modulate.a = clampf(1.0 - float(f["t"]) / float(f["dur"]), 0.0, 1.0)
		if float(f["t"]) >= float(f["dur"]):
			node.queue_free()
			fx_list.erase(f)


# ------------------------------------------------------------------ loot
func spawn_pickup(kind: String, pos: Vector2, value: int = 0) -> void:
	var node := Node2D.new()
	node.position = pos
	var spr := Sprite2D.new()
	match kind:
		"coin":
			spr.texture = load("res://assets/icons/items/coin.png")
			spr.scale = Vector2(0.55, 0.55)
		"potion":
			spr.texture = load("res://assets/icons/items/potion.png")
			spr.scale = Vector2(0.8, 0.8)
		"crystal":
			spr.texture = load("res://assets/icons/items/crystal.png")
			spr.scale = Vector2(0.8, 0.8)
	node.add_child(spr)
	entities.add_child(node)
	pickups.append({"node": node, "kind": kind, "value": value, "t": 0.0})


func _update_pickups(delta: float) -> void:
	for p in pickups.duplicate():
		var node = p["node"]
		if node == null or not is_instance_valid(node):
			pickups.erase(p)
			continue
		p["t"] = float(p["t"]) + delta
		if player.global_position.distance_to(node.global_position) < 80.0:
			_collect_pickup(p)
			pickups.erase(p)


func _collect_pickup(p: Dictionary) -> void:
	var kind := str(p["kind"])
	var value := int(p["value"])
	match kind:
		"coin":
			player.gold += maxi(1, value)
			emit_signal("toast_event", Loc.t("gold_gain", [value]))
		"potion":
			player.potions += 1
			toast_loc("potion_found")
		"crystal":
			player.gain_xp(25)
			player.gold += 15
			toast_loc("crystal_found")
	AudioManager.play_sfx("coin")
	var node = p["node"]
	spawn_particles(node.global_position if node != null and is_instance_valid(node) else player.global_position, 10, Color(1.0, 0.9, 0.45), 120.0, 0.25)
	if node != null and is_instance_valid(node):
		node.queue_free()
	player.stats_changed.emit()


# ------------------------------------------------------------------ santuários
func _update_shrines() -> void:
	if active_mode != "none" or active_region > 0:
		return
	for i in range(shrines.size()):
		if shrines[i]["found"]:
			continue
		if player.global_position.distance_to(shrines[i]["pos"]) < 85.0:
			_discover_shrine(i)


func _discover_shrine(i: int) -> void:
	if shrines[i]["found"]:
		return
	shrines[i]["found"] = true
	shrines_found += 1
	var node = shrines[i].get("node")
	if node != null and is_instance_valid(node):
		node.queue_free()
		shrines[i]["node"] = null
	player.gain_xp(40)
	player.gold += 20
	toast_loc("shrine_found", [shrines_found])
	AudioManager.play_sfx("levelup")
	_spawn_fx_ring(shrines[i]["pos"], 110.0, Color(0.45, 0.9, 1.0), 0.5)
	spawn_particles(shrines[i]["pos"], 24, Color(0.45, 0.9, 1.0), 160.0, 0.45)
	quest_event("shrine", 1)
	if shrines_found >= SHRINE_TOTAL:
		_unlock("ach_explorer")


# ------------------------------------------------------------------ invocação
func _update_summon(delta: float) -> void:
	if summon_t <= 0.0:
		return
	summon_t -= delta
	summon_tick -= delta
	if summon_tick <= 0.0:
		summon_tick = 0.8
		var origin := player.global_position
		for e in enemies.duplicate():
			if is_instance_valid(e) and e.alive and origin.distance_to(e.global_position) <= 240.0:
				e.take_damage(int(round(summon_power * 0.5)))
		_spawn_fx_ring(origin, 240.0, Color(0.5, 0.9, 1.0, 0.8), 0.3)
		spawn_particles(origin, 12, Color(0.5, 0.9, 1.0), 140.0, 0.25)


# ------------------------------------------------------------------ habilidades
## Ponto de entrada de habilidade: dispara o VFX único do par (personagem, slot)
## e aplica o efeito de jogo no instante do impacto (_apply_skill_effect).
func execute_skill(skill: Dictionary, idx: int) -> void:
	if player == null:
		return
	var stats := player.get_stats()
	var pos := player.global_position
	var dmg := Combat.skill_damage(skill, stats)
	var prof := VfxLibrary.profile(skill, str(player.data.get("classe", "")), int(player.data.get("id", 1)), idx)
	var face: Vector2 = player.facing if player.facing.length() > 0.05 else Vector2.DOWN
	var target := _skill_target_pos(prof, pos, face, skill)
	var cb := Callable(self, "_apply_skill_effect").bind(skill, idx, int(dmg), pos, prof)
	_spawn_skill_vfx(prof, pos, target, face, cb)


func _skill_target_pos(prof: Dictionary, origin: Vector2, facing: Vector2, skill: Dictionary) -> Vector2:
	var tipo := str(skill.get("tipo", "Dano"))
	if tipo == "Dano":
		var best := float(prof.get("range", 420.0))
		var nearest: Enemy = null
		for e in enemies:
			if not is_instance_valid(e) or not e.alive:
				continue
			var d := origin.distance_to(e.global_position)
			if d <= best:
				best = d
				nearest = e
		if nearest != null:
			return nearest.global_position + Vector2(0.0, -18.0)
		return origin + facing.normalized() * minf(110.0, float(prof.get("radius", 96.0)) * 0.8)
	return origin


func _prune_vfx() -> void:
	for i in range(vfx_nodes.size() - 1, -1, -1):
		var n = vfx_nodes[i]
		if not is_instance_valid(n) or n.finished:
			vfx_nodes.remove_at(i)


func active_vfx_count() -> int:
	_prune_vfx()
	return vfx_nodes.size()


func _spawn_skill_vfx(prof: Dictionary, origin: Vector2, target: Vector2, facing: Vector2, callback: Callable) -> SkillVfx:
	_prune_vfx()
	# limite de VFX simultâneos: o mais antigo é resolvido na hora (impacto) e libertado
	while vfx_nodes.size() >= MAX_VFX:
		var oldest = vfx_nodes.pop_front()
		if is_instance_valid(oldest):
			oldest.force_impact()
			oldest.queue_free()
	var vfx := SkillVfx.new()
	vfx.name = "SkillVfx"
	vfx.host = self
	vfx.z_index = 5
	add_child(vfx)
	vfx.global_position = origin
	vfx.setup(prof, origin, target, facing, callback)
	vfx_nodes.append(vfx)
	vfx_spawned_total += 1
	return vfx


func _apply_skill_effect(skill: Dictionary, _idx: int, dmg: int, pos: Vector2, prof: Dictionary) -> void:
	if player == null:
		return
	var stats := player.get_stats()
	var tipo := str(skill.get("tipo", "Dano"))
	match tipo:
		"Dano":
			_damage_nearest(pos, 420.0, dmg, prof)
		"Ultimate":
			_damage_area(pos, 360.0, dmg)
			start_shake(10.0, 0.3)
		"Defesa":
			player.shield_hp = 0.25 * player.max_hp + float(skill.get("poder_base", 10))
			player.shield_t = 6.0
		"Cura":
			var amount_heal := Combat.heal_amount(skill, stats)
			player.heal(amount_heal)
			spawn_damage_number(pos + Vector2(0.0, -40.0), amount_heal, false, Color(0.45, 1.0, 0.55))
		"Mobilidade":
			var dir := player.facing
			if dir.length() < 0.1:
				dir = Vector2.DOWN
			player.global_position += dir.normalized() * 170.0
			player.global_position.x = clampf(player.global_position.x, 24.0, world_px.x - 24.0)
			player.global_position.y = clampf(player.global_position.y, 24.0, world_px.y - 24.0)
			player.invuln_t = 0.5
		"Buff / Passiva":
			player.buff_t = 6.0
		"Controle":
			for e in enemies.duplicate():
				if not is_instance_valid(e) or not e.alive:
					continue
				if pos.distance_to(e.global_position) <= 280.0:
					e.stun(3.0)
					e.take_damage(int(round(dmg * 0.4)))
		"Invocacao", "Invocação":
			summon_t = 6.0
			summon_power = float(dmg)
			summon_tick = 0.0
		_:
			_damage_nearest(pos, 380.0, dmg, prof)


func _damage_nearest(origin: Vector2, radius: float, dmg: int, prof: Dictionary = {}) -> void:
	var nearest: Enemy = null
	var best := radius
	for e in enemies:
		if not is_instance_valid(e) or not e.alive:
			continue
		var d := origin.distance_to(e.global_position)
		if d <= best:
			best = d
			nearest = e
	if nearest != null:
		var is_crit := Combat.roll_crit(player.crit, rng.randf())
		var final_dmg := int(round(float(dmg) * Combat.CRIT_MULTIPLIER)) if is_crit else dmg
		nearest.take_damage(final_dmg, is_crit)
		var hit_col: Color = prof.get("color2", Color(1.0, 0.85, 0.45)) if not prof.is_empty() else Color(1.0, 0.85, 0.45)
		spawn_hit_particles(nearest.global_position + Vector2(0.0, -24.0), hit_col)


func _damage_area(origin: Vector2, radius: float, dmg: int) -> void:
	for e in enemies.duplicate():
		if not is_instance_valid(e) or not e.alive:
			continue
		if origin.distance_to(e.global_position) <= radius:
			e.take_damage(dmg)


func player_basic_attack(dmg: int, is_crit: bool) -> void:
	var origin := player.global_position
	for e in enemies.duplicate():
		if not is_instance_valid(e) or not e.alive:
			continue
		if origin.distance_to(e.global_position) <= 92.0:
			e.take_damage(dmg, is_crit)
	_spawn_fx_ring(origin, 78.0, Color(1.0, 0.95, 0.7, 0.8), 0.18)
	spawn_particles(origin, 10, Color(1.0, 0.95, 0.7, 0.9), 160.0, 0.25)
	AudioManager.play_sfx("hit")


# ------------------------------------------------------------------ eventos
func on_enemy_killed(e: Enemy) -> void:
	enemies.erase(e)
	kills += 1
	if quest_state == 1:
		quest_kills += 1
	if active_dungeon >= 0 and not e.is_boss:
		dungeon_enemies_killed += 1
	player.gain_xp(int(e.xp_reward))
	spawn_pickup("coin", e.global_position, int(e.gold_reward))
	spawn_particles(e.global_position + Vector2(0.0, -20.0), 22, Color(1.0, 0.85, 0.45), 180.0, 0.45)
	if rng.randf() < 0.18:
		spawn_pickup("potion", e.global_position + Vector2(22.0, 0.0), 1)
	_unlock("ach_first_kill")
	_maybe_drop_material(e)
	# missões de abate (geral, por personagem e por região)
	var active_id := int(player.data.get("id", 0)) if player != null else 0
	quest_event("kill", 1)
	quest_event("kill_char", 1, active_id)
	if active_region > 0 and active_mode == "none":
		_register_region_kill(active_region)
		quest_event("kill_region", 1, active_region)
	player.stats_changed.emit()
	var ename := String(e.name)
	if e.is_boss:
		if ename.begins_with("miniboss_") and active_dungeon >= 0:
			_on_miniboss_defeated(active_dungeon)
		elif ename.begins_with("boss_") and active_dungeon >= 0:
			_on_boss_defeated(active_dungeon)
		elif ename.begins_with("secret_boss_"):
			on_secret_boss_defeated()
		elif ename.begins_with("worldboss_"):
			_on_world_boss_defeated(ename)
		elif ename.begins_with("rival_"):
			pass
		elif active_tower >= 0 or current_arena_wave > 0 or active_mode == "survival":
			pass
		elif active_dungeon >= 0:
			_on_boss_defeated(active_dungeon)
		else:
			boss_defeated = true
		finished = true
		toast_loc("boss_defeated")
		emit_signal("victory")
	if active_dungeon >= 0 or active_tower >= 0 or current_arena_wave > 0 or active_mode == "survival" or active_mode == "challenge":
		_check_area_cleared()


func _check_area_cleared() -> void:
	if not enemies.is_empty():
		return
	if active_dungeon >= 0:
		_complete_dungeon(active_dungeon, false)
	elif active_tower >= 0:
		if tower_infinite:
			_complete_infinite_floor(active_tower)
			return
		var lvl := active_tower
		if lvl < TOWER_TOTAL:
			unlock_tower_level(lvl + 1)
		elif not tower_infinite_unlocked:
			tower_infinite_unlocked = true
			toast_loc("tower_infinite_unlocked")
		var tower_gold := 50 + lvl * 10
		var tower_xp := 100 + lvl * 20
		if player != null:
			tower_gold += _apply_perf_bonus("t%d" % lvl, 55.0, tower_gold)
			player.gold += tower_gold
			player.gain_xp(tower_xp)
			player.stats_changed.emit()
		_unlock("ach_tower")
		exit_tower()
		emit_signal("toast_event", Loc.t("tower_clear", [lvl, tower_gold, tower_xp]))
		if player != null:
			SaveManager.save_game(build_save())
	elif current_arena_wave > 0:
		var wave := current_arena_wave
		if wave < ARENA_WAVE_TOTAL:
			unlock_arena_wave(wave + 1)
		var arena_gold := 40 + wave * 12
		var arena_xp := 80 + wave * 15
		if player != null:
			arena_gold += _apply_perf_bonus("a%d" % wave, 45.0, arena_gold)
			player.gold += arena_gold
			player.gain_xp(arena_xp)
			player.stats_changed.emit()
		_unlock("ach_arena")
		exit_arena()
		emit_signal("toast_event", Loc.t("arena_clear", [wave, arena_gold, arena_xp]))
		if player != null:
			SaveManager.save_game(build_save())
	elif active_mode == "survival":
		_complete_survival_wave()
	elif active_mode == "challenge":
		_complete_hero_challenge()


func on_player_hurt(dmg: int) -> void:
	AudioManager.play_sfx("hurt")
	if active_mode != "none":
		_mode_damage += float(dmg)
	_spawn_fx_ring(player.global_position, 40.0, Color(1.0, 0.35, 0.35, 0.85), 0.15)
	spawn_particles(player.global_position, 14, Color(1.0, 0.35, 0.35), 130.0, 0.3)
	start_shake(6.0, 0.18)


func on_player_level_up() -> void:
	var lv := player.level
	toast_loc("level_up", [lv])
	AudioManager.play_sfx("levelup")
	spawn_particles(player.global_position, 28, Color(1.0, 0.85, 0.35), 200.0, 0.6)
	SaveManager.register_level(lv)
	if lv >= 5:
		_unlock("ach_level_5")


func _on_player_died() -> void:
	AudioManager.play_sfx("gameover")
	AudioManager.stop_music()
	emit_signal("player_died")


func _unlock(id: String) -> void:
	if SaveManager.unlock(id):
		emit_signal("toast_event", Loc.t("achievement_unlocked") + Loc.t(id))


func toast_loc(key: String, args: Array = []) -> void:
	emit_signal("toast_event", Loc.t(key, args))


# ------------------------------------------------------------------ interação
func _update_structure_prompts() -> void:
	if player == null:
		return
	if active_mode != "none" or active_region > 0:
		for s in structures:
			if is_instance_valid(s):
				s.set_near(false)
		return
	var nearest: HubStructure = null
	var best := INF
	for s in structures:
		if not is_instance_valid(s):
			continue
		var d: float = player.global_position.distance_to(s.interact_pos)
		if d <= s.interact_radius and d < best:
			best = d
			nearest = s
	for s in structures:
		if is_instance_valid(s):
			s.set_near(s == nearest)


func nearest_interaction() -> Dictionary:
	if player == null:
		return {}
	var ppos := player.global_position
	# na dungeon os baús internos continuam interativos
	if active_mode == "dungeon":
		var best_c: Dictionary = {}
		var best_cd := 88.0
		for i in range(dungeon_chests.size()):
			if bool(dungeon_chests[i]["opened"]):
				continue
			var dc: float = ppos.distance_to(dungeon_chests[i]["pos"])
			if dc < best_cd:
				best_cd = dc
				best_c = {"type": "dungeon_chest", "index": i, "label": Loc.t("dungeon_chest_label")}
		return best_c
	# nos demais modos (torre, arena, sobrevivência, desafio) só existem inimigos
	if active_mode != "none":
		return {}
	var best: Dictionary = {}
	var best_d := INF
	if active_region > 0:
		# região: portal de volta, viajante, recursos e marcos
		var de: float = ppos.distance_to(_region_exit_pos)
		if de < 110.0:
			best_d = de
			best = {"type": "region_portal", "id": 0, "label": Loc.t("portal_to", [Loc.t("region_base")])}
		if not _escort_npc.is_empty() and is_instance_valid(_escort_npc.get("node")) and not bool(_escort_npc.get("following", false)):
			var dnp: float = ppos.distance_to(_escort_npc["pos"])
			if dnp < 95.0 and dnp < best_d:
				best_d = dnp
				best = {"type": "escort", "label": Loc.t("escort_label")}
		for i in range(resource_nodes.size()):
			var rn: Dictionary = resource_nodes[i]
			if not bool(rn.get("ready", true)):
				continue
			var dr: float = ppos.distance_to(rn["pos"])
			if dr < 80.0 and dr < best_d:
				best_d = dr
				best = {"type": "resource", "index": i, "label": Loc.t("res_collect", [_resource_name(str(rn["item"]))])}
		for i in range(region_landmarks.size()):
			var lm: Dictionary = region_landmarks[i]
			var dl: float = ppos.distance_to(lm["pos"])
			if dl < 100.0 and dl < best_d:
				best_d = dl
				best = {"type": "landmark", "index": i, "label": str(lm["label"])}
		return best
	for n in npcs:
		var d: float = ppos.distance_to(n["pos"])
		if d < 95.0 and d < best_d:
			best_d = d
			var kind := str(n["kind"])
			var label := Loc.t("elder_name") if kind == "elder" else Loc.t("merchant_name")
			best = {"type": "npc", "kind": kind, "label": label}
	for i in range(chests.size()):
		if chests[i]["opened"]:
			continue
		var d: float = ppos.distance_to(chests[i]["pos"])
		if d < 85.0 and d < best_d:
			best_d = d
			best = {"type": "chest", "index": i, "label": Loc.t("hint_chest")}
	for s in structures:
		if not is_instance_valid(s):
			continue
		var d: float = ppos.distance_to(s.interact_pos)
		if d <= s.interact_radius and d < best_d:
			best_d = d
			best = {"type": "structure", "id": s.structure_id, "label": s.title, "pos": s.interact_pos}
	for rid in REGION_PORTAL_TILES:
		var ptile: Vector2i = REGION_PORTAL_TILES[rid]
		var pposp := cell_center(ptile.x, ptile.y)
		var dp: float = ppos.distance_to(pposp)
		if dp < 92.0 and dp < best_d:
			best_d = dp
			best = {"type": "region_portal", "id": rid, "label": Loc.t("portal_to", [Loc.t("region_%d" % rid)])}
	return best


func interact() -> Dictionary:
	var target := nearest_interaction()
	if target.is_empty():
		return target
	match str(target["type"]):
		"chest":
			open_chest(int(target["index"]))
		"dungeon_chest":
			open_dungeon_chest(int(target["index"]))
		"region_portal":
			var rid := int(target["id"])
			if rid <= 0:
				exit_region()
			elif is_region_unlocked(rid):
				enter_region(rid)
			else:
				toast_loc("portal_locked")
				AudioManager.play_sfx("ui")
		"resource":
			_gather_resource(int(target["index"]))
		"landmark":
			_use_landmark(int(target["index"]))
		"escort":
			_start_escort()
	return target


func open_chest(i: int) -> void:
	if i < 0 or i >= chests.size() or chests[i]["opened"]:
		return
	chests[i]["opened"] = true
	var pos: Vector2 = chests[i]["pos"]
	var node = chests[i].get("node")
	if node != null and is_instance_valid(node):
		node.queue_free()
		chests[i]["node"] = null
	toast_loc("chest_open")
	quest_event("chest", 1)
	spawn_pickup("coin", pos + Vector2(-18.0, 10.0), rng.randi_range(25, 60))
	spawn_pickup("crystal", pos + Vector2(18.0, 10.0), 1)
	if rng.randf() < 0.5:
		spawn_pickup("potion", pos + Vector2(0.0, 26.0), 1)
	AudioManager.play_sfx("coin")


func can_complete_quest() -> bool:
	return quest_state == 1 and quest_kills >= QUEST_TARGET


func accept_quest() -> void:
	if quest_state != 0:
		return
	quest_state = 1
	toast_loc("quest_accepted")


func complete_quest() -> void:
	if not can_complete_quest():
		return
	quest_state = 2
	player.gain_xp(100)
	player.gold += 60
	toast_loc("quest_done")
	_unlock("ach_quest")
	AudioManager.play_sfx("levelup")
	player.stats_changed.emit()


func buy_item(kind: String) -> bool:
	var price := 0
	match kind:
		"potion":
			price = 25
		"atk":
			price = 50
		"def":
			price = 50
	if player.gold < price:
		toast_loc("not_enough_gold")
		AudioManager.play_sfx("ui")
		return false
	player.gold -= price
	match kind:
		"potion":
			player.potions += 1
			toast_loc("bought_potion")
		"atk":
			player.upgrades["atk"] = int(player.upgrades["atk"]) + 2
			player.atk += 2
			toast_loc("bought_atk")
		"def":
			player.upgrades["def"] = int(player.upgrades["def"]) + 2
			player.defense += 2
			toast_loc("bought_def")
	AudioManager.play_sfx("coin")
	player.stats_changed.emit()
	return true


# ------------------------------------------------------------------ save/load
func _found_shrine_indices() -> Array:
	var out: Array = []
	for i in range(shrines.size()):
		if shrines[i]["found"]:
			out.append(i)
	return out


func _opened_chest_indices() -> Array:
	var out: Array = []
	for i in range(chests.size()):
		if chests[i]["opened"]:
			out.append(i)
	return out


func build_save() -> Dictionary:
	return {
		"character_id": int(data.get("id", 1)),
		"level": player.level,
		"xp": player.xp,
		"gold": player.gold,
		"hp": player.hp,
		"sp": int(player.sp),
		"mp": int(player.mp),
		"pos": [player.global_position.x, player.global_position.y],
		"quest_state": quest_state,
		"quest_kills": quest_kills,
		"kills": kills,
		"shrines": _found_shrine_indices(),
		"chests": _opened_chest_indices(),
		"potions": player.potions,
		"upgrades": player.upgrades.duplicate(),
		"inventory": player.inventory.duplicate(),
		"equipment": player.equipment.duplicate(),
		"team": team_ids.duplicate(),
		"boss_defeated": boss_defeated,
		"time": clock,
		"map_seed": map_seed,
		"dungeons": dungeon_unlocked.duplicate(),
		"tower_levels": tower_levels_unlocked.duplicate(),
		"arena_waves": arena_waves_unlocked.duplicate(),
		"secret_bosses": secret_bosses_defeated,
		"active_mode": active_mode,
		"active_dungeon": active_dungeon,
		"active_tower": active_tower,
		"active_arena_wave": current_arena_wave,
		"mode_return_pos": [_mode_return_pos.x, _mode_return_pos.y],
		"active_region": active_region,
		"region_return_pos": [_region_return_pos.x, _region_return_pos.y],
		"region_unlocked": region_unlocked.duplicate(),
		"region_kills": region_kills.duplicate(),
		"landmarks_used": landmarks_used.duplicate(true),
		"fast_travel": fast_travel.duplicate(),
		"world_bosses_defeated": world_bosses_defeated.duplicate(),
		"visited_regions": visited_regions.keys(),
		"quests": quests.duplicate(true),
		"tower_infinite": tower_infinite,
		"tower_infinite_best": tower_infinite_best,
		"tower_infinite_unlocked": tower_infinite_unlocked,
		"survival_wave": survival_wave,
		"survival_best": survival_best,
		"char_challenges": char_challenges_done.duplicate(),
		"best_times": best_times.duplicate(),
	}


func _restore(saved: Dictionary) -> void:
	if saved.is_empty():
		_load_team([])
		return
	quest_state = int(saved.get("quest_state", 0))
	quest_kills = int(saved.get("quest_kills", 0))
	kills = int(saved.get("kills", 0))
	for v in saved.get("shrines", []):
		var i := int(v)
		if i >= 0 and i < shrines.size() and not shrines[i]["found"]:
			shrines[i]["found"] = true
			shrines_found += 1
			var node = shrines[i].get("node")
			if node != null and is_instance_valid(node):
				node.queue_free()
				shrines[i]["node"] = null
	for v in saved.get("chests", []):
		var i := int(v)
		if i >= 0 and i < chests.size() and not chests[i]["opened"]:
			chests[i]["opened"] = true
			var node = chests[i].get("node")
			if node != null and is_instance_valid(node):
				node.queue_free()
				chests[i]["node"] = null
	boss_defeated = bool(saved.get("boss_defeated", false))
	if boss_defeated and boss != null and is_instance_valid(boss):
		enemies.erase(boss)
		boss.queue_free()
		boss = null
	clock = float(saved.get("time", 0.0))
	var saved_dungeons: Array = saved.get("dungeons", dungeon_unlocked)
	dungeon_unlocked = []
	for v in saved_dungeons:
		dungeon_unlocked.append(bool(v))
	var saved_tower: Array = saved.get("tower_levels", tower_levels_unlocked)
	tower_levels_unlocked = []
	for v in saved_tower:
		tower_levels_unlocked.append(int(v))
	var saved_arena: Array = saved.get("arena_waves", arena_waves_unlocked)
	arena_waves_unlocked = []
	for v in saved_arena:
		arena_waves_unlocked.append(int(v))
	secret_bosses_defeated = int(saved.get("secret_bosses", secret_bosses_defeated))
	active_mode = str(saved.get("active_mode", "none"))
	active_dungeon = int(saved.get("active_dungeon", -1))
	active_tower = int(saved.get("active_tower", -1))
	current_arena_wave = int(saved.get("active_arena_wave", 0))
	var ret = saved.get("mode_return_pos", null)
	if typeof(ret) == TYPE_ARRAY and (ret as Array).size() >= 2:
		_mode_return_pos = Vector2(float(ret[0]), float(ret[1]))
	else:
		_mode_return_pos = Vector2.ZERO
	# ----- expansão: regiões, missões, endgame e recordes
	var ru = saved.get("region_unlocked", null)
	if typeof(ru) == TYPE_ARRAY and (ru as Array).size() >= REGION_TOTAL + 1:
		region_unlocked = []
		for v in ru:
			region_unlocked.append(bool(v))
	var ft = saved.get("fast_travel", null)
	if typeof(ft) == TYPE_ARRAY and (ft as Array).size() >= REGION_TOTAL + 1:
		fast_travel = []
		for v in ft:
			fast_travel.append(bool(v))
	var wb = saved.get("world_bosses_defeated", null)
	if typeof(wb) == TYPE_ARRAY and (wb as Array).size() >= REGION_TOTAL + 1:
		world_bosses_defeated = []
		for v in wb:
			world_bosses_defeated.append(bool(v))
	var rk = saved.get("region_kills", {})
	if typeof(rk) == TYPE_DICTIONARY:
		region_kills = {}
		for k in rk:
			region_kills[int(k)] = int(rk[k])
	var lmu = saved.get("landmarks_used", {})
	if typeof(lmu) == TYPE_DICTIONARY:
		landmarks_used = lmu.duplicate(true)
	var vr = saved.get("visited_regions", null)
	if typeof(vr) == TYPE_ARRAY:
		visited_regions = {}
		for v in vr:
			visited_regions[int(v)] = true
	var qs = saved.get("quests", {})
	if typeof(qs) == TYPE_DICTIONARY:
		quests = {}
		for k in qs:
			if QuestDB.has_quest(str(k)) and typeof(qs[k]) == TYPE_DICTIONARY:
				quests[str(k)] = {
					"accepted": bool(qs[k].get("accepted", false)),
					"progress": int(qs[k].get("progress", 0)),
					"done": bool(qs[k].get("done", false)),
					"last_done": int(qs[k].get("last_done", 0)),
				}
	tower_infinite = bool(saved.get("tower_infinite", false))
	tower_infinite_best = maxi(1, int(saved.get("tower_infinite_best", 1)))
	tower_infinite_unlocked = bool(saved.get("tower_infinite_unlocked", false))
	survival_wave = int(saved.get("survival_wave", 0))
	survival_best = int(saved.get("survival_best", 0))
	char_challenges_done = []
	var cc = saved.get("char_challenges", [])
	if typeof(cc) == TYPE_ARRAY:
		for v in cc:
			char_challenges_done.append(int(v))
	best_times = {}
	var bt = saved.get("best_times", {})
	if typeof(bt) == TYPE_DICTIONARY:
		for k in bt:
			best_times[str(k)] = float(bt[k])
	active_region = int(saved.get("active_region", 0))
	var rr = saved.get("region_return_pos", null)
	if typeof(rr) == TYPE_ARRAY and (rr as Array).size() >= 2:
		_region_return_pos = Vector2(float(rr[0]), float(rr[1]))
	else:
		_region_return_pos = Vector2.ZERO
	_load_team(saved.get("team", []))


## Equipe: líder (herói ativo no mapa) + até dois companheiros reserva.
func _load_team(saved_team) -> void:
	var incoming: Array = []
	if typeof(saved_team) == TYPE_ARRAY:
		for v in saved_team:
			var cid := int(v)
			if not GameData.get_character(cid).is_empty() and not incoming.has(cid):
				incoming.append(cid)
	team_ids.clear()
	# o líder é sempre o herói ativo, mesmo que a lista salva não o tenha em primeiro
	var active_id := int(data.get("id", 1))
	if not GameData.get_character(active_id).is_empty():
		team_ids.append(active_id)
	for cid in incoming:
		if cid != active_id and team_ids.size() < 3:
			team_ids.append(cid)
	if team_ids.is_empty():
		team_ids.append(1)


func set_team(ids: Array) -> void:
	_load_team(ids)
	SaveManager.save_game(build_save())


func toggle_team_member(char_id: int) -> bool:
	if char_id <= 0 or GameData.get_character(char_id).is_empty():
		return false
	_load_team(team_ids)
	if team_ids.has(char_id):
		if team_ids[0] == char_id or team_ids.size() <= 1:
			return false
		team_ids.erase(char_id)
	else:
		if team_ids.size() >= 3:
			return false
		team_ids.append(char_id)
	SaveManager.save_game(build_save())
	return true


func swap_character(char_id: int) -> bool:
	## Troca o herói ativo pelo escolhido no Salão, preservando nível, XP, ouro,
	## poções, melhorias, posição e a proporção de vida/energia.
	if player == null or player.dead:
		return false
	var new_data := GameData.get_character(char_id)
	if new_data.is_empty():
		return false
	var old_id := int(player.data.get("id", 0))
	if old_id == char_id:
		return false
	var old_pos := player.global_position
	var old_level := player.level
	var old_xp := player.xp
	var old_gold := player.gold
	var old_potions := player.potions
	var old_upgrades: Dictionary = player.upgrades.duplicate()
	var hp_ratio := float(player.hp) / float(maxi(1, player.max_hp))
	var sp_ratio := float(player.sp) / float(maxi(1, player.max_sp))
	var mp_ratio := float(player.mp) / float(maxi(1, player.max_mp))

	data = new_data
	player.data = new_data
	player.skills = (new_data.get("habilidades", []) as Array).duplicate(true)
	if is_post_game:
		for skill in player.skills:
			if skill is Dictionary and skill.has("nivel_desbloqueio"):
				skill["nivel_desbloqueio"] = 1
	player.upgrades = old_upgrades
	player._apply_base(old_level)
	player.xp = old_xp
	player.gold = old_gold
	player.potions = old_potions
	player.hp = clampi(int(round(float(player.max_hp) * hp_ratio)), 1, player.max_hp)
	player.sp = clampi(int(round(float(player.max_sp) * sp_ratio)), 0, player.max_sp)
	player.mp = clampi(int(round(float(player.max_mp) * mp_ratio)), 0, player.max_mp)
	player.global_position = old_pos
	player.velocity = Vector2.ZERO
	player.attack_cd = 0.0
	player.shield_hp = 0.0
	player.shield_t = 0.0
	player.buff_t = 0.0
	player.invuln_t = 0.8
	for i in range(player.cooldowns.size()):
		player.cooldowns[i] = 0.0
	if player.sprite != null and is_instance_valid(player.sprite):
		player.remove_child(player.sprite)
		player.sprite.queue_free()
		player.sprite = null
	player._build_sprite()
	# líder da equipe passa a ser o novo herói ativo; os companheiros anteriores são mantidos
	var old_team: Array = team_ids.duplicate()
	team_ids.clear()
	team_ids.append(char_id)
	for cid in old_team:
		if int(cid) != char_id and team_ids.size() < 3:
			team_ids.append(int(cid))
	if not team_ids.has(old_id) and team_ids.size() < 3:
		team_ids.append(old_id)
	SaveManager.save_game(build_save())
	player.stats_changed.emit()
	return true


## Dungeon Generation System

const DUNGEON_TOTAL := 20
const DUNGEON_ENTRANCE := Vector2i(2, 2)
const DUNGEON_EXIT := Vector2i(60, 40)

var dungeon_unlocked: Array = []
var active_dungeon := -1
var dungeon_level := 1
## Modo ativo: "none", "dungeon", "tower", "arena".
var active_mode := "none"
var _previous_region := REGION_BASE
var dungeon_enemies_killed := 0
var _has_base_map_snapshot := false
var _base_tile_snapshot: Dictionary = {}
var _base_water_snapshot: Dictionary = {}
## Localização de origem do jogador (retorno automático ao sair de um modo).
var _mode_return_pos := Vector2.ZERO
## Nós do mapa base (escondidos enquanto um modo especial está ativo).
var _base_entity_nodes: Array = []
## Células de chão válidas do layout do modo atual.
var _mode_floor_cells: Array = []
var _mode_floor_lookup: Dictionary = {}
## Ponto inicial do jogador no layout do modo atual.
var _mode_start_pos := Vector2.ZERO

## ----- Expansão: regiões, itens, missões e endgame
var active_region := 0  # 0 = mapa base; 1..6 = regiões (RegionManager)
var _region_return_pos := Vector2.ZERO
var _region_nodes: Array = []
var _region_start_pos := Vector2.ZERO
var _region_exit_pos := Vector2.ZERO
var region_unlocked := [true, true, false, false, false, false, false]
var region_kills: Dictionary = {}
var landmarks_used: Dictionary = {}
var region_landmarks: Array = []
var resource_nodes: Array = []
var fast_travel := [true, false, false, false, false, false, false]
var world_bosses_defeated := [false, false, false, false, false, false, false]
var visited_regions: Dictionary = {}
var _escort_npc: Dictionary = {}
## Extras de dungeon: armadilhas, baús e nós temporários dos modos.
var traps: Array = []
var dungeon_chests: Array = []
var _mode_nodes: Array = []
## Missões: id -> {accepted, progress, done, last_done}
var quests: Dictionary = {}
## Endgame
var tower_infinite := false
var tower_infinite_best := 1
var tower_infinite_unlocked := false
var survival_wave := 0
var survival_best := 0
var char_challenges_done: Array = []
var best_times: Dictionary = {}
## Recompensas por desempenho no desafio
var _mode_started_at := 0.0
var _mode_damage := 0.0


func _current_region_music() -> String:
	match active_mode:
		"dungeon", "survival":
			return "dungeon"
		"tower":
			return "tower"
		"arena", "challenge":
			return "arena"
	if active_region > 0 and is_instance_valid(RegionManager):
		return RegionManager.get_region_music(active_region)
	return REGION_MUSIC.get(current_region, "field")


func _set_base_entities_visible(v: bool) -> void:
	for n in _base_entity_nodes:
		if is_instance_valid(n):
			n.visible = v


func _begin_mode() -> bool:
	## Prepara a entrada em dungeon, torre, arena, sobrevivência ou desafio:
	## guarda a origem e esconde o mapa base.
	if player == null or tiles == null or entities == null:
		return false
	if active_region > 0:
		# veio de uma região: volta ao mapa base antes de abrir o desafio
		exit_region()
	if active_mode == "none":
		_mode_return_pos = player.global_position
		_previous_region = current_region
		if not _has_base_map_snapshot:
			_save_base_map_snapshot()
	_clear_enemies()
	_clear_mode_objects()
	_set_base_entities_visible(false)
	return true


func _end_mode() -> void:
	## Volta ao mapa base na mesma localização de origem, com o mapa restaurado.
	_clear_mode_objects()
	_set_base_entities_visible(true)
	_restore_base_map_snapshot()
	_clear_enemies()
	_mode_floor_cells.clear()
	_mode_floor_lookup.clear()
	current_region = _previous_region
	if player != null:
		if _mode_return_pos != Vector2.ZERO:
			player.global_position = _mode_return_pos
		else:
			player.global_position = cell_center(SPAWN_TILE.x, SPAWN_TILE.y)
	_mode_return_pos = Vector2.ZERO
	if entities != null:
		_spawn_enemies()


func _resume_active_mode() -> void:
	## Continua a partida dentro do modo salvo (dungeon, torre, arena, sobrevivência,
	## desafio individual) ou da região salva.
	if active_mode == "none" and active_region <= 0:
		return
	var mode := active_mode
	var d := active_dungeon
	var t := active_tower
	var w := current_arena_wave
	var reg := active_region
	var reg_pos := Vector2.ZERO
	if player != null:
		reg_pos = player.global_position
	active_mode = "none"
	active_dungeon = -1
	active_tower = -1
	current_arena_wave = 0
	active_region = 0
	if player != null and _mode_return_pos != Vector2.ZERO:
		player.global_position = _mode_return_pos
	if mode == "none":
		if reg > 0:
			if player != null and _region_return_pos != Vector2.ZERO:
				player.global_position = _region_return_pos
			enter_region(reg, reg_pos)
		return
	match mode:
		"dungeon":
			if d >= 0:
				enter_dungeon(d)
		"tower":
			if t >= 1:
				if tower_infinite:
					enter_infinite_tower(t)
				else:
					enter_tower(t)
		"arena":
			if w >= 1:
				enter_arena(w)
		"survival":
			if survival_wave >= 1:
				enter_survival(survival_wave)
		"challenge":
			enter_hero_challenge()


func _cells_to_pos(cell: Vector2i) -> Vector2:
	return Vector2(cell) * TILE + Vector2(32, 32)


func _room_center(room: Dictionary) -> Vector2i:
	return Vector2i(int(room["x"]) + int(room["w"]) / 2, int(room["y"]) + int(room["h"]) / 2)


func _fill_tiles(tile_idx: int) -> void:
	for y in range(MAP_H):
		for x in range(MAP_W):
			_set_tile(x, y, tile_idx)


func _set_floor(tx: int, ty: int, tile_idx: int) -> void:
	if tx < 0 or ty < 0 or tx >= MAP_W or ty >= MAP_H:
		return
	_set_tile(tx, ty, tile_idx)
	var c := Vector2i(tx, ty)
	if not _mode_floor_lookup.has(c):
		_mode_floor_lookup[c] = true
		_mode_floor_cells.append(c)


func _set_block(tx: int, ty: int, tile_idx: int) -> void:
	## Coloca parede/pilar e retira a celula da lista de chao valido.
	if tx < 0 or ty < 0 or tx >= MAP_W or ty >= MAP_H:
		return
	_set_tile(tx, ty, tile_idx)
	var c := Vector2i(tx, ty)
	if _mode_floor_lookup.erase(c):
		_mode_floor_cells.erase(c)


func _carve_corridor(a: Vector2i, b: Vector2i, tile_idx: int, width: int = 1) -> void:
	var x := a.x
	var y := a.y
	while x != b.x:
		x += signi(b.x - x)
		for w in range(width):
			_set_floor(x, y + w, tile_idx)
	while y != b.y:
		y += signi(b.y - y)
		for w in range(width):
			_set_floor(x + w, y, tile_idx)


func _random_floor_pos(away_from: Vector2 = Vector2.ZERO, min_dist: float = 0.0) -> Vector2:
	## Sorteia uma posicao de chao valido do layout atual (nunca dentro de parede).
	if _mode_floor_cells.is_empty():
		return Vector2(MAP_W * 0.5 * TILE, MAP_H * 0.5 * TILE)
	var candidates: Array = []
	if min_dist > 0.0:
		for c in _mode_floor_cells:
			var p := _cells_to_pos(c)
			if p.distance_to(away_from) >= min_dist:
				candidates.append(p)
	if candidates.is_empty():
		candidates = [_cells_to_pos(_mode_floor_cells[rng.randi_range(0, _mode_floor_cells.size() - 1)])]
	return candidates[rng.randi_range(0, candidates.size() - 1)]


func get_region_from_position(pos: Vector2) -> Vector2i:
	var ty := int(pos.y / TILE)
	if ty < MAP_H:
		return REGION_BASE
	var column := clampi(int(pos.x / TILE) / MAP_W, 0, 5)
	var regions := [REGION_FOREST, REGION_PLAINS, REGION_MOUNTAINS, REGION_DESERT, REGION_ICE, REGION_SWAMP]
	return regions[column]


func _load_region_map(region: Vector2i) -> void:
	current_region = region


func _save_base_map_snapshot() -> void:
	_base_tile_snapshot.clear()
	_base_water_snapshot = _water_cells.duplicate(true)
	if tiles == null:
		return
	for cell in tiles.get_used_cells():
		_base_tile_snapshot[cell] = [
			tiles.get_cell_source_id(cell),
			tiles.get_cell_atlas_coords(cell),
			tiles.get_cell_alternative_tile(cell),
		]
	_has_base_map_snapshot = true


func _restore_base_map_snapshot() -> void:
	if not _has_base_map_snapshot or tiles == null:
		return
	tiles.clear()
	for cell in _base_tile_snapshot:
		var info: Array = _base_tile_snapshot[cell]
		tiles.set_cell(cell, int(info[0]), info[1], int(info[2]))
	_water_cells = _base_water_snapshot.duplicate(true)
	_base_tile_snapshot.clear()
	_base_water_snapshot.clear()
	_has_base_map_snapshot = false


func _clear_enemies() -> void:
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	boss = null


func get_portal_position(region: Vector2i) -> Vector2:
	var tile := SPAWN_TILE
	match region:
		REGION_FOREST:
			tile = PORTAL_FOREST
		REGION_PLAINS:
			tile = PORTAL_PLAINS
		REGION_MOUNTAINS:
			tile = PORTAL_MOUNTAINS
		REGION_DESERT:
			tile = PORTAL_DESERT
		REGION_ICE:
			tile = PORTAL_ICE
		REGION_SWAMP:
			tile = PORTAL_SWAMP
	return Vector2(tile) * TILE + Vector2(32, 32)


func give_item(kind: String) -> void:
	if player == null:
		return
	if ItemDB.has_item(kind):
		add_item(kind, 1)
		return
	match kind:
		"potion":
			player.potions += 1
		"coin":
			player.gold += 25
		"crystal":
			player.gain_xp(25)
		_:
			_unlock(kind)
	player.stats_changed.emit()


func unlock_dungeon(dungeon_id: int) -> void:
	if dungeon_id < 0 or dungeon_id >= DUNGEON_TOTAL:
		return
	while dungeon_unlocked.size() <= dungeon_id:
		dungeon_unlocked.append(false)
	dungeon_unlocked[dungeon_id] = true
	if player != null:
		SaveManager.save_game(build_save())


func is_dungeon_unlocked(dungeon_id: int) -> bool:
	if dungeon_id < 0 or dungeon_id >= DUNGEON_TOTAL:
		return false
	if dungeon_id == 0:
		return true
	return dungeon_id < dungeon_unlocked.size() and bool(dungeon_unlocked[dungeon_id])


func _dungeon_theme(dungeon_id: int = -1) -> String:
	var id := dungeon_id if dungeon_id >= 0 else active_dungeon
	if id < 0:
		return "dungeon"
	# Cicla pelos biomas (exceto "boss") para dar ambientação exclusiva a cada dungeon.
	var dungeon_biomes := ["plains", "forest", "cave", "dungeon", "graveyard", "ruins", "castle", "frozen", "volcanic", "swamp", "shadow"]
	return dungeon_biomes[id % dungeon_biomes.size()]


func _dungeon_floor_tile(theme: String) -> int:
	match theme:
		"forest", "graveyard", "swamp", "frozen":
			return 6
		"plains", "volcanic":
			return 2
	return 4


func _spawn_dungeon_enemies(count: int, min_level: int, max_level: int) -> void:
	if entities == null:
		return
	var theme := _dungeon_theme()
	for i in count:
		var lvl := min_level + rng.randi_range(0, maxi(0, max_level - min_level))
		var enemy_name := get_enemy_for_biome(theme)
		spawn_enemy(enemy_name, lvl, _random_floor_pos(_mode_start_pos, 260.0), theme, _roll_rarity(lvl))


func get_enemy_for_biome(biome: String) -> String:
	var weighted: Array = BIOME_POOLS.get(biome, BIOME_POOLS["plains"])
	var total := 0.0
	for w in weighted:
		total += float(w[1])
	var r := rng.randf() * total
	var current := 0.0
	for w in weighted:
		current += float(w[1])
		if r <= current:
			return str(w[0])
	return str(weighted[0][0])


## Pool geral (torre/arena e outros modos): cresce com o nível e usa os novos monstros.
func get_enemy_for_level(level: int) -> String:
	var weighted: Array = [["slime", 0.3], ["wolf", 0.25], ["goblin", 0.2], ["spider", 0.1], ["orc", 0.15]]
	if level >= 3:
		weighted = [["slime", 0.1], ["wolf", 0.15], ["goblin", 0.15], ["spider", 0.1], ["orc", 0.15], ["skeleton", 0.15], ["zombie", 0.1], ["ice_elemental", 0.05], ["fire_elemental", 0.05]]
	if level >= 6:
		weighted = [["wolf", 0.08], ["goblin", 0.08], ["orc", 0.1], ["skeleton", 0.1], ["zombie", 0.08], ["spider", 0.06], ["ice_elemental", 0.08], ["fire_elemental", 0.08], ["wraith", 0.08], ["corrupted_knight", 0.1], ["troll", 0.06], ["golem", 0.05], ["demon", 0.05]]
	var total := 0.0
	for w in weighted:
		total += float(w[1])
	var r := rng.randf() * total
	var current := 0.0
	for w in weighted:
		current += float(w[1])
		if r <= current:
			return str(w[0])
	return "slime"


func _build_dungeon_layout(dungeon_id: int) -> void:
	# Cada dungeon usa seed derivada do id: layout deterministico e exclusivo.
	rng.seed = map_seed + dungeon_id * 7919
	_mode_floor_cells.clear()
	_mode_floor_lookup.clear()
	var theme := _dungeon_theme(dungeon_id)
	var wall_tile := 5
	var floor_tile := _dungeon_floor_tile(theme)
	# Mapa exclusivo da dungeon: tudo parede antes de abrir salas e corredores.
	_fill_tiles(wall_tile)
	var rooms: Array = []
	var num_rooms := rng.randi_range(6, 10)
	# salas com folga de 1 tile entre si (nunca se sobrepoem); limita tentativas
	var attempts := 0
	while rooms.size() < num_rooms and attempts < 160:
		attempts += 1
		var rw := rng.randi_range(5, 12)
		var rh := rng.randi_range(5, 10)
		var rx := rng.randi_range(2, maxi(2, MAP_W - rw - 2))
		var ry := rng.randi_range(2, maxi(2, MAP_H - rh - 2))
		var padded := Rect2i(rx - 1, ry - 1, rw + 2, rh + 2)
		var overlap := false
		for r in rooms:
			if padded.intersects(Rect2i(int(r["x"]), int(r["y"]), int(r["w"]), int(r["h"]))):
				overlap = true
				break
		if overlap:
			continue
		rooms.append({"x": rx, "y": ry, "w": rw, "h": rh})
		for y in range(ry, ry + rh):
			for x in range(rx, rx + rw):
				_set_floor(x, y, floor_tile)
		# pilar interno em salas grandes, longe do centro (entrada/saida/chefe)
		if rw >= 9 and rh >= 8 and rng.randf() < 0.45:
			_set_block(rx + 2, ry + 2, wall_tile)
		if rw >= 10 and rh >= 8 and rng.randf() < 0.35:
			_set_block(rx + rw - 3, ry + rh - 3, wall_tile)
	# corredores em L ligando as salas em sequencia (largura 2)
	for i in range(1, num_rooms):
		_carve_corridor(_room_center(rooms[i - 1]), _room_center(rooms[i]), floor_tile, 2)
	var first: Dictionary = rooms[0]
	var last: Dictionary = rooms[rooms.size() - 1]
	var exit_cell := _room_center(last)
	_set_tile(exit_cell.x, exit_cell.y, 3)
	_mode_start_pos = _cells_to_pos(_room_center(first))
	var enemy_count := 10 + dungeon_level * 3
	_spawn_dungeon_enemies(enemy_count, dungeon_level, dungeon_level + 2)
	if entities != null:
		if rooms.size() > 2:
			var middle: Dictionary = rooms[int(rooms.size() / 2)]
			var mini_kind: String = DUNGEON_MINIBOSS[dungeon_id % DUNGEON_MINIBOSS.size()]
			var mini_boss := spawn_enemy(mini_kind, dungeon_level + 2, _cells_to_pos(_room_center(middle)), theme)
			mini_boss.is_boss = true
			mini_boss.name = "miniboss_%d" % dungeon_id
		var main_boss := spawn_enemy("boss", dungeon_level + 3, _cells_to_pos(exit_cell), theme)
		main_boss.name = "boss_%d" % dungeon_id
		boss = main_boss
	_place_dungeon_extras(dungeon_id, rooms, floor_tile)


func _build_tower_layout(level: int) -> void:
	## Layout dedicado da Torre dos Desafios: salas empilhadas com variação por andar.
	rng.seed = map_seed + level * 31337
	_mode_floor_cells.clear()
	_mode_floor_lookup.clear()
	var wall_tile := 5
	var floor_tile := 4 if rng.randf() < 0.5 else 2
	# base: tudo parede (mapa exclusivo da torre)
	_fill_tiles(wall_tile)
	# número de salas varia por andar
	var num_rooms := rng.randi_range(3, 6)
	var rooms: Array = []
	var cur_y := 2
	for i in range(num_rooms):
		var rw := rng.randi_range(6, 18)
		var rh := rng.randi_range(4, 8)
		if cur_y + rh > MAP_H - 2:
			break
		var rx := 4 + rng.randi_range(0, maxi(0, MAP_W - rw - 8))
		rooms.append({"x": rx, "y": cur_y, "w": rw, "h": rh})
		for y in range(cur_y, cur_y + rh):
			for x in range(rx, rx + rw):
				_set_floor(x, y, floor_tile)
		# nichos laterais em alguns andares
		if rng.randf() < 0.4 and rw > 8:
			var nx := rx - 2 if rx > 3 else rx + rw
			var ny := cur_y + 1
			for y in range(ny, mini(ny + 3, cur_y + rh)):
				for x in range(nx, nx + 3):
					_set_floor(x, y, floor_tile)
		cur_y += rh + rng.randi_range(2, 4)
	# corredores em L (largura variavel) ligam as salas
	for i in range(1, rooms.size()):
		_carve_corridor(_room_center(rooms[i - 1]), _room_center(rooms[i]), floor_tile, rng.randi_range(1, 2))
	# portal de saída na primeira sala
	if not rooms.is_empty():
		var r0: Dictionary = rooms[0]
		var portal_cell := Vector2i(int(r0["x"]) + int(r0["w"]) / 2, int(r0["y"]) + int(r0["h"]) - 1)
		_set_tile(portal_cell.x, portal_cell.y, 3)
		_set_tile(portal_cell.x + 1, portal_cell.y, 3)
		_mode_start_pos = _cells_to_pos(_room_center(r0))
	else:
		_mode_start_pos = cell_center(32, 32)
	# garante o centro do andar sempre caminhavel
	for d in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		_set_floor(32 + d.x, 32 + d.y, floor_tile)


const TOWER_BIOME_CYCLE := ["dungeon", "cave", "ruins", "volcanic", "frozen", "shadow"]
const ARENA_BIOME_CYCLE := ["forest", "swamp", "frozen", "ruins", "cave", "shadow"]


func _tower_biome_for(level: int) -> String:
	return str(TOWER_BIOME_CYCLE[((maxi(1, level) - 1) / 10) % TOWER_BIOME_CYCLE.size()])


func _arena_biome_for(wave: int) -> String:
	return str(ARENA_BIOME_CYCLE[((maxi(1, wave) - 1) / 5) % ARENA_BIOME_CYCLE.size()])


func _apply_biome_tint(enemy: Enemy, biome: String) -> void:
	if not is_instance_valid(enemy):
		return
	var kind_tints: Dictionary = Enemy.BIOME_TINTS.get(enemy.kind, {})
	var c: Color = kind_tints.get(biome, Color.WHITE)
	enemy._tint = c
	if enemy.sprite != null:
		enemy.sprite.modulate = c


func _apply_tower_biome_tints(level: int) -> void:
	var biome := _tower_biome_for(level)
	for enemy in enemies:
		_apply_biome_tint(enemy, biome)


func _apply_arena_biome_tints(wave: int) -> void:
	var biome := _arena_biome_for(wave)
	for enemy in enemies:
		_apply_biome_tint(enemy, biome)


func _build_arena_layout(wave: int) -> void:
	## Layout dedicado da Arena: área aberta com muros, pilares e variação por onda.
	rng.seed = map_seed + wave * 17191
	_mode_floor_cells.clear()
	_mode_floor_lookup.clear()
	var wall_tile := 5
	var floor_tile := 2 if rng.randf() < 0.5 else 4
	# base: tudo parede (mapa exclusivo da arena)
	_fill_tiles(wall_tile)
	# dimensões da arena variam por onda
	var margin := rng.randi_range(4, 9)
	var ax0 := margin
	var ay0 := margin
	var ax1 := MAP_W - margin
	var ay1 := MAP_H - margin
	# forma: retangular, L, ou cruz (aleatória)
	var shape := rng.randi_range(0, 2)
	for y in range(ay0 + 1, ay1 - 1):
		for x in range(ax0 + 1, ax1 - 1):
			if shape == 0:
				_set_floor(x, y, floor_tile)
			elif shape == 1:
				# L: remove canto superior direito
				if not (x > (ax0 + ax1) / 2 and y < (ay0 + ay1) / 2):
					_set_floor(x, y, floor_tile)
			else:
				# cruz: só centro horizontal e vertical
				var midx := (ax0 + ax1) / 2
				var midy := (ay0 + ay1) / 2
				if abs(x - midx) <= 4 or abs(y - midy) <= 4:
					_set_floor(x, y, floor_tile)
	# centro da arena: ponto inicial do jogador
	var center := Vector2i((ax0 + ax1) / 2, (ay0 + ay1) / 2)
	for d in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1)]:
		_set_floor(center.x + d.x, center.y + d.y, floor_tile)
	# pilares/obstáculos internos, quantidade varia por onda (nunca no centro)
	var pillar_count := mini(18, rng.randi_range(2, 6 + wave / 5))
	for p in range(pillar_count):
		var px := rng.randi_range(ax0 + 2, ax1 - 5)
		var py := rng.randi_range(ay0 + 2, ay1 - 5)
		var pw := rng.randi_range(1, 3)
		var ph := rng.randi_range(1, 3)
		for y in range(py, py + ph):
			for x in range(px, px + pw):
				if abs(x - center.x) <= 2 and abs(y - center.y) <= 2:
					continue
				_set_block(x, y, wall_tile)
	# portal de saída (próximo ao topo da arena)
	var portal_x := clampi(center.x, 1, MAP_W - 3)
	var portal_y := clampi(ay0 + 1, 1, MAP_H - 2)
	_set_tile(portal_x, portal_y, 3)
	_set_tile(portal_x + 1, portal_y, 3)
	_mode_start_pos = _cells_to_pos(center)


func enter_dungeon(dungeon_id: int) -> void:
	if not is_dungeon_unlocked(dungeon_id):
		return
	if not _begin_mode():
		return
	active_dungeon = dungeon_id
	active_tower = -1
	current_arena_wave = 0
	tower_infinite = false
	survival_wave = 0
	active_mode = "dungeon"
	current_region = REGION_DUNGEON
	dungeon_level = 1 + int(dungeon_id / 2)
	dungeon_enemies_killed = 0
	_build_dungeon_layout(dungeon_id)
	player.global_position = _mode_start_pos
	_mode_started_at = clock
	_mode_damage = 0.0
	SaveManager.save_game(build_save())
	if has_node("/root/AudioManager"):
		AudioManager.play_music("dungeon")


func exit_dungeon() -> void:
	if player == null:
		return
	active_dungeon = -1
	active_mode = "none"
	dungeon_level = 1
	dungeon_enemies_killed = 0
	_end_mode()
	if has_node("/root/AudioManager"):
		AudioManager.play_music(_current_region_music())


func _on_miniboss_defeated(dungeon_id: int) -> void:
	dungeon_enemies_killed += 1
	if dungeon_enemies_killed >= 10 + dungeon_level * 3:
		_complete_dungeon(dungeon_id, false)


func _on_boss_defeated(dungeon_id: int) -> void:
	_complete_dungeon(dungeon_id, true)


func _complete_dungeon(dungeon_id: int, boss_defeated: bool) -> void:
	unlock_dungeon(dungeon_id)
	if dungeon_id + 1 < DUNGEON_TOTAL:
		unlock_dungeon(dungeon_id + 1)
	var lvl := dungeon_level
	var rewards := {"gold": 100 + lvl * 50, "exp": 200 + lvl * 20}
	if boss_defeated:
		rewards["gold"] = int(rewards["gold"]) + 500
		rewards["exp"] = int(rewards["exp"]) + 500
		give_item("potion")
	if player != null:
		rewards["gold"] = int(rewards["gold"]) + _apply_perf_bonus("d%d" % dungeon_id, 75.0, int(rewards["gold"]))
		player.gold += int(rewards["gold"])
		player.gain_xp(int(rewards["exp"]))
		player.stats_changed.emit()
	_unlock("ach_dungeon")
	quest_event("dungeon", 1, dungeon_id)
	dungeon_level = 1
	active_dungeon = -1
	exit_dungeon()
	var toast_key := "dungeon_clear_boss" if boss_defeated else "dungeon_clear"
	emit_signal("toast_event", Loc.t(toast_key, [dungeon_id + 1, int(rewards["gold"]), int(rewards["exp"])]))
	if player != null:
		SaveManager.save_game(build_save())


## Endgame Systems

const TOWER_TOTAL := 100
const ARENA_WAVE_TOTAL := 50
const SECRET_BOSS_TOTAL := 3

var active_tower := -1
var current_arena_wave := 0
var is_post_game := false
var secret_bosses_defeated := 0
var tower_levels_unlocked: Array = []
var arena_waves_unlocked: Array = []


func unlock_tower_level(level: int) -> void:
	if level >= 1 and level <= TOWER_TOTAL:
		while tower_levels_unlocked.size() < level:
			tower_levels_unlocked.append(0)
		tower_levels_unlocked[level - 1] = 1
		if player != null:
			SaveManager.save_game(build_save())


func is_tower_level_unlocked(level: int) -> bool:
	if level < 1 or level > TOWER_TOTAL:
		return false
	if level == 1:
		return true
	return level <= tower_levels_unlocked.size() and int(tower_levels_unlocked[level - 1]) == 1


func tower_enemy_level(level: int) -> int:
	## Dificuldade crescente: andares 1-5 = nivel 1, 96-100 = nivel 20.
	return clampi(1 + int((maxi(1, level) - 1) / 5), 1, 20)


func tower_enemy_count(level: int) -> int:
	return 4 + mini(maxi(1, level), 10)


func _spawn_tower_enemies(level: int) -> void:
	if entities == null:
		return
	var lvl := tower_enemy_level(level)
	var count := tower_enemy_count(level)
	for i in count:
		var enemy_name := get_enemy_for_level(lvl)
		spawn_enemy(enemy_name, lvl, _random_floor_pos(_mode_start_pos, 240.0), "", _roll_rarity(lvl))
	# a cada 10 andares, um guardiao elite extra
	if level % 10 == 0:
		var elite_kind: String = DUNGEON_MINIBOSS[(level / 10 - 1) % DUNGEON_MINIBOSS.size()]
		spawn_enemy(elite_kind, mini(20, lvl + 1), _random_floor_pos(_mode_start_pos, 360.0), "", "elite")


func enter_tower(level: int) -> void:
	if not is_tower_level_unlocked(level):
		return
	if not _begin_mode():
		return
	active_tower = level
	active_dungeon = -1
	current_arena_wave = 0
	tower_infinite = false
	survival_wave = 0
	active_mode = "tower"
	current_region = REGION_TOWER
	_build_tower_layout(level)
	_spawn_tower_enemies(level)
	_apply_tower_biome_tints(level)
	player.global_position = _mode_start_pos
	_mode_started_at = clock
	_mode_damage = 0.0
	SaveManager.save_game(build_save())
	if has_node("/root/AudioManager"):
		AudioManager.play_music("tower")


func unlock_arena_wave(wave: int) -> void:
	if wave >= 1 and wave <= ARENA_WAVE_TOTAL:
		while arena_waves_unlocked.size() < wave:
			arena_waves_unlocked.append(0)
		arena_waves_unlocked[wave - 1] = 1
		if player != null:
			SaveManager.save_game(build_save())


func is_arena_wave_unlocked(wave: int) -> bool:
	if wave < 1 or wave > ARENA_WAVE_TOTAL:
		return false
	if wave == 1:
		return true
	return wave <= arena_waves_unlocked.size() and int(arena_waves_unlocked[wave - 1]) == 1


const ARENA_PATTERN_CYCLE := ["swarm", "mixed", "agile", "undead", "elite"]


func arena_pattern_for(wave: int) -> String:
	## Padrao de inimigos da onda: 5 padroes em ciclo (1=enxame, 2=variado,
	## 3=ageis, 4=mortos-vivos, 5=elite) - 50 ondas = 10 ciclos completos.
	return str(ARENA_PATTERN_CYCLE[(maxi(1, wave) - 1) % ARENA_PATTERN_CYCLE.size()])


func arena_enemy_level(wave: int) -> int:
	## Dificuldade crescente: onda 1 = nivel 1, onda 50 = nivel 17.
	return clampi(1 + int((maxi(1, wave) - 1) / 3), 1, 20)


func _arena_wave_kinds(wave: int) -> Array:
	var out: Array = []
	var w := maxi(1, wave)
	var pool: Array = []
	match arena_pattern_for(w):
		"swarm":
			pool = ["slime", "wolf", "goblin", "spider"]
			for i in 4 + mini(w / 2, 8):
				out.append(pool[(i + w) % pool.size()])
		"mixed":
			for i in 3 + mini(w / 3, 7):
				out.append(get_enemy_for_level(arena_enemy_level(w)))
		"agile":
			pool = ["spider", "wolf", "wraith", "fire_elemental", "ice_elemental"]
			for i in 3 + mini(w / 3, 7):
				out.append(pool[(i + w) % pool.size()])
		"undead":
			pool = ["skeleton", "zombie", "wraith", "corrupted_knight"]
			for i in 3 + mini(w / 3, 7):
				out.append(pool[(i + w) % pool.size()])
		"elite":
			for i in 2 + mini(w / 5, 4):
				out.append(get_enemy_for_level(arena_enemy_level(w)))
			var elite_kind: String = DUNGEON_MINIBOSS[((w / 5) - 1) % DUNGEON_MINIBOSS.size()]
			out.append(elite_kind)
	return out


func enter_arena(wave: int) -> void:
	if not is_arena_wave_unlocked(wave):
		return
	if not _begin_mode():
		return
	current_arena_wave = wave
	active_dungeon = -1
	active_tower = -1
	tower_infinite = false
	survival_wave = 0
	active_mode = "arena"
	current_region = REGION_ARENA
	_build_arena_layout(wave)
	var lvl := arena_enemy_level(wave)
	for enemy_name in _arena_wave_kinds(wave):
		spawn_enemy(str(enemy_name), lvl, _random_floor_pos(_mode_start_pos, 240.0), "", _roll_rarity(lvl))
	_apply_arena_biome_tints(wave)
	player.global_position = _mode_start_pos
	_mode_started_at = clock
	_mode_damage = 0.0
	SaveManager.save_game(build_save())
	if has_node("/root/AudioManager"):
		AudioManager.play_music("arena")


func exit_tower() -> void:
	if player == null:
		return
	active_tower = -1
	tower_infinite = false
	active_mode = "none"
	_end_mode()
	if has_node("/root/AudioManager"):
		AudioManager.play_music(_current_region_music())


func exit_arena() -> void:
	if player == null:
		return
	current_arena_wave = 0
	active_mode = "none"
	_end_mode()
	if has_node("/root/AudioManager"):
		AudioManager.play_music(_current_region_music())


func try_spawn_secret_boss(position: Vector2) -> bool:
	if secret_bosses_defeated >= SECRET_BOSS_TOTAL or entities == null:
		return false
	var secret_boss := spawn_enemy("boss", 20 + secret_bosses_defeated * 5, position)
	secret_boss.is_boss = true
	secret_boss.name = "secret_boss_%d" % (secret_bosses_defeated + 1)
	secret_bosses_defeated += 1
	return true


func on_secret_boss_defeated() -> void:
	var exclusive_items := ["unique_weapon1", "unique_armor1", "secret_talent1"]
	var dropped_item: String = exclusive_items.pick_random()
	add_item(dropped_item, 1)
	if player != null:
		player.gold += 500
		player.gain_xp(800)
		player.stats_changed.emit()
	_unlock("ach_secret")
	quest_event("boss", 1, "secret")
	emit_signal("toast_event", Loc.t("secret_boss_defeated", [ItemDB.display_name(dropped_item, Loc.lang)]))
	SaveManager.save_game(build_save())


func start_post_game() -> void:
	is_post_game = true
	tower_infinite_unlocked = true
	tower_levels_unlocked = []
	for i in range(TOWER_TOTAL):
		tower_levels_unlocked.append(1)
	arena_waves_unlocked = []
	for i in range(ARENA_WAVE_TOTAL):
		arena_waves_unlocked.append(1)
	if player != null:
		player._apply_base(1)
		player.sp = player.max_sp
		for skill in player.skills:
			if skill is Dictionary and skill.has("nivel_desbloqueio"):
				skill["nivel_desbloqueio"] = 1
		player.stats_changed.emit()
		SaveManager.save_game(build_save())
	emit_signal("toast_event", Loc.t("postgame_on"))


func exit_post_game() -> void:
	is_post_game = false
	if player != null:
		_load_region_map(get_region_from_position(player.global_position))
	emit_signal("toast_event", Loc.t("region_return"))


# ======================================================================
# EXPANSÃO — FASE 01/03: regiões jogáveis, marcos, recursos e RegionManager
# ======================================================================
func _connect_region_manager() -> void:
	if not is_instance_valid(RegionManager):
		return
	if not RegionManager.spawn_enemy_requested.is_connected(_on_rm_spawn_enemy):
		RegionManager.spawn_enemy_requested.connect(_on_rm_spawn_enemy)
	if not RegionManager.resource_spawn_requested.is_connected(_on_rm_resource):
		RegionManager.resource_spawn_requested.connect(_on_rm_resource)
	if not RegionManager.toast_requested.is_connected(_on_rm_toast):
		RegionManager.toast_requested.connect(_on_rm_toast)


func _sync_region_manager() -> void:
	if not is_instance_valid(RegionManager):
		return
	RegionManager.current_region = active_region
	for i in range(RegionManager.region_unlocked.size()):
		RegionManager.region_unlocked[i] = is_region_unlocked(i)


func _on_rm_spawn_enemy(enemy_name: String, level: int, _position: Vector2) -> void:
	if active_region <= 0 or active_mode != "none" or entities == null or player == null:
		return
	var aliases := {"deer": "wolf", "goat": "goblin", "bandit": "orc", "fox": "spider"}
	var kind := str(aliases.get(enemy_name, enemy_name))
	if not Enemy.ANIM_CELL.has(kind):
		kind = "slime"
	var lvl := clampi(level + active_region, 1, 20)
	spawn_enemy(kind, lvl, _random_floor_pos(player.global_position, 240.0), region_theme(active_region), _roll_rarity(lvl))


func _on_rm_resource(res_type: String, count: int) -> void:
	if active_region <= 0 or active_mode != "none" or entities == null or player == null:
		return
	var item := _rm_resource_item(res_type)
	for i in maxi(1, count):
		_spawn_resource_node(item, _random_floor_pos(player.global_position, 160.0))


func _on_rm_toast(text: String) -> void:
	if active_region > 0:
		emit_signal("toast_event", text)


func _rm_resource_item(res_type: String) -> String:
	match res_type:
		"wood", "stone", "iron_ore", "copper_ore", "sand", "mud", "ice_shard", "gold":
			return res_type
		"rock":
			return "stone"
		"herb1", "herb2", "herb3", "herb4", "herb5":
			return res_type
		"grass", "seed":
			return "herb1"
	return str(REGION_RESOURCES.get(active_region, ["herb1"])[0])


func region_theme(region_id: int) -> String:
	return str(REGION_BIOME.get(region_id, "plains"))


func is_region_unlocked(region_id: int) -> bool:
	return region_id >= 0 and region_id < region_unlocked.size() and bool(region_unlocked[region_id])


func _all_regions_visited() -> bool:
	for i in range(1, REGION_TOTAL + 1):
		if not visited_regions.has(i):
			return false
	return true


func _region_const_for(region_id: int) -> Vector2i:
	match region_id:
		1:
			return REGION_FOREST
		2:
			return REGION_PLAINS
		3:
			return REGION_MOUNTAINS
		4:
			return REGION_DESERT
		5:
			return REGION_ICE
		6:
			return REGION_SWAMP
	return REGION_BASE


func _region_floor_main(region_id: int) -> int:
	return int(REGION_FLOOR.get(region_id, 1))


func _region_floor_alt(region_id: int) -> int:
	return int(REGION_FLOOR_ALT.get(region_id, 0))


func _region_exit_cell() -> Vector2i:
	return Vector2i(32, 41)


func _region_start_cell() -> Vector2i:
	return Vector2i(32, 36)


## Sorteia uma célula de chão da região longe do início, da saída, dos marcos e dos outros usos.
func _region_random_cell_away(away_from_start: float, away_between: float) -> Vector2i:
	var start_px := _cells_to_pos(_region_start_cell())
	var exit_px := _cells_to_pos(_region_exit_cell())
	for attempt in range(240):
		var c := Vector2i(rng.randi_range(3, MAP_W - 4), rng.randi_range(3, MAP_H - 4))
		if not _mode_floor_lookup.has(c):
			continue
		var p := _cells_to_pos(c)
		if p.distance_to(start_px) < away_from_start * TILE:
			continue
		if p.distance_to(exit_px) < 3.5 * TILE:
			continue
		var ok := true
		for lm in region_landmarks:
			if p.distance_to(lm["pos"]) < away_between * TILE:
				ok = false
				break
		if not ok:
			continue
		for rn in resource_nodes:
			if p.distance_to(rn["pos"]) < 1.6 * TILE:
				ok = false
				break
		if not ok:
			continue
		return c
	return Vector2i(rng.randi_range(4, MAP_W - 5), rng.randi_range(4, MAP_H - 5))


func _make_world_label(parent: Node2D, text: String, y_offset: float) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = Vector2(-95.0, y_offset)
	lbl.size = Vector2(190.0, 18.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.75))
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
	lbl.add_theme_constant_override("outline_size", 4)
	parent.add_child(lbl)
	return lbl


func _region_add_prop(tex_path: String, pos: Vector2, radius: float, scale_val: float, cell: Vector2i) -> void:
	var body := StaticBody2D.new()
	body.position = pos
	body.z_index = 1
	var spr := Sprite2D.new()
	if ResourceLoader.exists(tex_path):
		spr.texture = load(tex_path)
	spr.scale = Vector2(scale_val, scale_val)
	body.add_child(spr)
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = radius
	col.shape = shape
	body.add_child(col)
	entities.add_child(body)
	_region_nodes.append(body)
	_mode_floor_lookup.erase(cell)
	_mode_floor_cells.erase(cell)


func _region_add_npc_marker(npc_type: String, pos: Vector2) -> void:
	var node := Node2D.new()
	node.position = pos
	node.z_index = 1
	_add_sprite_texture("res://assets/sprites/objects/npc_merchant.png", Vector2.ZERO, 1.0, node)
	var kind := npc_type.capitalize()
	_make_world_label(node, kind, -60.0)
	entities.add_child(node)
	_region_nodes.append(node)
	var c := Vector2i(int(pos.x / TILE), int(pos.y / TILE))
	_mode_floor_lookup.erase(c)
	_mode_floor_cells.erase(c)


func _resource_name(item: String) -> String:
	if item == "gold":
		return Loc.t("gold")
	return ItemDB.display_name(item, Loc.lang)


func _resource_visual(item: String) -> Array:
	match item:
		"wood":
			return ["res://assets/sprites/objects/tree.png", 0.7, Color(1.0, 1.0, 1.0)]
		"stone", "iron_ore", "copper_ore", "sand", "mud":
			return ["res://assets/sprites/objects/rock.png", 0.7, Color(1.0, 1.0, 1.0)]
		"gold":
			return ["res://assets/icons/items/crystal.png", 0.5, Color(1.0, 0.85, 0.3)]
	return ["res://assets/icons/items/crystal.png", 0.45, Color(0.55, 1.0, 0.6)]


func _spawn_resource_node(item: String, pos: Vector2) -> void:
	if entities == null:
		return
	var visual := _resource_visual(item)
	var node := Node2D.new()
	node.position = pos
	node.z_index = 1
	var spr := Sprite2D.new()
	if ResourceLoader.exists(str(visual[0])):
		spr.texture = load(str(visual[0]))
	var sc := float(visual[1])
	spr.scale = Vector2(sc, sc)
	spr.modulate = visual[2]
	node.add_child(spr)
	entities.add_child(node)
	_region_nodes.append(node)
	resource_nodes.append({"pos": pos, "item": item, "node": node, "ready": true, "respawn": 0.0})


func _update_resources(delta: float) -> void:
	for rn in resource_nodes:
		if bool(rn["ready"]):
			continue
		rn["respawn"] = float(rn["respawn"]) - delta
		if float(rn["respawn"]) <= 0.0:
			rn["ready"] = true
			var node = rn.get("node")
			if node != null and is_instance_valid(node):
				node.visible = true


func _gather_resource(i: int) -> void:
	if i < 0 or i >= resource_nodes.size():
		return
	var rn: Dictionary = resource_nodes[i]
	if not bool(rn["ready"]):
		return
	var item := str(rn["item"])
	var amount := 1 + (1 if rng.randf() < 0.25 else 0)
	rn["ready"] = false
	rn["respawn"] = 45.0
	var node = rn.get("node")
	if node != null and is_instance_valid(node):
		node.visible = false
	if item == "gold":
		player.gold += 25 * amount
	else:
		add_item(item, amount)
	toast_loc("res_gather", [_resource_name(item), amount])
	spawn_particles(rn["pos"], 10, Color(0.7, 1.0, 0.7), 110.0, 0.3)
	AudioManager.play_sfx("coin")
	player.stats_changed.emit()
	SaveManager.save_game(build_save())


func _place_landmark(kind: String, pos: Vector2) -> void:
	var tex := "res://assets/sprites/structures/portal_energy.png"
	var sc := 0.7
	var mod := Color(1.0, 1.0, 1.0)
	match kind:
		"town":
			tex = "res://assets/sprites/structures/market.png"
			sc = 0.55
		"temple":
			tex = "res://assets/sprites/objects/shrine.png"
			sc = 1.0
		"gate":
			tex = "res://assets/sprites/structures/dungeon_portal.png"
			sc = 0.5
		"cave":
			tex = "res://assets/sprites/objects/rock.png"
			sc = 1.7
		"ruin":
			tex = "res://assets/sprites/structures/ranking_obelisk.png"
			sc = 0.55
		"secret":
			tex = "res://assets/sprites/structures/portal_energy.png"
			sc = 0.7
			mod = Color(0.85, 0.6, 1.0)
	var node := Node2D.new()
	node.position = pos
	node.z_index = 1
	var spr := _add_sprite_texture(tex, Vector2.ZERO, sc, node)
	spr.modulate = mod
	_make_world_label(node, Loc.t(str(LANDMARK_NAMES.get(kind, "lm_town"))), -78.0)
	entities.add_child(node)
	_region_nodes.append(node)
	region_landmarks.append({"kind": kind, "pos": pos, "node": node, "label": Loc.t(str(LANDMARK_NAMES.get(kind, "lm_town"))), "used": false})


func _use_landmark(i: int) -> void:
	if i < 0 or i >= region_landmarks.size() or player == null:
		return
	var lm: Dictionary = region_landmarks[i]
	var kind := str(lm["kind"])
	var key := "%d:%s" % [active_region, kind]
	match kind:
		"town":
			player.heal(player.max_hp)
			player.sp = player.max_sp
			player.mp = player.max_mp
			player.stats_changed.emit()
			if not landmarks_used.has(key):
				landmarks_used[key] = true
				player.potions += 1
				toast_loc("lm_town_gift")
			else:
				toast_loc("lm_town_rest")
			AudioManager.play_sfx("levelup")
			SaveManager.save_game(build_save())
		"temple":
			player.heal(player.max_hp)
			player.sp = player.max_sp
			player.mp = player.max_mp
			if not landmarks_used.has(key):
				landmarks_used[key] = true
				fast_travel[active_region] = true
				player.gain_xp(50)
				toast_loc("lm_temple_first", [Loc.t("region_%d" % active_region)])
				quest_event("temple", 1, active_region)
				AudioManager.play_sfx("levelup")
				_spawn_fx_ring(lm["pos"], 120.0, Color(0.5, 0.9, 1.0), 0.5)
				SaveManager.save_game(build_save())
			else:
				toast_loc("lm_temple_rest")
			player.stats_changed.emit()
		"cave":
			if bool(lm["used"]):
				toast_loc("lm_done")
				return
			lm["used"] = true
			region_landmarks[i] = lm
			var biome := region_theme(active_region)
			for k in 3 + active_region % 2:
				var lvl := 2 + active_region
				spawn_enemy(get_enemy_for_biome(biome), lvl, _random_floor_pos(lm["pos"], 120.0), biome, _roll_rarity(lvl))
			toast_loc("lm_cave_warn")
			quest_event("cave", 1, active_region)
			AudioManager.play_sfx("hurt")
			start_shake(4.0, 0.2)
		"ruin":
			if bool(lm["used"]):
				toast_loc("lm_done")
				return
			lm["used"] = true
			region_landmarks[i] = lm
			var gold := 40 + active_region * 25
			player.gold += gold
			var mat := str(ItemDB.REGION_MATERIALS.get(active_region, "monster_fang"))
			add_item(mat, 2)
			toast_loc("lm_ruin_loot", [gold, ItemDB.display_name(mat, Loc.lang)])
			quest_event("ruin", 1, active_region)
			AudioManager.play_sfx("coin")
			player.stats_changed.emit()
			SaveManager.save_game(build_save())
		"secret":
			if bool(lm["used"]):
				toast_loc("lm_done")
				return
			lm["used"] = true
			region_landmarks[i] = lm
			if secret_bosses_defeated >= SECRET_BOSS_TOTAL:
				toast_loc("lm_secret_none")
				return
			if try_spawn_secret_boss(lm["pos"] + Vector2(0.0, 110.0)):
				toast_loc("lm_secret_spawn")
				AudioManager.play_sfx("skill")
				start_shake(6.0, 0.3)
				_spawn_fx_ring(lm["pos"], 150.0, Color(0.75, 0.4, 1.0), 0.5)
		"gate":
			var did := active_region - 1
			if not is_dungeon_unlocked(did):
				toast_loc("lm_gate_locked")
				AudioManager.play_sfx("ui")
				return
			toast_loc("lm_gate_enter", [did + 1])
			exit_region()
			enter_dungeon(did)


func _build_region_layout(region_id: int) -> void:
	_clear_region_objects()
	rng.seed = map_seed + region_id * 9001
	_mode_floor_cells.clear()
	_mode_floor_lookup.clear()
	var floor_main := _region_floor_main(region_id)
	var floor_alt := _region_floor_alt(region_id)
	var wall_tile := 4 if region_id == 5 else 5
	# piso do bioma e borda fechada
	for y in range(MAP_H):
		for x in range(MAP_W):
			var idx := floor_main
			if rng.randf() < 0.14:
				idx = floor_alt
			if x == 0 or y == 0 or x == MAP_W - 1 or y == MAP_H - 1:
				_set_tile(x, y, wall_tile)
			else:
				_set_tile(x, y, idx)
				_mode_floor_lookup[Vector2i(x, y)] = true
				_mode_floor_cells.append(Vector2i(x, y))
	# lagos / obstáculos de água
	var ponds := 2 + region_id % 2
	for i in ponds:
		var cx := rng.randi_range(8, MAP_W - 9)
		var cy := rng.randi_range(8, MAP_H - 9)
		if Vector2(cx, cy).distance_to(Vector2(32.0, 40.0)) < 12.0:
			continue
		var rx := rng.randi_range(3, 5)
		var ry := rng.randi_range(2, 4)
		for y in range(cy - ry, cy + ry + 1):
			for x in range(cx - rx, cx + rx + 1):
				var dx := float(x - cx) / float(rx)
				var dy := float(y - cy) / float(ry)
				if dx * dx + dy * dy <= 1.0 and x > 1 and y > 1 and x < MAP_W - 2 and y < MAP_H - 2:
					_set_block(x, y, 3)
	# início e portal de saída garantidos
	var start_cell := _region_start_cell()
	var exit_cell := _region_exit_cell()
	for c in [start_cell, exit_cell, Vector2i(32, 40)]:
		_set_floor(c.x, c.y, floor_main)
	_region_start_pos = _cells_to_pos(start_cell)
	_region_exit_pos = _cells_to_pos(exit_cell)
	var portal := _add_sprite_texture("res://assets/sprites/structures/portal_energy.png", Vector2.ZERO, 0.7, null)
	var portal_node := Node2D.new()
	portal_node.position = _region_exit_pos
	portal_node.z_index = 1
	portal.position = Vector2.ZERO
	portal_node.add_child(portal)
	_make_world_label(portal_node, Loc.t("portal_to", [Loc.t("region_base")]), -58.0)
	entities.add_child(portal_node)
	_region_nodes.append(portal_node)
	# vegetação e pedras decorativas (obstáculos com colisão) dão vida ao bioma
	var tree_chance := 0.62
	match region_id:
		3, 4:
			tree_chance = 0.22
		5:
			tree_chance = 0.12
		6:
			tree_chance = 0.48
	var deco_count := 30 + region_id * 2
	for i in deco_count:
		var dcell := _region_random_cell_away(7.0, 4.0)
		if not _mode_floor_lookup.has(dcell):
			continue
		var dpos := _cells_to_pos(dcell)
		if rng.randf() < tree_chance:
			_region_add_prop("res://assets/sprites/objects/tree.png", dpos, 16.0, rng.randf_range(0.75, 1.0), dcell)
		else:
			_region_add_prop("res://assets/sprites/objects/rock.png", dpos, 18.0, rng.randf_range(0.7, 1.05), dcell)
	# marcos da região: vila, templo, portal de masmorra, caverna, ruínas e área secreta
	for kind in LANDMARK_KINDS:
		var cell := _region_random_cell_away(8.0, 5.0)
		_place_landmark(str(kind), _cells_to_pos(cell))
	# spawns de bioma do RegionManager (árvores, rochas, NPCs e recursos)
	_sync_region_manager()
	RegionManager._load_region_map(region_id)
	for sp in RegionManager.last_biome_spawns:
		var kind := str(sp.get("kind", ""))
		var cell := _region_random_cell_away(6.0, 3.0)
		var pos := _cells_to_pos(cell)
		match kind:
			"tree":
				_region_add_prop("res://assets/sprites/objects/tree.png", pos, 16.0, 0.9, cell)
			"rock":
				_region_add_prop("res://assets/sprites/objects/rock.png", pos, 20.0, 0.9, cell)
			"resource":
				_spawn_resource_node(_rm_resource_item(str(sp.get("type", "herb1"))), pos)
			"npc":
				_region_add_npc_marker(str(sp.get("type", "merchant")), pos)
	# recursos garantidos de coleta (renováveis)
	var pool: Array = REGION_RESOURCES.get(region_id, ["herb1"])
	for i in 6:
		var item := str(pool[i % pool.size()])
		_spawn_resource_node(item, _cells_to_pos(_region_random_cell_away(6.0, 3.0)))
	# viajante perdido (missão de escolta)
	if _escort_quest_active():
		_spawn_escort_npc()
	# inimigos da região e chefe mundial
	var biome := region_theme(region_id)
	var lvl := 1 + region_id
	var count := 8 + region_id * 2
	for i in count:
		var enemy_name := get_enemy_for_biome(biome)
		spawn_enemy(enemy_name, lvl, _random_floor_pos(_region_start_pos, 300.0), biome, _roll_rarity(lvl))
	if region_id < world_bosses_defeated.size() and not bool(world_bosses_defeated[region_id]):
		var wb_kind := str(REGION_WORLD_BOSS.get(region_id, "troll"))
		var wb := spawn_enemy(wb_kind, lvl + 3, _random_floor_pos(_region_start_pos, 520.0), biome)
		wb.is_boss = true
		wb.name = "worldboss_%d" % region_id


func enter_region(region_id: int, keep_pos: Vector2 = Vector2.ZERO) -> bool:
	## Entra em uma região jogável (1..6). O mapa base é guardado e restaurado ao sair.
	if region_id < 1 or region_id > REGION_TOTAL or not is_region_unlocked(region_id):
		return false
	if player == null or tiles == null or entities == null:
		return false
	if active_mode != "none":
		abandon_active_mode()
	if active_region > 0:
		_exit_region_internal(false)
	if not _has_base_map_snapshot:
		_save_base_map_snapshot()
	_region_return_pos = player.global_position
	_clear_enemies()
	_set_base_entities_visible(false)
	active_region = region_id
	current_region = _region_const_for(region_id)
	_build_region_layout(region_id)
	player.global_position = _region_start_pos
	if keep_pos != Vector2.ZERO:
		var kc := Vector2i(int(keep_pos.x / TILE), int(keep_pos.y / TILE))
		if _mode_floor_lookup.has(kc):
			player.global_position = _cells_to_pos(kc)
	visited_regions[region_id] = true
	AudioManager.play_music(_current_region_music())
	toast_loc("region_enter", [Loc.t("region_%d" % region_id)])
	quest_event("explore", 1, region_id)
	AudioManager.play_sfx("ui")
	if _all_regions_visited():
		_unlock("ach_traveler")
	SaveManager.save_game(build_save())
	return true


func exit_region() -> void:
	_exit_region_internal(true)


func _exit_region_internal(show_toast: bool) -> void:
	if active_region <= 0:
		return
	_clear_region_objects()
	_clear_enemies()
	_set_base_entities_visible(true)
	_restore_base_map_snapshot()
	_mode_floor_cells.clear()
	_mode_floor_lookup.clear()
	active_region = 0
	current_region = REGION_BASE
	if is_instance_valid(RegionManager):
		RegionManager.current_region = 0
	if player != null:
		if _region_return_pos != Vector2.ZERO:
			player.global_position = _region_return_pos
		else:
			player.global_position = cell_center(SPAWN_TILE.x, SPAWN_TILE.y)
	_region_return_pos = Vector2.ZERO
	if entities != null:
		_spawn_enemies()
	AudioManager.play_music(_current_region_music())
	if show_toast:
		toast_loc("region_return")
		AudioManager.play_sfx("ui")
		SaveManager.save_game(build_save())


func _clear_region_objects() -> void:
	for n in _region_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_region_nodes.clear()
	region_landmarks.clear()
	resource_nodes.clear()
	_escort_npc = {}


func travel_to_region(region_id: int) -> bool:
	## Viagem rápida pelo mapa do mundo. Região 0 = voltar ao pátio.
	if region_id == 0:
		if active_region > 0:
			exit_region()
		return true
	if active_region == region_id:
		return false
	if not is_region_unlocked(region_id) or not bool(fast_travel[region_id]):
		return false
	if active_mode != "none":
		abandon_active_mode()
	return enter_region(region_id)


func unlock_region(region_id: int) -> bool:
	if region_id < 1 or region_id > REGION_TOTAL or is_region_unlocked(region_id):
		return false
	while region_unlocked.size() <= region_id:
		region_unlocked.append(false)
	region_unlocked[region_id] = true
	if is_instance_valid(RegionManager):
		RegionManager.unlock_region(region_id)
	toast_loc("region_unlock", [Loc.t("region_%d" % region_id)])
	AudioManager.play_sfx("levelup")
	SaveManager.save_game(build_save())
	return true


func _register_region_kill(region_id: int) -> void:
	region_kills[region_id] = int(region_kills.get(region_id, 0)) + 1
	var k := int(region_kills[region_id])
	if k == REGION_KILLS_TO_UNLOCK and region_id < REGION_TOTAL and not is_region_unlocked(region_id + 1):
		unlock_region(region_id + 1)


func _on_world_boss_defeated(ename: String) -> void:
	var rid := int(ename.trim_prefix("worldboss_"))
	if rid >= 0 and rid < world_bosses_defeated.size():
		world_bosses_defeated[rid] = true
	var gold := 150 + rid * 40
	var xp := 250 + rid * 60
	var mat := str(ItemDB.REGION_MATERIALS.get(rid, "monster_fang"))
	add_item(mat, 3)
	if rng.randf() < 0.5:
		add_item("elixir", 1)
	if player != null:
		player.gold += gold
		player.gain_xp(xp)
		player.stats_changed.emit()
	_unlock("ach_world_boss")
	quest_event("boss", 1, "world")
	toast_loc("worldboss_defeated", [gold, xp, ItemDB.display_name(mat, Loc.lang)])
	AudioManager.play_sfx("victory")
	SaveManager.save_game(build_save())


func _roll_rarity(lvl: int) -> String:
	var r := rng.randf()
	if r < 0.03 + lvl * 0.003:
		return "rare"
	if r < 0.16 + lvl * 0.006:
		return "elite"
	return "normal"


func _maybe_drop_material(e: Enemy) -> void:
	if player == null or rng.randf() >= 0.24:
		return
	var region_key := active_region if active_region > 0 else 0
	if active_dungeon >= 0:
		region_key = 0
	var mat := str(ItemDB.REGION_MATERIALS.get(region_key, "monster_fang"))
	if active_region > 0 and rng.randf() < 0.35:
		var pool: Array = REGION_RESOURCES.get(active_region, [])
		if not pool.is_empty():
			mat = str(pool[rng.randi_range(0, pool.size() - 1)])
	if add_item(mat, 1):
		emit_signal("toast_event", Loc.t("item_gained", [ItemDB.display_name(mat, Loc.lang)]))
	if e.rarity == "rare" and rng.randf() < 0.25:
		add_item("elixir", 1)


# ======================================================================
# EXPANSÃO — FASE 05: itens, equipamentos, forja e missões
# ======================================================================
func add_item(id: String, count: int = 1) -> bool:
	if player == null or count <= 0 or not ItemDB.has_item(id):
		return false
	player.add_item(id, count)
	quest_event("collect", count, id)
	player.stats_changed.emit()
	return true


func equip_item(id: String) -> bool:
	if player == null or not player.equip_item(id):
		return false
	emit_signal("toast_event", Loc.t("equip_done", [ItemDB.display_name(id, Loc.lang)]))
	_unlock("ach_equipped")
	quest_event("equip", 1, id)
	AudioManager.play_sfx("coin")
	SaveManager.save_game(build_save())
	return true


func unequip_item(slot: String) -> bool:
	if player == null or not player.unequip_slot(slot):
		return false
	emit_signal("toast_event", Loc.t("unequip_done", [Loc.t("slot_%s" % slot)]))
	SaveManager.save_game(build_save())
	return true


func use_item(id: String) -> bool:
	if player == null or not player.use_consumable(id):
		return false
	emit_signal("toast_event", Loc.t("item_used", [ItemDB.display_name(id, Loc.lang)]))
	SaveManager.save_game(build_save())
	return true


func can_craft(id: String) -> bool:
	var r := ItemDB.recipe(id)
	if r.is_empty() or player == null:
		return false
	if player.gold < int(r.get("gold", 0)):
		return false
	var need: Dictionary = r.get("need", {})
	for mid in need:
		if player.item_count(str(mid)) < int(need[mid]):
			return false
	return true


func craft_item(id: String) -> bool:
	if not can_craft(id):
		emit_signal("toast_event", Loc.t("craft_missing"))
		AudioManager.play_sfx("ui")
		return false
	var r := ItemDB.recipe(id)
	player.gold -= int(r.get("gold", 0))
	var need: Dictionary = r.get("need", {})
	for mid in need:
		player.remove_item(str(mid), int(need[mid]))
	var qty := ItemDB.recipe_yield(id)
	player.add_item(id, qty)
	emit_signal("toast_event", Loc.t("crafted", [ItemDB.display_name(id, Loc.lang)]))
	_unlock("ach_crafter")
	quest_event("craft", qty, id)
	AudioManager.play_sfx("coin")
	player.stats_changed.emit()
	SaveManager.save_game(build_save())
	return true


func quest_status(id: String) -> int:
	## 0 = disponível, 1 = em andamento, 2 = concluída (ou em recarga), 3 = bloqueada
	if not QuestDB.has_quest(id):
		return 3
	var e: Dictionary = quests.get(id, {})
	if bool(e.get("done", false)):
		var repeat := QuestDB.repeat_seconds(id)
		if repeat > 0:
			var elapsed := int(Time.get_unix_time_from_system()) - int(e.get("last_done", 0))
			if elapsed >= repeat:
				return 0
		return 2
	if bool(e.get("accepted", false)):
		return 1
	var req := str(QuestDB.get_quest(id).get("requires", ""))
	if req != "" and not quest_is_done(req):
		return 3
	return 0


func quest_is_done(id: String) -> bool:
	return bool((quests.get(id, {}) as Dictionary).get("done", false))


func quest_progress(id: String) -> int:
	return int((quests.get(id, {}) as Dictionary).get("progress", 0))


func quest_cooldown_left(id: String) -> int:
	var e: Dictionary = quests.get(id, {})
	if not bool(e.get("done", false)):
		return 0
	var repeat := QuestDB.repeat_seconds(id)
	if repeat <= 0:
		return 0
	return maxi(0, repeat - (int(Time.get_unix_time_from_system()) - int(e.get("last_done", 0))))


func active_quest_ids() -> Array:
	var out: Array = []
	for id in QuestDB.ORDER:
		if quest_status(id) == 1:
			out.append(id)
	return out


func accept_new_quest(id: String) -> bool:
	if quest_status(id) != 0:
		return false
	var prev_last := int((quests.get(id, {}) as Dictionary).get("last_done", 0))
	quests[id] = {"accepted": true, "progress": 0, "done": false, "last_done": prev_last}
	emit_signal("toast_event", Loc.t("quest_accept_done", [QuestDB.title(id, Loc.lang)]))
	AudioManager.play_sfx("ui")
	if str(QuestDB.get_quest(id).get("event", "")) == "escort" and active_region > 0 and active_mode == "none":
		_spawn_escort_npc()
	SaveManager.save_game(build_save())
	return true


func quest_event(event: String, amount: int = 1, filter_value = null) -> void:
	for id in QuestDB.ORDER:
		if quest_status(id) != 1:
			continue
		var q := QuestDB.get_quest(id)
		if str(q.get("event", "")) != event:
			continue
		var qf = q.get("filter", null)
		if qf != null:
			if filter_value == null or str(qf) != str(filter_value):
				continue
		var e: Dictionary = quests[id]
		var target := int(q.get("target", 1))
		e["progress"] = mini(target, int(e.get("progress", 0)) + amount)
		if int(e["progress"]) >= target:
			_complete_quest(id)


func _complete_quest(id: String) -> void:
	if not quests.has(id):
		return
	var e: Dictionary = quests[id]
	e["done"] = true
	e["accepted"] = false
	e["last_done"] = int(Time.get_unix_time_from_system())
	var q := QuestDB.get_quest(id)
	var rew: Dictionary = q.get("reward", {})
	if player != null:
		player.gold += int(rew.get("gold", 0))
		player.gain_xp(int(rew.get("xp", 0)))
		var items: Dictionary = rew.get("items", {})
		for iid in items:
			add_item(str(iid), int(items[iid]))
		player.stats_changed.emit()
	emit_signal("toast_event", Loc.t("quest_complete", [QuestDB.title(id, Loc.lang)]))
	AudioManager.play_sfx("levelup")
	SaveManager.save_game(build_save())


# ----- escolta
func _escort_quest_active() -> bool:
	for id in QuestDB.ORDER:
		if str(QuestDB.get_quest(id).get("event", "")) == "escort" and quest_status(id) == 1:
			return true
	return false


func _spawn_escort_npc() -> void:
	if active_region <= 0 or active_mode != "none" or player == null or entities == null:
		return
	if not _escort_npc.is_empty() and is_instance_valid(_escort_npc.get("node")):
		return
	var cell := _region_random_cell_away(6.0, 4.0)
	var pos := _cells_to_pos(cell)
	var node := Node2D.new()
	node.position = pos
	node.z_index = 1
	_add_sprite_texture("res://assets/sprites/objects/npc_merchant.png", Vector2.ZERO, 1.0, node)
	_make_world_label(node, Loc.t("escort_npc"), -60.0)
	entities.add_child(node)
	_region_nodes.append(node)
	_escort_npc = {"node": node, "pos": pos, "following": false}


func _start_escort() -> void:
	if _escort_npc.is_empty() or not is_instance_valid(_escort_npc.get("node")):
		return
	_escort_npc["following"] = true
	toast_loc("escort_started")
	AudioManager.play_sfx("ui")


func _update_escort(delta: float) -> void:
	if _escort_npc.is_empty():
		return
	var node = _escort_npc.get("node")
	if node == null or not is_instance_valid(node):
		_escort_npc = {}
		return
	_escort_npc["pos"] = node.global_position
	if not bool(_escort_npc.get("following", false)):
		return
	if player == null or player.dead:
		return
	var target := player.global_position + Vector2(-46.0, 20.0)
	if node.global_position.distance_to(target) > 18.0:
		node.global_position = node.global_position.move_toward(target, maxf(120.0, player.move_speed * 0.95) * delta)
	if player.global_position.distance_to(_region_exit_pos) < 105.0:
		var pos: Vector2 = node.global_position
		node.queue_free()
		_escort_npc = {}
		spawn_particles(pos, 18, Color(0.6, 0.9, 1.0), 150.0, 0.4)
		toast_loc("escort_done")
		quest_event("escort", 1)


# ======================================================================
# EXPANSÃO — FASE 04/06: armadilhas, baús de dungeon, torre infinita,
# sobrevivência, desafio individual, chefes secretos/mundiais e desempenho
# ======================================================================
func _make_mode_sprite(tex_path: String, pos: Vector2, scale_val: float) -> Node2D:
	var node := Node2D.new()
	node.position = pos
	node.z_index = 1
	_add_sprite_texture(tex_path, Vector2.ZERO, scale_val, node)
	entities.add_child(node)
	_mode_nodes.append(node)
	return node


func _make_trap_node(pos: Vector2) -> Node2D:
	var node := Node2D.new()
	node.position = pos
	node.z_index = 0
	for i in 3:
		var poly := Polygon2D.new()
		var x := (float(i) - 1.0) * 13.0
		poly.polygon = PackedVector2Array([Vector2(x - 6.0, 12.0), Vector2(x, -10.0), Vector2(x + 6.0, 12.0)])
		poly.color = Color(0.62, 0.2, 0.2, 0.92)
		node.add_child(poly)
	entities.add_child(node)
	_mode_nodes.append(node)
	return node


func _clear_mode_objects() -> void:
	for n in _mode_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_mode_nodes.clear()
	traps.clear()
	dungeon_chests.clear()


func _place_dungeon_extras(dungeon_id: int, rooms: Array, _floor_tile: int) -> void:
	dungeon_chests.clear()
	traps.clear()
	if entities == null:
		return
	# baús em duas salas do meio (nunca a primeira nem a última)
	if rooms.size() >= 4:
		for pi in [1, rooms.size() - 2]:
			var room: Dictionary = rooms[pi]
			var cell := Vector2i(int(room["x"]) + 1, int(room["y"]) + 1)
			if not _mode_floor_lookup.has(cell):
				cell = _room_center(room)
			var pos := _cells_to_pos(cell)
			var node := _make_mode_sprite("res://assets/sprites/objects/chest.png", pos, 0.8)
			dungeon_chests.append({"pos": pos, "opened": false, "node": node})
	# armadilhas de espinhos: 3 a 5 por dungeon, longe da entrada e dos baús
	var trap_count := 3 + dungeon_id % 3
	var guard := 0
	while traps.size() < trap_count and guard < 160:
		guard += 1
		var pos := _random_floor_pos(_mode_start_pos, 220.0)
		var ok := true
		for t in traps:
			if pos.distance_to(t["pos"]) < 220.0:
				ok = false
				break
		if ok:
			for c in dungeon_chests:
				if pos.distance_to(c["pos"]) < 150.0:
					ok = false
					break
		if not ok:
			continue
		traps.append({"pos": pos, "node": _make_trap_node(pos), "cd": 0.0})


func _update_traps(delta: float) -> void:
	for t in traps:
		if float(t.get("cd", 0.0)) > 0.0:
			t["cd"] = maxf(0.0, float(t["cd"]) - delta)
			continue
		if player == null or player.dead:
			continue
		if player.global_position.distance_to(t["pos"]) <= 44.0:
			t["cd"] = 2.5
			var dmg := int(player.take_damage(float(6 + dungeon_level * 4)))
			if dmg > 0:
				toast_loc("trap_hit", [dmg])
				_spawn_fx_ring(t["pos"], 60.0, Color(1.0, 0.35, 0.25), 0.25)
				AudioManager.play_sfx("hurt")


func open_dungeon_chest(i: int) -> void:
	if i < 0 or i >= dungeon_chests.size() or bool(dungeon_chests[i]["opened"]):
		return
	dungeon_chests[i]["opened"] = true
	var pos: Vector2 = dungeon_chests[i]["pos"]
	var node = dungeon_chests[i].get("node")
	if node != null and is_instance_valid(node):
		node.queue_free()
		dungeon_chests[i]["node"] = null
	var gold := rng.randi_range(30, 80) + dungeon_level * 10
	var mat := str(ItemDB.MATERIALS[rng.randi_range(0, ItemDB.MATERIALS.size() - 1)])
	if player != null:
		player.gold += gold
	add_item(mat, 2)
	if rng.randf() < 0.4:
		add_item("elixir", 1)
	toast_loc("dungeon_chest_open", [gold, ItemDB.display_name(mat, Loc.lang)])
	quest_event("chest", 1)
	AudioManager.play_sfx("coin")
	spawn_particles(pos, 16, Color(1.0, 0.9, 0.45), 140.0, 0.35)
	if player != null:
		player.stats_changed.emit()


func _apply_perf_bonus(record_key: String, par_time: float, base_gold: int) -> int:
	## Recompensa por desempenho: rapidez e luta sem dano. Guarda o melhor tempo.
	var elapsed := maxf(0.0, clock - _mode_started_at)
	if not best_times.has(record_key) or elapsed < float(best_times[record_key]):
		best_times[record_key] = elapsed
	var bonus := 0
	if elapsed <= par_time:
		var fast := int(round(float(base_gold) * 0.5))
		bonus += fast
		emit_signal("toast_event", Loc.t("perf_fast", [fast]))
	if _mode_damage <= 0.0:
		var clean := int(round(float(base_gold) * 0.25))
		bonus += clean
		emit_signal("toast_event", Loc.t("perf_clean", [clean]))
	return bonus


func is_infinite_tower_unlocked() -> bool:
	return tower_infinite_unlocked or is_post_game


func _spawn_tower_enemies_infinite(floor: int) -> void:
	if entities == null:
		return
	var lvl := clampi(1 + int((maxi(1, floor) - 1) / 5), 1, INFINITE_TOWER_MAX_LEVEL)
	var count := 4 + mini(maxi(1, floor), 10) + mini(floor / 25, 6)
	for i in count:
		spawn_enemy(get_enemy_for_level(mini(lvl, 20)), lvl, _random_floor_pos(_mode_start_pos, 240.0), "", _roll_rarity(mini(lvl, 20)))
	if floor % 10 == 0:
		var elite_kind: String = DUNGEON_MINIBOSS[(floor / 10 - 1) % DUNGEON_MINIBOSS.size()]
		spawn_enemy(elite_kind, mini(90, lvl + 1), _random_floor_pos(_mode_start_pos, 360.0), "", "elite")


func enter_infinite_tower(start_floor: int = -1) -> bool:
	## Torre Infinita: sem limite de andares. Libera após o andar 100 ou no pós-jogo.
	if player == null:
		return false
	if not is_infinite_tower_unlocked() and start_floor <= 1:
		return false
	if not _begin_mode():
		return false
	var floor := start_floor
	if floor < 1:
		floor = maxi(1, tower_infinite_best)
	active_mode = "tower"
	tower_infinite = true
	active_tower = floor
	active_dungeon = -1
	current_arena_wave = 0
	survival_wave = 0
	current_region = REGION_TOWER
	_clear_enemies()
	_clear_mode_objects()
	_build_tower_layout(floor)
	_spawn_tower_enemies_infinite(floor)
	_apply_tower_biome_tints(floor)
	player.global_position = _mode_start_pos
	_mode_started_at = clock
	_mode_damage = 0.0
	SaveManager.save_game(build_save())
	AudioManager.play_music("tower")
	emit_signal("toast_event", Loc.t("tower_infinite_enter", [floor]))
	return true


func _complete_infinite_floor(floor: int) -> void:
	if player == null:
		return
	var gold := 50 + floor * 10
	var xp := 100 + floor * 20
	gold += _apply_perf_bonus("ti%d" % floor, 50.0, gold)
	player.gold += gold
	player.gain_xp(xp)
	player.stats_changed.emit()
	tower_infinite_best = maxi(tower_infinite_best, floor + 1)
	_unlock("ach_infinite")
	emit_signal("toast_event", Loc.t("tower_infinite_floor", [floor, gold, xp]))
	# o próximo andar começa na hora (torre sem fim)
	active_tower = floor + 1
	_clear_enemies()
	_clear_mode_objects()
	_build_tower_layout(active_tower)
	_spawn_tower_enemies_infinite(active_tower)
	_apply_tower_biome_tints(active_tower)
	player.global_position = _mode_start_pos
	_mode_started_at = clock
	_mode_damage = 0.0
	SaveManager.save_game(build_save())


func is_survival_unlocked() -> bool:
	return is_post_game or (dungeon_unlocked.size() > REGION_SURVIVAL_UNLOCK and bool(dungeon_unlocked[REGION_SURVIVAL_UNLOCK]))


func _build_survival_layout(wave: int) -> void:
	_build_arena_layout(wave + 500)


func _spawn_survival_enemies(wave: int) -> void:
	if entities == null:
		return
	var lvl := clampi(wave + 1, 2, 40)
	var count := 3 + mini(wave, 8)
	for i in count:
		var kind := get_enemy_for_level(mini(lvl, 20))
		spawn_enemy(kind, lvl, _random_floor_pos(_mode_start_pos, 220.0), "", _roll_rarity(mini(lvl, 20)))
	if wave % 5 == 0:
		var elite_kind: String = DUNGEON_MINIBOSS[(wave / 5 - 1) % DUNGEON_MINIBOSS.size()]
		spawn_enemy(elite_kind, mini(45, lvl + 2), _random_floor_pos(_mode_start_pos, 320.0), "", "elite")


func enter_survival(wave: int = 1) -> void:
	## Masmorra de Sobrevivência: ondas sem fim; cada onda concluída dá ouro e XP.
	if player == null or not _begin_mode():
		return
	active_mode = "survival"
	tower_infinite = false
	survival_wave = maxi(1, wave)
	active_dungeon = -1
	active_tower = -1
	current_arena_wave = 0
	current_region = REGION_DUNGEON
	_clear_enemies()
	_clear_mode_objects()
	_build_survival_layout(survival_wave)
	_spawn_survival_enemies(survival_wave)
	player.global_position = _mode_start_pos
	_mode_started_at = clock
	_mode_damage = 0.0
	SaveManager.save_game(build_save())
	AudioManager.play_music("dungeon")
	emit_signal("toast_event", Loc.t("survival_enter", [survival_wave]))


func _complete_survival_wave() -> void:
	var wave := survival_wave
	var gold := 30 + wave * 8
	var xp := 60 + wave * 10
	if player != null:
		player.gold += gold
		player.gain_xp(xp)
		player.stats_changed.emit()
	survival_best = maxi(survival_best, wave)
	_unlock("ach_survival")
	emit_signal("toast_event", Loc.t("survival_wave", [wave, gold, xp]))
	# próxima onda na hora
	survival_wave = wave + 1
	_clear_enemies()
	_clear_mode_objects()
	_build_survival_layout(survival_wave)
	_spawn_survival_enemies(survival_wave)
	if player != null:
		player.global_position = _mode_start_pos
	_mode_started_at = clock
	_mode_damage = 0.0
	SaveManager.save_game(build_save())


func exit_survival() -> void:
	if player == null:
		return
	survival_wave = 0
	active_mode = "none"
	_end_mode()
	AudioManager.play_music(_current_region_music())


func is_hero_challenge_done(char_id: int) -> bool:
	return char_challenges_done.has(char_id)


func _spawn_hero_rival(cid: int) -> void:
	if entities == null:
		return
	var lvl := 3 + (cid % 5)
	var kind: String = str(DUNGEON_MINIBOSS[cid % DUNGEON_MINIBOSS.size()])
	var rival := spawn_enemy(kind, lvl, _random_floor_pos(_mode_start_pos, 300.0))
	rival.is_boss = true
	rival.name = "rival_%d" % cid
	for i in 2:
		spawn_enemy(get_enemy_for_level(mini(lvl, 20)), maxi(1, lvl - 1), _random_floor_pos(_mode_start_pos, 220.0), "", _roll_rarity(mini(lvl, 20)))


func enter_hero_challenge() -> bool:
	## Desafio Individual: cada herói enfrenta um rival (um por personagem).
	if player == null:
		return false
	var cid := int(player.data.get("id", 1))
	if char_challenges_done.has(cid):
		toast_loc("hero_challenge_done")
		AudioManager.play_sfx("ui")
		return false
	if not _begin_mode():
		return false
	active_mode = "challenge"
	tower_infinite = false
	survival_wave = 0
	active_dungeon = -1
	active_tower = -1
	current_arena_wave = 0
	current_region = REGION_ARENA
	_clear_enemies()
	_clear_mode_objects()
	_build_arena_layout(cid + 900)
	_spawn_hero_rival(cid)
	player.global_position = _mode_start_pos
	player.heal(player.max_hp)
	_mode_started_at = clock
	_mode_damage = 0.0
	SaveManager.save_game(build_save())
	AudioManager.play_music("arena")
	emit_signal("toast_event", Loc.t("hero_challenge_enter", [str(player.data.get("nome", ""))]))
	return true


func _complete_hero_challenge() -> void:
	if player == null:
		return
	var cid := int(player.data.get("id", 1))
	if not char_challenges_done.has(cid):
		char_challenges_done.append(cid)
	var gold := 150 + cid * 5
	var xp := 200 + cid * 4
	gold += _apply_perf_bonus("c%d" % cid, 50.0, gold)
	player.gold += gold
	player.gain_xp(xp)
	player.stats_changed.emit()
	_unlock("ach_individual")
	emit_signal("toast_event", Loc.t("hero_challenge_win", [str(player.data.get("nome", "")), gold, xp]))
	exit_hero_challenge()


func exit_hero_challenge() -> void:
	if player == null:
		return
	active_mode = "none"
	_end_mode()
	AudioManager.play_music(_current_region_music())


func abandon_active_mode() -> void:
	## Sai do desafio atual (usado pelo botão de pausa).
	match active_mode:
		"dungeon":
			exit_dungeon()
		"tower":
			exit_tower()
		"arena":
			exit_arena()
		"survival":
			exit_survival()
		"challenge":
			exit_hero_challenge()
