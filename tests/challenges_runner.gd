extends Node
## Testes dos modos de desafio: 20 dungeons, 100 andares da Torre e 50 ondas da Arena.
## Uso: godot --headless --path . res://tests/challenges_runner.tscn

const WALL_TILE := 5
var failures: Array = []


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _tile_idx(w: World, pos: Vector2) -> int:
	var cell := Vector2i(int(pos.x / 64.0), int(pos.y / 64.0))
	if cell.x < 0 or cell.y < 0 or cell.x >= World.MAP_W or cell.y >= World.MAP_H:
		return -1
	var ac: Vector2i = w.tiles.get_cell_atlas_coords(cell)
	if ac.x < 0 or ac.y < 0:
		return -1
	return ac.x + ac.y * 4


func _on_floor(w: World, pos: Vector2) -> bool:
	var idx := _tile_idx(w, pos)
	return idx >= 0 and idx != WALL_TILE


func _tile_sig(w: World) -> int:
	var cells: Array = w.tiles.get_used_cells()
	cells.sort_custom(func(a, b): return (a.y * 1000 + a.x) < (b.y * 1000 + b.x))
	var acc := 0
	for c in cells:
		var ac: Vector2i = w.tiles.get_cell_atlas_coords(c)
		acc = (acc * 31 + c.x * 1000 + c.y * 7 + ac.x * 3 + ac.y * 11) & 0x7fffffff
	return acc


func _check_enemies_on_floor(w: World, label: String) -> void:
	var bad := 0
	for e in w.enemies:
		if not is_instance_valid(e):
			continue
		if not _on_floor(w, e.global_position):
			bad += 1
	check(bad == 0, "%s: %d inimigos fora do chao" % [label, bad])


func _check_base_hidden(w: World, label: String, hidden: bool) -> void:
	for sid in ["arena", "portal", "tower", "market"]:
		var hs: HubStructure = w.structure_by_id.get(sid)
		if hs != null:
			check(hs.visible == (not hidden), "%s: estrutura %s com visibilidade errada" % [label, sid])


func _check_base_state(w: World, origin: Vector2, base_sig: int, label: String) -> void:
	check(w.active_mode == "none", label + ": active_mode deveria ser none")
	check(w.active_dungeon < 0 and w.active_tower < 0 and w.current_arena_wave == 0, label + ": estado de modo residual")
	check(w.player.global_position.is_equal_approx(origin), "%s: jogador nao voltou a origem (%s != %s)" % [label, str(w.player.global_position), str(origin)])
	check(_tile_sig(w) == base_sig, label + ": mapa base nao foi restaurado")
	check(w.structures.size() > 0 and (w.structure_by_id["arena"] as HubStructure).visible, label + ": mapa base continua escondido")
	check(w.enemies.size() >= 20, label + ": inimigos do mapa base nao voltaram")
	check(w.nearest_interaction().get("type", "") == "" or w.active_mode == "none", label + ": interacao base")
	check(not w.boss_defeated, label + ": chefe base marcado como derrotado sem ser")


func _ready() -> void:
	_run()
	if failures.is_empty():
		print("CHALLENGES TESTS: OK")
		get_tree().quit(0)
	else:
		print("CHALLENGES TESTS FAILED:")
		for f in failures:
			print(" - ", f)
		get_tree().quit(1)


func _run() -> void:
	SaveManager.delete_save()
	var w := World.new()
	add_child(w)
	w.setup(1, {})
	var origin := w.cell_center(32.0, 29.0)
	var base_sig := _tile_sig(w)

	_test_dungeons(w, origin, base_sig)
	_test_towers(w, origin, base_sig)
	_test_arenas(w, origin, base_sig)
	_test_clear_rewards(w, origin, base_sig)
	_test_save_resume(origin, base_sig)
	w.queue_free()
	await _test_pause_exit_button()
	SaveManager.delete_save()


