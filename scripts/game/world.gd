class_name World
extends Node2D
## Mundo do jogo: mapa tile-based, jogador, inimigos, NPCs, baús, santuários,
## loot, efeitos, missão e chefe.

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
const CASTLE_TILE := Vector2i(54, 4)
const BOSS_TILE := Vector2i(54, 10)
const SHRINE_TILES := [Vector2i(10, 8), Vector2i(58, 34), Vector2i(9, 40)]
\
## Region constants for world expansion\nconst REGION_WORLD := Vector2i(MAP_W, MAP_H)\nconst REGION_BASE := Vector2i(0, 0)  # mapa base original (castelo, lago, bosque)\nconst REGION_FOREST := Vector2i(0, MAP_H)  # floresta adjacente\nconst REGION_PLAINS := Vector2i(MAP_W, MAP_H)  # planícies adjacente\nconst REGION_MOUNTAINS := Vector2i(MAP_W * 2, MAP_H)  # montanhas adjacente\nconst REGION_DESERT := Vector2i(MAP_W * 3, MAP_H)  # deserto adjacente\nconst REGION_ICE := Vector2i(MAP_W * 4, MAP_H)  # região congelada adjacente\nconst REGION_SWAMP := Vector2i(MAP_W * 5, MAP_H)  # pântano adjacente\n\n## Posições de portais entre regiões (tiles)\nconst PORTAL_FOREST := Vector2i(32, MAP_H - 4)\nconst PORTAL_PLAINS := Vector2i(MAP_W - 4, 30)\nconst PORTAL_MOUNTAINS := Vector2i(32, 30)\nconst PORTAL_DESERT := Vector2i(MAP_W + 4, 30)\nconst PORTAL_ICE := Vector2i(MAP_W * 2 + 4, 30)\nconst PORTAL_SWAMP := Vector2i(MAP_W * 3 + 4, 30)\n\n## Posições de saída de dungeon (retorno ao mapa de origem)\nconst DUNGEON_RETURN_X := 32\nconst DUNGEON_RETURN_Y := 30\n\n## Indice da região atual\nvar current_region := REGION_BASE\n\n## Parallax global por região\nvar region_parallax_scales: Dictionary = {\n	REGION_BASE: Vector2(0.2, 0.2),\n	REGION_FOREST: Vector2(0.15, 0.15),\n	REGION_PLAINS: Vector2(0.25, 0.25),\n	REGION_MOUNTAINS: Vector2(0.3, 0.3),\n	REGION_DESERT: Vector2(0.35, 0.35),\n	REGION_ICE: Vector2(0.4, 0.4),\n	REGION_SWAMP: Vector2(0.25, 0.25)\n}\n\n## Inimigos por região (chance de spawn por nível)\nconst ENEMY_CHANCE_FOREST := 0.3\nconst ENEMY_CHANCE_PLAINS := 0.25\nconst ENEMY_CHANCE_MOUNTAINS := 0.2\nconst ENEMY_CHANCE_DESERT := 0.15\nconst ENEMY_CHANCE_ICE := 0.1\nconst ENEMY_CHANCE_SWAMP := 0.2\n\n## Textos de região\nconst REGION_NAMES := Dictionary.new()\nREGION_NAMES[REGION_BASE] = "Pátio do Castelo"\nREGION_NAMES[REGION_FOREST] = "Floresta Sombria"\nREGION_NAMES[REGION_PLAINS] = "Planícies de Aethelgard"\nREGION_NAMES[REGION_MOUNTAINS] = "Montanhas de Ferro"\nREGION_NAMES[REGION_DESERT] = "Deserto de Areia"\nREGION_NAMES[REGION_ICE] = "Terras Geladas"\nREGION_NAMES[REGION_SWAMP] = "Pântano da Veneno"\n\n## Música por região\nconst REGION_MUSIC := Dictionary.new()\nREGION_MUSIC[REGION_BASE] = "field"\nREGION_MUSIC[REGION_FOREST] = "forest"\nREGION_MUSIC[REGION_PLAINS] = "plains"\nREGION_MUSIC[REGION_MOUNTAINS] = "mountains"\nREGION_MUSIC[REGION_DESERT] = "desert"\nREGION_MUSIC[REGION_ICE] = "ice"\nREGION_MUSIC[REGION_SWAMP] = "swamp"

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
var shrines: Array = []
var pickups: Array = []
var damage_numbers: Array = []
var fx_list: Array = []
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

	_restore(saved)
	AudioManager.play_music("field")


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