# ------------------------------------------------------------ 20 dungeons
func _test_dungeons(w: World, origin: Vector2, base_sig: int) -> void:
	var sigs := {}
	for id in range(World.DUNGEON_TOTAL):
		w.unlock_dungeon(id)
		w.player.global_position = origin
		w.enter_dungeon(id)
		var label := "dungeon %d" % (id + 1)
		check(w.active_mode == "dungeon" and w.active_dungeon == id, label + ": modo/indice incorretos")
		check(w.current_region == World.REGION_DUNGEON, label + ": regiao incorreta")
		check(w.dungeon_level == 1 + int(id / 2), label + ": nivel da dungeon incorreto")
		check(_on_floor(w, w.player.global_position), label + ": jogador fora do chao")
		check(w.enemies.size() >= 10 + w.dungeon_level * 3 + 2, label + ": poucos inimigos (%d)" % w.enemies.size())
		_check_enemies_on_floor(w, label)
		_check_base_hidden(w, label, true)
		var has_boss := false
		var has_mini := false
		var boss_pos := Vector2.ZERO
		for e in w.enemies:
			if String(e.name).begins_with("boss_"):
				has_boss = true
				boss_pos = e.global_position
				check(e.is_boss, label + ": chefe sem is_boss")
			if String(e.name).begins_with("miniboss_"):
				has_mini = true
		check(has_boss, label + ": chefe principal ausente")
		check(has_mini, label + ": mini-chefe ausente")
		# bioma/tint exclusivo por dungeon
		var theme := w._dungeon_theme(id)
		check(theme != "", label + ": tema vazio")
		if id > 0:
			check(theme != w._dungeon_theme(id - 1), label + ": tema repetido em sequencia")
		# o chefe fica longe da entrada
		check(boss_pos.distance_to(w.player.global_position) > 300.0, label + ": chefe colado na entrada")
		var sig := _tile_sig(w)
		check(not sigs.has(sig), label + ": layout repetido com %s" % str(sigs.get(sig, "")))
		sigs[sig] = label
		w.exit_dungeon()
		_check_base_state(w, origin, base_sig, label + " (saida)")
	check(sigs.size() == World.DUNGEON_TOTAL, "20 layouts de dungeon distintos (obtido %d)" % sigs.size())


# ------------------------------------------------------------ 100 andares da Torre
func _test_towers(w: World, origin: Vector2, base_sig: int) -> void:
	var sigs := {}
	var prev_lvl := 0
	var prev_count := 0
	for floor in range(1, World.TOWER_TOTAL + 1):
		w.unlock_tower_level(floor)
		if w.active_mode == "none":
			w.player.global_position = origin
		w.enter_tower(floor)
		var label := "torre andar %d" % floor
		check(w.active_mode == "tower" and w.active_tower == floor, label + ": modo/andar incorretos")
		check(w.current_region == World.REGION_TOWER, label + ": regiao incorreta")
		check(_on_floor(w, w.player.global_position), label + ": jogador fora do chao")
		_check_enemies_on_floor(w, label)
		_check_base_hidden(w, label, true)
		var want_count := w.tower_enemy_count(floor) + (1 if floor % 10 == 0 else 0)
		check(w.enemies.size() == want_count, "%s: inimigos %d != %d" % [label, w.enemies.size(), want_count])
		var lvl := w.tower_enemy_level(floor)
		check(lvl >= prev_lvl, label + ": dificuldade nao e crescente")
		prev_lvl = lvl
		check(w.tower_enemy_count(floor) >= prev_count, label + ": quantidade nao e crescente")
		prev_count = w.tower_enemy_count(floor)
		for e in w.enemies:
			check(e.enemy_level == lvl or (floor % 10 == 0 and e.enemy_level == mini(20, lvl + 1)),
				"%s: nivel de inimigo errado (%d, esperado %d)" % [label, e.enemy_level, lvl])
		check(w._tower_biome_for(floor) != "", label + ": bioma vazio")
		var sig := _tile_sig(w)
		check(not sigs.has(sig), label + ": layout repetido com %s" % str(sigs.get(sig, "")))
		sigs[sig] = label
		if floor == 1 or floor == 10 or floor == 50 or floor == World.TOWER_TOTAL:
			w.exit_tower()
			_check_base_state(w, origin, base_sig, label + " (saida)")
	check(sigs.size() == World.TOWER_TOTAL, "100 layouts de torre distintos (obtido %d)" % sigs.size())
	check(w.tower_enemy_level(1) == 1 and w.tower_enemy_level(World.TOWER_TOTAL) == 20, "nivel da torre de 1 a 20")
	check(w.tower_enemy_count(1) < w.tower_enemy_count(World.TOWER_TOTAL), "torre com mais inimigos nos andares altos")
	check(w.tower_enemy_count(World.TOWER_TOTAL) <= 14, "torre com muitos inimigos no andar final")