func _is_reserved(pos: Vector2, radius: float) -> bool:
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
	return body


func _add_decoration(tex_path: String, pos: Vector2, scale_val: float = 1.0) -> Node2D:
	var node := Node2D.new()
	node.position = pos
	node.z_index = 1
	_add_sprite_texture(tex_path, Vector2.ZERO, scale_val, node)
	entities.add_child(node)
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
		var kind := "slime"
		var r := rng.randf()
		if lvl >= 5 and r < 0.45:
			kind = "skeleton"
		elif lvl >= 3 and r < 0.65:
			kind = "wolf"
		elif r < 0.25:
			kind = "wolf"
		spawn_enemy(kind, lvl, pos)
		count += 1
	# chefe no pátio do castelo
	spawn_enemy("boss", 1, cell_center(BOSS_TILE.x, BOSS_TILE.y))


func spawn_enemy(kind: String, lvl: int, pos: Vector2) -> Enemy:
	var e := Enemy.new()
	e.world = self
	e.setup(kind, lvl)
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

	_update_pickups(delta)
	_update_shrines()
	_update_summon(delta)
	_update_damage_numbers(delta)
	_update_fx(delta)

	if boss != null and is_instance_valid(boss) and boss.alive and not finished:
		if player.global_position.distance_to(boss.global_position) < 800.0:
			if AudioManager.music_name != "boss":
				AudioManager.play_music("boss")
		elif AudioManager.music_name == "boss":
			AudioManager.play_music("field")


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
func execute_skill(skill: Dictionary, _idx: int) -> void:
	var tipo := str(skill.get("tipo", "Dano"))
	var stats := player.get_stats()
	var pos := player.global_position
	AudioManager.play_sfx("skill")
	var dmg := Combat.skill_damage(skill, stats)
	match tipo:
		"Dano":
			_damage_nearest(pos, 420.0, dmg)
			_spawn_fx_ring(pos, 150.0, Color(0.95, 0.85, 0.45, 0.8), 0.25)
			spawn_particles(pos, 14, Color(1.0, 0.9, 0.45), 180.0, 0.3)
		"Ultimate":
			_damage_area(pos, 360.0, dmg)
			_spawn_fx_ring(pos, 360.0, Color(1.0, 0.55, 0.2, 0.9), 0.45)
			spawn_particles(pos, 28, Color(1.0, 0.55, 0.2), 220.0, 0.5)
			start_shake(10.0, 0.3)
		"Defesa":
			player.shield_hp = 0.25 * player.max_hp + float(skill.get("poder_base", 10))
			player.shield_t = 6.0
			_spawn_fx_ring(pos, 100.0, Color(0.45, 0.7, 1.0, 0.85), 0.3)
			spawn_particles(pos, 16, Color(0.45, 0.75, 1.0), 130.0, 0.35)
		"Cura":
			var amount_heal := Combat.heal_amount(skill, stats)
			player.heal(amount_heal)
			spawn_damage_number(pos + Vector2(0.0, -40.0), amount_heal, false, Color(0.45, 1.0, 0.55))
			_spawn_fx_ring(pos, 90.0, Color(0.45, 1.0, 0.55, 0.85), 0.3)
			spawn_particles(pos, 14, Color(0.45, 1.0, 0.55), 120.0, 0.35)
		"Mobilidade":
			var dir := player.facing
			if dir.length() < 0.1:
				dir = Vector2.DOWN
			player.global_position += dir.normalized() * 170.0
			player.global_position.x = clampf(player.global_position.x, 24.0, world_px.x - 24.0)
			player.global_position.y = clampf(player.global_position.y, 24.0, world_px.y - 24.0)
			player.invuln_t = 0.5
			_spawn_fx_ring(pos, 70.0, Color(0.7, 0.8, 1.0, 0.85), 0.25)
		"Buff / Passiva":
			player.buff_t = 6.0
			_spawn_fx_ring(pos, 110.0, Color(1.0, 0.85, 0.3, 0.85), 0.3)
		"Controle":
			for e in enemies.duplicate():
				if not is_instance_valid(e) or not e.alive:
					continue
				if pos.distance_to(e.global_position) <= 280.0:
					e.stun(3.0)
					e.take_damage(int(round(dmg * 0.4)))
			_spawn_fx_ring(pos, 280.0, Color(0.6, 0.5, 1.0, 0.85), 0.35)
			spawn_particles(pos, 20, Color(0.6, 0.5, 1.0), 170.0, 0.4)
		"Invocacao", "Invocação":
			summon_t = 6.0
			summon_power = float(dmg)
			summon_tick = 0.0
			_spawn_fx_ring(pos, 140.0, Color(0.5, 0.9, 1.0, 0.85), 0.35)
			spawn_particles(pos, 18, Color(0.5, 0.9, 1.0), 150.0, 0.4)
		_:
			_damage_nearest(pos, 380.0, dmg)