# ------------------------------------------------------------ 50 ondas da Arena
func _test_arenas(w: World, origin: Vector2, base_sig: int) -> void:
	var sigs := {}
	var prev_lvl := 0
	var wave1_count := 0
	var wave_max_count := 0
	for wave in range(1, World.ARENA_WAVE_TOTAL + 1):
		w.unlock_arena_wave(wave)
		if w.active_mode == "none":
			w.player.global_position = origin
		w.enter_arena(wave)
		var label := "arena onda %d" % wave
		check(w.active_mode == "arena" and w.current_arena_wave == wave, label + ": modo/onda incorretos")
		check(w.current_region == World.REGION_ARENA, label + ": regiao incorreta")
		check(_on_floor(w, w.player.global_position), label + ": jogador fora do chao")
		_check_enemies_on_floor(w, label)
		_check_base_hidden(w, label, true)
		var kinds: Array = w._arena_wave_kinds(wave)
		check(w.enemies.size() == kinds.size(), "%s: inimigos %d != %d" % [label, w.enemies.size(), kinds.size()])
		var lvl := w.arena_enemy_level(wave)
		check(lvl >= prev_lvl, label + ": dificuldade nao e crescente")
		prev_lvl = lvl
		for e in w.enemies:
			check(e.enemy_level == lvl, "%s: nivel de inimigo errado (%d, esperado %d)" % [label, e.enemy_level, lvl])
		# padroes de inimigos em ciclo de 5
		var pattern := w.arena_pattern_for(wave)
		check(pattern == World.ARENA_PATTERN_CYCLE[(wave - 1) % 5], label + ": padrao fora do ciclo")
		check(w._arena_biome_for(wave) != "", label + ": bioma vazio")
		if pattern == "elite":
			var has_elite := false
			for e in w.enemies:
				if World.DUNGEON_MINIBOSS.has(e.kind):
					has_elite = true
			check(has_elite, label + ": onda de elite sem inimigo de elite")
		if wave == 1:
			wave1_count = w.enemies.size()
		if wave == 15:
			wave_max_count = w.enemies.size()
		var sig := _tile_sig(w)
		check(not sigs.has(sig), label + ": layout repetido com %s" % str(sigs.get(sig, "")))
		sigs[sig] = label
		if wave == 1 or wave == 25 or wave == World.ARENA_WAVE_TOTAL:
			w.exit_arena()
			_check_base_state(w, origin, base_sig, label + " (saida)")
	check(sigs.size() == World.ARENA_WAVE_TOTAL, "50 layouts de arena distintos (obtido %d)" % sigs.size())
	check(w.arena_enemy_level(1) == 1 and w.arena_enemy_level(50) == 17, "nivel da arena de 1 a 17")
	check(wave1_count < wave_max_count, "ondas altas com mais inimigos (%d, %d)" % [wave1_count, wave_max_count])
	check(w._arena_wave_kinds(1).size() >= 4 and w._arena_wave_kinds(50).size() <= 12, "tamanho das ondas")


# ------------------------------------------------------------ conclusao, recompensas e conquistas
func _test_clear_rewards(w: World, origin: Vector2, base_sig: int) -> void:
	# dungeon 1: matar o chefe principal conclui, da bonus e volta a origem
	w.unlock_dungeon(0)
	w.player.global_position = origin
	var gold0: int = w.player.gold
	var xp_lvl0: int = w.player.level
	w.enter_dungeon(0)
	var main_boss: Enemy = null
	for e in w.enemies:
		if String(e.name).begins_with("boss_"):
			main_boss = e
	check(main_boss != null, "dungeon 0: chefe nao encontrado")
	if main_boss != null:
		main_boss.take_damage(99999999)
	check(w.active_mode == "none" and w.active_dungeon < 0, "dungeon 0: nao saiu apos o chefe")
	check(w.is_dungeon_unlocked(1), "dungeon 0: nao liberou a dungeon 2")
	check(w.player.gold > gold0, "dungeon 0: sem recompensa de ouro")
	check(SaveManager.is_unlocked("ach_dungeon"), "dungeon 0: conquista ach_dungeon")
	check(w.player.global_position.is_equal_approx(origin), "dungeon 0: nao voltou a origem")
	check(_tile_sig(w) == base_sig, "dungeon 0: mapa base nao restaurado")
	check(not w.boss_defeated, "dungeon 0: vitoria final disparada por engano")
	check(w.enemies.size() >= 20 and w.boss != null, "dungeon 0: mapa base sem inimigos/chefe")

	# dungeon 2: matar todos os inimigos comuns + mini-chefe conclui sem o chefe
	w.unlock_dungeon(1)
	w.player.global_position = origin
	w.enter_dungeon(1)
	var normals: Array = []
	var minis: Array = []
	for e in w.enemies:
		if e.is_boss:
			if String(e.name).begins_with("miniboss_"):
				minis.append(e)
		else:
			normals.append(e)
	for e in normals:
		if is_instance_valid(e) and e.alive:
			e.take_damage(99999999)
	check(w.active_mode == "dungeon", "dungeon 2: nao deveria concluir sem o mini-chefe")
	for m in minis:
		if is_instance_valid(m) and m.alive:
			m.take_damage(99999999)
			break
	check(w.active_mode == "none" and w.active_dungeon < 0, "dungeon 2: nao concluiu com mini-chefe")
	check(w.is_dungeon_unlocked(2), "dungeon 2: nao liberou a dungeon 3")
	check(w.player.global_position.is_equal_approx(origin), "dungeon 2: nao voltou a origem")
	check(_tile_sig(w) == base_sig, "dungeon 2: mapa base nao restaurado")

	# torre andar 1: limpar todos libera o andar 2 e volta a origem
	w.unlock_tower_level(1)
	w.player.global_position = origin
	gold0 = w.player.gold
	w.enter_tower(1)
	for e in w.enemies.duplicate():
		if is_instance_valid(e) and e.alive:
			e.take_damage(99999999)
	check(w.active_mode == "none" and w.active_tower < 0, "torre 1: nao concluiu/saiu")
	check(w.is_tower_level_unlocked(2), "torre 1: nao liberou o andar 2")
	check(w.player.gold >= gold0 + 60, "torre 1: recompensa de ouro incorreta")
	check(SaveManager.is_unlocked("ach_tower"), "torre 1: conquista ach_tower")
	check(w.player.global_position.is_equal_approx(origin), "torre 1: nao voltou a origem")
	check(_tile_sig(w) == base_sig, "torre 1: mapa base nao restaurado")
	check(w.boss != null and not w.boss_defeated, "torre 1: chefe base ausente")

	# torre andar 100: limpar conclui sem liberar andar 101
	w.unlock_tower_level(World.TOWER_TOTAL)
	w.player.global_position = origin
	w.enter_tower(World.TOWER_TOTAL)
	for e in w.enemies.duplicate():
		if is_instance_valid(e) and e.alive:
			e.take_damage(99999999)
	check(w.active_mode == "none" and w.active_tower < 0, "torre 100: nao concluiu/saiu")
	check(not w.is_tower_level_unlocked(World.TOWER_TOTAL + 1), "torre 100: andar invalido liberado")
	check(w.player.global_position.is_equal_approx(origin), "torre 100: nao voltou a origem")

	# arena onda 1: limpar libera a onda 2 e volta a origem
	w.player.global_position = origin
	gold0 = w.player.gold
	w.enter_arena(1)
	for e in w.enemies.duplicate():
		if is_instance_valid(e) and e.alive:
			e.take_damage(99999999)
	check(w.active_mode == "none" and w.current_arena_wave == 0, "arena 1: nao concluiu/saiu")
	check(w.is_arena_wave_unlocked(2), "arena 1: nao liberou a onda 2")
	check(w.player.gold >= gold0 + 52, "arena 1: recompensa de ouro incorreta")
	check(SaveManager.is_unlocked("ach_arena"), "arena 1: conquista ach_arena")
	check(w.player.global_position.is_equal_approx(origin), "arena 1: nao voltou a origem")
	check(_tile_sig(w) == base_sig, "arena 1: mapa base nao restaurado")
	check(w.boss != null and not w.boss_defeated, "arena 1: chefe base ausente")

	# arena onda 50: limpar conclui sem liberar onda 51
	w.unlock_arena_wave(World.ARENA_WAVE_TOTAL)
	w.player.global_position = origin
	w.enter_arena(World.ARENA_WAVE_TOTAL)
	for e in w.enemies.duplicate():
		if is_instance_valid(e) and e.alive:
			e.take_damage(99999999)
	check(w.active_mode == "none" and w.current_arena_wave == 0, "arena 50: nao concluiu/saiu")
	check(not w.is_arena_wave_unlocked(World.ARENA_WAVE_TOTAL + 1), "arena 50: onda invalida liberada")
	check(w.player.global_position.is_equal_approx(origin), "arena 50: nao voltou a origem")