func _damage_nearest(origin: Vector2, radius: float, dmg: int) -> void:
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
		spawn_hit_particles(nearest.global_position + Vector2(0.0, -24.0), Color(1.0, 0.85, 0.45))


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
	player.gain_xp(int(e.xp_reward))
	spawn_pickup("coin", e.global_position, int(e.gold_reward))
	spawn_particles(e.global_position + Vector2(0.0, -20.0), 22, Color(1.0, 0.85, 0.45), 180.0, 0.45)
	if rng.randf() < 0.18:
		spawn_pickup("potion", e.global_position + Vector2(22.0, 0.0), 1)
	_unlock("ach_first_kill")
	player.stats_changed.emit()
	if e.is_boss:
		boss_defeated = true
		finished = true
		toast_loc("boss_defeated")
		emit_signal("victory")


func on_player_hurt(dmg: int) -> void:
	AudioManager.play_sfx("hurt")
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
func nearest_interaction() -> Dictionary:
	if player == null:
		return {}
	for n in npcs:
		if player.global_position.distance_to(n["pos"]) < 95.0:
			return {"type": "npc", "kind": n["kind"]}
	for i in range(chests.size()):
		if not chests[i]["opened"] and player.global_position.distance_to(chests[i]["pos"]) < 85.0:
			return {"type": "chest", "index": i}
	return {}


func interact() -> Dictionary:
	var target := nearest_interaction()
	if target.is_empty():
		return target
	if str(target["type"]) == "chest":
		open_chest(int(target["index"]))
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
		"boss_defeated": boss_defeated,
		"time": clock,
		"map_seed": map_seed,
	}


func _restore(saved: Dictionary) -> void:
	if saved.is_empty():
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

## Dungeon Generation System

const DUNGEON_TOTAL := 20

var active_dungeon := -1
var dungeon_level := 1
var dungeon_enemies_killed := 0

const DUNGEON_ENTRANCE := Vector2i(2, 2)
const DUNGEON_EXIT := Vector2i(60, 40)

func unlock_dungeon(dungeon_id: int) -> void:
	if dungeon_id >= 0 and dungeon_id < DUNGEON_TOTAL:
		## Mark dungeon as unlocked in persistent storage
		var save := build_save()
		var dungeons := save.has("dungeons") ? save.get("dungeons") : []
		if dungeon_id >= dungeons.size():
			while dungeons.size() <= dungeon_id:
				dungeons.append(false)
		dungeons[dungeon_id] = true
	## Save the unlocked state
	var current := build_save()
	current["dungeons"] = dungeons
	SaveManager.save_game(current)

func is_dungeon_unlocked(dungeon_id: int) -> bool:
	return dungeon_id >= 0 and dungeon_id < DUNGEON_TOTAL and dungeon_id < region_unlocked.size() and region_unlocked[dungeon_id]

func _spawn_dungeon_enemies(count: int, min_level: int, max_level: int) -> void:
	for i in count:
		var level := min_level + int(rng.random * (max_level - min_level + 1))
		var enemy_name := get_enemy_for_level(level)
		var e := spawn_enemy(enemy_name, level, Vector2i(rng.random * MAP_W, rng.random * MAP_H) * 64 + Vector2(32, 32))
		add_child(e)

func get_enemy_for_level(level: int) -> String:
	var enemies := ["slime", "goblin", "skeleton", "wolf", "bat"]
	var weighted := ["slime:0.5", "goblin:0.3", "skeleton:0.15", "wolf:0.05", "bat:0.05"]
	var total := 0
	for w in weighted:
		total += float(w.split(":")[1])
	var r := rng.random * total
	var current := 0
	for w in weighted:
		var val := float(w.split(":")[1])
		current += val
		if r <= current:
			return w.split(":")[0]
	return "slime"

func _build_dungeon_layout(dungeon_id: int) -> void:
	## Generate random room-based dungeon
	var rooms := []
	var min_rooms := 5
	var max_rooms := 10
	var num_rooms := min_rooms + int(rng.random * (max_rooms - min_rooms + 1))
	
	for i in num_rooms:
		var room_size := Vector2i(5 + int(rng.random * 10), 5 + int(rng.random * 10))
		var room_pos := Vector2i(rng.random * (MAP_W - room_size.x), rng.random * (MAP_H - room_size.y))
		rooms.append({pos: room_pos, size: room_size})
	
	## Connect rooms with corridors
	for i in 1..num_rooms:
		var prev := rooms[i-1]
		var curr := rooms[i]
		## Horizontal then vertical corridor
		var corridor := []
		for x in min(prev.pos.x, curr.pos.x)..max(prev.pos.x, curr.pos.x):
			corridor.append(Vector2i(x, prev.pos.y))
		for y in min(prev.pos.y, curr.pos.y)..max(prev.pos.y, curr.pos.y):
			corridor.append(Vector2i(prev.pos.x, y))
		## Add corridor tiles as floor
		for c in corridor:
			set_tile(c, 1)  ## floor tile
	
	## Place entrance at first room, exit at last room
	var entrance_room := rooms[0]
	var exit_room := rooms[num_rooms - 1]
	set_tile(entrance_room.pos, 1)
	set_tile(exit_room.pos + Vector2i(room_size.x - 1, room_size.y - 1), 3)  ## exit tile
	
	## Spawn enemies based on dungeon level
	var enemy_count := 10 + dungeon_level * 3
	_spawn_dungeon_enemies(enemy_count, dungeon_level, dungeon_level + 2)
	
	## Place mini-boss in middle room
	if num_rooms > 2:
		var middle := rooms[int(num_rooms / 2)]
		var mini_boss := Enemy.new()
		mini_boss.set_boss(true)
		mini_boss.set_name("miniboss_" + dungeon_id)
		mini_boss.global_position = middle.pos * 64 + Vector2(32, 32)
		add_child(mini_boss)
	
	## Place main boss at exit
	var main_boss := Enemy.new()
	main_boss.set_boss(true)
	main_boss.set_name("boss_" + dungeon_id)
	main_boss.global_position = exit_room.pos * 64 + Vector2(32, 32) + Vector2(64, 64)
	add_child(main_boss)

func enter_dungeon(dungeon_id: int) -> void:
	if not is_dungeon_unlocked(dungeon_id):
		return
	
	active_dungeon := dungeon_level
	dungeon_level := 1
	dungeon_enemies_killed := 0
	
	## Save current world state
	var saved := build_save()
	SaveManager.save_game(saved)
	
	## Free current world tiles/Objects
	_clear_world()
	
	## Build new dungeon layout
	_build_dungeon_layout(dungeon_id)
	
	## Reset player position
	player.global_position = DUNGEON_ENTRANCE * 64 + Vector2(32, 32)
	
	## Update UI
	_restore({})

func exit_dungeon() -> void:
	## Return to world map at portal position
	var current_region := get_region_from_position(player.global_position)
	player.global_position = get_portal_position(current_region)
	
	## Reload world
	_load_region_map(current_region)
	_restore({})

func _on_miniboss_defeated(dungeon_id: int) -> void:
	dungeon_enemies_killed += 1
	if dungeon_enemies_killed >= 10 + dungeon_level * 3:
		_complete_dungeon(dungeon_id, false)

func _on_boss_defeated(dungeon_id: int) -> void:
	_complete_dungeon(dungeon_id, true)

func _complete_dungeon(dungeon_id: int, boss_defeated: bool) -> void:
	unlock_dungeon(dungeon_id)
	dungeon_level := 1
	active_dungeon := -1
	
	## Give rewards
	var rewards := {"gold": 100 + dungeon_level * 50, "exp": 200 + dungeon_level * 20}
	if boss_defeated:
		rewards["gold"] += 500
		rewards["exp"] += 500
		## Drop unique item
		var item_type := "potion" /* TODO: random equipment */
		give_item(item_type)
	
	## Return to world
	exit_dungeon()
	## Show toast
	toast_event.show("Dungeon " + str(dungeon_id + 1) + " completed! + " + str(rewards.gold) + " gold, " + str(rewards.exp) + " exp.")

## Endgame Systems

const TOWER_TOTAL := 100
const ARENA_WAVE_TOTAL := 50

var active_tower := -1
var current_arena_wave := 0
var is_post_game := false

## Tower of Challenges