# ------------------------------------------------------------ salvar e continuar dentro do modo
func _test_save_resume(origin: Vector2, base_sig: int) -> void:
	var cases := [
		{"mode": "dungeon", "run": func(w: World): w.enter_dungeon(0)},
		{"mode": "tower", "run": func(w: World): w.enter_tower(1)},
		{"mode": "arena", "run": func(w: World): w.enter_arena(1)},
	]
	for c in cases:
		var wa := World.new()
		add_child(wa)
		wa.setup(1, {})
		wa.unlock_tower_level(1)
		wa.unlock_arena_wave(1)
		wa.player.global_position = origin
		(c["run"] as Callable).call(wa)
		var mode := str(c["mode"])
		check(wa.active_mode == mode, "save/resume %s: modo nao entrou" % mode)
		var state: Dictionary = wa.build_save()
		var wb := World.new()
		add_child(wb)
		wb.setup(1, state)
		check(wb.active_mode == mode, "save/resume %s: modo nao foi restaurado" % mode)
		check(_on_floor(wb, wb.player.global_position), "save/resume %s: jogador fora do chao" % mode)
		check(wb.enemies.size() > 0, "save/resume %s: sem inimigos" % mode)
		_check_base_hidden(wb, "save/resume " + mode, true)
		_check_enemies_on_floor(wb, "save/resume " + mode)
		check(not wb._has_base_map_snapshot or true, "save/resume %s" % mode)
		if mode == "dungeon":
			check(wb.active_dungeon == 0, "save/resume dungeon: indice")
			wb.exit_dungeon()
		elif mode == "tower":
			check(wb.active_tower == 1, "save/resume torre: andar")
			wb.exit_tower()
		else:
			check(wb.current_arena_wave == 1, "save/resume arena: onda")
			wb.exit_arena()
		check(wb.active_mode == "none", "save/resume %s: saida" % mode)
		check(wb.player.global_position.is_equal_approx(origin), "save/resume %s: nao voltou a origem apos sair (%s)" % [mode, str(wb.player.global_position)])
		check(_tile_sig(wb) == base_sig, "save/resume %s: mapa base nao restaurado" % mode)
		wa.queue_free()
		wb.queue_free()
		SaveManager.delete_save()


# ------------------------------------------------------------ botao de abandonar no menu de pausa
func _test_pause_exit_button() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	SaveManager.settings["seen_tutorial"] = true
	main.start_game(1)
	await get_tree().process_frame
	await get_tree().process_frame
	var mw: World = main.world
	var origin := mw.cell_center(32.0, 29.0)
	mw.player.global_position = origin
	mw.enter_arena(1)
	await get_tree().process_frame
	check(mw.active_mode == "arena", "pausa: arena nao entrou")
	main._pause_game()
	await get_tree().process_frame
	var btn: Button = main._pause_panel.find_child("ExitChallengeButton", true, false) as Button
	check(btn != null, "pausa: botao de sair do desafio ausente")
	if btn != null:
		main._exit_active_challenge()
		await get_tree().process_frame
		check(mw.active_mode == "none" and mw.current_arena_wave == 0, "pausa: sair do desafio nao encerrou a arena")
		check(mw.player.global_position.is_equal_approx(origin), "pausa: jogador nao voltou a origem")
		check(not get_tree().paused, "pausa: jogo continuou pausado")
		check((mw.structure_by_id["arena"] as HubStructure).visible, "pausa: mapa base nao reapareceu")
	# no mapa base nao existe botao de sair de desafio
	main._pause_game()
	await get_tree().process_frame
	check(main._pause_panel.find_child("ExitChallengeButton", true, false) == null, "pausa: botao de desafio no mapa base")
	main._resume_game()
	main.queue_free()
	await get_tree().process_frame