func unlock_tower_level(level: int) -> void:
	if level >= 1 and level <= TOWER_TOTAL:
		var save := build_save()
		var tower_levels := save.has("tower_levels") ? save.get("tower_levels") : []
		while tower_levels.size() < level:
			tower_levels.append(0)
		tower_levels[level - 1] := 1
		var current := build_save()
		current["tower_levels"] := tower_levels
		SaveManager.save_game(current)

func is_tower_level_unlocked(level: int) -> bool:
	return level >= 1 and level <= TOWER_TOTAL and (not build_save().has("tower_levels") or level <= build_save().get("tower_levels").size())

func _spawn_tower_enemies(wave: int, base_level: int) -> void:
	var enemy_count := 5 + wave
	for i in enemy_count:
		var level := base_level + wave
		var enemy_name := get_enemy_for_level(level)
		var e := spawn_enemy(enemy_name, level, Vector2i(rng.random * MAP_W, rng.random * MAP_H) * 64 + Vector2(32, 32))
		add_child(e)

func enter_tower(level: int) -> void:
	if not is_tower_level_unlocked(level):
		return
	
	active_tower := level
	current_arena_wave := 0
	
	var save := build_save()
	SaveManager.save_game(saved)
	
	_clear_world()
	
## Generate tower floors
	var floor_height := MAP_H + 10
	for f in level:
		var floor_enemies := 8 + f
		_spawn_tower_enemies(floor_enemies, 1 + f)
	
	player.global_position = Vector2(32 * 64, 32 * 64)
	_restore({})

## Arena/Combat Tower

func unlock_arena_wave(wave: int) -> void:
	if wave >= 1 and wave <= ARENA_WAVE_TOTAL:
		var save := build_save()
		var arena_waves := save.has("arena_waves") ? save.get("arena_waves") : []
		while arena_waves.size() < wave:
			arena_waves.append(0)
		arena_waves[wave - 1] := 1
		var current := build_save()
		current["arena_waves"] := arena_waves
		SaveManager.save_game(current)

func is_arena_wave_unlocked(wave: int) -> bool:
	return wave >= 1 and wave <= ARENA_WAVE_TOTAL and (not build_save().has("arena_waves") or wave <= build_save().get("arena_waves").size())

func enter_arena(wave: int) -> void:
	if not is_arena_wave_unlocked(wave):
		return
	
	current_arena_wave := wave
	
	var save := build_save()
	SaveManager.save_game(saved)
	
	_clear_world()
	
## Spawn waves of enemies
	var wave_enemies := 3 + wave
	for i in wave_enemies:
		var level := current_arena_wave
		var enemy_name := get_enemy_for_level(level)
		var e := spawn_enemy(enemy_name, level, Vector2i(rng.random * MAP_W, rng.random * MAP_H) * 64 + Vector2(32, 32))
		add_child(e)
	
	player.global_position = Vector2(32 * 64, 32 * 64)
	_restore({})

## Secret Bosses

var secret_bosses_defeated := 0

func try_spawn_secret_boss(position: Vector2) -> bool:
	if secret_bosses_defeated >= 3:
		return false
	
	var secret_boss := Enemy.new()
	secret_boss.set_boss(true)
	secret_boss.set_name("secret_boss_" + str(secret_bosses_defeated + 1))
	secret_boss.global_position = position
	add_child(secret_boss)
	secret_bosses_defeated += 1
	return true

func on_secret_boss_defeated() -> void:
	## Drop exclusive secret item
	var exclusive_items := ["unique_weapon1", "unique_armor1", "secret_talent1"]
	var dropped_item := exclusive_items.pick_random()
	give_item(dropped_item)
	## Show special reward
	toast_event.show("Secret boss defeated! Obtained " + dropped_item + "!")

## Advanced Dungeons (Post-game)

var is_post_game_active := false

func start_post_game() -> void:
	is_post_game_active := true
	is_post_game := true
	## Unlock all previously locked content
	for i in range(TOWER_TOTAL):
		unlock_tower_level(i + 1)
	for i in range(ARENA_WAVE_TOTAL):
		unlock_arena_wave(i + 1)
	## Reset player to level 1 with all abilities
	player.level := 1
	player.sp := player.max_sp
	for skill in player.habilidades:
		skill.nivel_desbloqueio := 1
	_restore({})
	## Show post-game intro
	toast_event.show("Post-game content unlocked! New challenges available.")

func exit_post_game() -> void:
	is_post_game_active := false
	is_post_game := false
	_load_region_map(get_region_from_position(player.global_position))
	_restore({})
	toast_event.show("Returning to world map.")

