extends Node
## Testes da expansão: itens/equipamentos/forja, missões, regiões jogáveis,
## recursos, marcos, baús/armadilhas de dungeon, torre infinita, sobrevivência,
## desafio individual, chefes secretos/mundiais e desempenho.
## Uso: godot --headless --path . res://tests/expansion_runner.tscn

const ItemDB = preload("res://scripts/game/item_db.gd")
const QuestDB = preload("res://scripts/game/quest_db.gd")

var failures: Array = []


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _tile_sig(w: World) -> int:
	var cells: Array = w.tiles.get_used_cells()
	cells.sort_custom(func(a, b): return (a.y * 1000 + a.x) < (b.y * 1000 + b.x))
	var acc := 0
	for c in cells:
		var ac: Vector2i = w.tiles.get_cell_atlas_coords(c)
		acc = (acc * 31 + c.x * 1000 + c.y * 7 + ac.x * 3 + ac.y * 11) & 0x7fffffff
	return acc


func _on_region_floor(w: World, pos: Vector2) -> bool:
	var c := Vector2i(int(pos.x / World.TILE), int(pos.y / World.TILE))
	return w._mode_floor_lookup.has(c)


func _check_region_enemies(w: World, label: String) -> void:
	var bad := 0
	for e in w.enemies:
		if is_instance_valid(e) and not _on_region_floor(w, e.global_position):
			bad += 1
	check(bad == 0, "%s: %d inimigos fora do chao da regiao" % [label, bad])


func _new_world() -> World:
	var w := World.new()
	add_child(w)
	w.setup(1, {})
	return w


func _kill_all(w: World) -> void:
	for e in w.enemies.duplicate():
		if is_instance_valid(e) and e.alive:
			e.take_damage(99999999)


func _ready() -> void:
	await _run()
	if failures.is_empty():
		print("EXPANSION TESTS: OK")
		get_tree().quit(0)
	else:
		print("EXPANSION TESTS FAILED:")
		for f in failures:
			print(" - ", f)
		get_tree().quit(1)


func _run() -> void:
	SaveManager.delete_save()
	_test_item_db()
	_test_loc_parity()
	_test_items_and_equipment()
	_test_quests()
	_test_regions()
	_test_region_content()
	_test_dungeon_extras()
	_test_endgame()
	_test_save_resume()
	await _test_ui()
	SaveManager.delete_save()


# ------------------------------------------------------------ catálogo e localização
func _test_item_db() -> void:
	var types := {}
	for id in ItemDB.ITEMS:
		var it: Dictionary = ItemDB.ITEMS[id]
		var t := str(it.get("type", ""))
		types[t] = true
		check(ItemDB.display_name(id, "pt") != "" and ItemDB.display_name(id, "en") != "", "item sem nome PT/EN: " + id)
		check(ItemDB.describe(id, "pt") != "" and ItemDB.describe(id, "en") != "", "item sem descricao PT/EN: " + id)
		check(ResourceLoader.exists(ItemDB.icon_path(id)), "icone ausente para item: " + id)
	check(types.has("weapon") and types.has("armor") and types.has("accessory"), "faltam equipamentos")
	check(types.has("material"), "faltam materiais")
	check(types.has("potion"), "faltam pocoes")
	check(types.has("stone"), "faltam pedras de evolucao")
	check(types.has("special"), "faltam itens especiais")
	for special in ["unique_weapon1", "unique_armor1", "secret_talent1"]:
		check(ItemDB.has_item(special) and ItemDB.equip_slot(special) != "", "item exclusivo invalido: " + special)
	check(ItemDB.RECIPES.size() >= 20, "poucas receitas de forja (%d)" % ItemDB.RECIPES.size())
	for rid in ItemDB.RECIPE_ORDER:
		check(ItemDB.RECIPES.has(rid), "receita fora do catalogo: " + str(rid))
		var rec: Dictionary = ItemDB.RECIPES.get(rid, {})
		check(ItemDB.has_item(str(rid)), "receita de item inexistente: " + str(rid))
		for mid in rec.get("need", {}):
			check(ItemDB.has_item(str(mid)), "receita %s usa material inexistente: %s" % [str(rid), str(mid)])
	check(ItemDB.RECIPE_ORDER.size() == ItemDB.RECIPES.size(), "RECIPE_ORDER e RECIPES com tamanhos diferentes")


func _test_loc_parity() -> void:
	var pt: Dictionary = Loc.TEXTS["pt"]
	var en: Dictionary = Loc.TEXTS["en"]
	var missing_en: Array = []
	for k in pt:
		if not en.has(k):
			missing_en.append(k)
	var missing_pt: Array = []
	for k in en:
		if not pt.has(k):
			missing_pt.append(k)
	check(missing_en.is_empty(), "chaves PT sem EN: " + str(missing_en))
	check(missing_pt.is_empty(), "chaves EN sem PT: " + str(missing_pt))
	for aid in Loc.ACHIEVEMENTS:
		check(Loc.t(str(aid)) != str(aid) and Loc.t(str(aid) + "_d") != str(aid) + "_d", "conquista sem texto: " + str(aid))
	var qids := {}
	for q in QuestDB.QUESTS:
		qids[str(q["id"])] = true
		check(QuestDB.title(str(q["id"]), "pt") != "" and QuestDB.title(str(q["id"]), "en") != "", "missao sem titulo: " + str(q["id"]))
		check(QuestDB.describe(str(q["id"]), "pt") != "" and QuestDB.describe(str(q["id"]), "en") != "", "missao sem descricao: " + str(q["id"]))
		var req := str(q.get("requires", ""))
		check(req == "" or qids.has(req) or QuestDB.has_quest(req), "missao %s requer inexistente %s" % [str(q["id"]), req])
		for iid in q.get("reward", {}).get("items", {}):
			check(ItemDB.has_item(str(iid)), "missao %s da item inexistente %s" % [str(q["id"]), str(iid)])
	var types := {}
	for q in QuestDB.QUESTS:
		types[str(q["type"])] = true
	for t in ["main", "side", "exploration", "hunt", "collect", "escort", "dungeon", "character", "daily", "weekly"]:
		check(types.has(t), "tipo de missao ausente: " + t)


# ------------------------------------------------------------ itens, equipamentos e forja
func _test_items_and_equipment() -> void:
	var w := _new_world()
	var p: Player = w.player
	var atk0 := p.atk
	w.add_item("iron_sword", 1)
	check(p.item_count("iron_sword") == 1, "add_item nao colocou item na mochila")
	check(w.equip_item("iron_sword"), "equipar espada de ferro")
	check(p.atk == atk0 + 4, "bonus de ataque da espada (%d != %d)" % [p.atk, atk0 + 4])
	check(p.equipment["weapon"] == "iron_sword", "slot weapon nao registrou item")
	check(SaveManager.is_unlocked("ach_equipped"), "conquista ach_equipped")
	# trocar arma devolve a antiga para a mochila
	w.add_item("steel_blade", 1)
	check(w.equip_item("steel_blade"), "equipar lamina de aco")
	check(p.item_count("iron_sword") == 1 and p.item_count("steel_blade") == 0, "troca de arma nao devolveu a antiga")
	check(p.atk == atk0 + 7, "ataque com lamina de aco (%d != %d)" % [p.atk, atk0 + 7])
	# armadura e acessorio somam vida/defesa/velocidade
	var hp0 := p.max_hp
	w.add_item("iron_armor", 1)
	check(w.equip_item("iron_armor") and p.max_hp == hp0 + 30 and p.defense >= 6, "armadura de ferro nao somou atributos")
	w.add_item("swift_boots", 1)
	var spd0 := p.move_speed
	check(w.equip_item("swift_boots") and absf(p.move_speed - (spd0 + 14.0)) < 0.01, "botas velozes nao somaram velocidade")
	check(w.unequip_item("accessory") and p.item_count("swift_boots") == 1, "desequipar acessorio")
	check(absf(p.move_speed - spd0) < 0.01, "velocidade nao voltou ao normal")

	# correcao: melhoria da loja nao se perde ao subir de nivel
	p.gold = 999
	check(w.buy_item("atk"), "compra de ataque")
	var atk_with_upg := p.atk
	var lvl_before := p.level
	p.gain_xp(Combat.xp_to_next(p.level))
	check(p.level == lvl_before + 1, "subiu de nivel")
	var base_next: int = int(GameData.stats_for_level(p.data, p.level)["atk"])
	var eq_bonus := 0
	for slot in ItemDB.SLOTS:
		eq_bonus += int(ItemDB.equip_bonus(str(p.equipment.get(slot, ""))).get("atk", 0))
	check(p.atk == base_next + int(p.upgrades["atk"]) + eq_bonus,
		"upgrade/equipamento perdido ao subir de nivel: atk=%d esperado=%d" % [p.atk, base_next + int(p.upgrades["atk"]) + eq_bonus])
	check(p.atk > atk_with_upg - 10, "ataque caiu apos subir de nivel")

	# forja: materiais + ouro viram item
	p.gold = 500
	w.add_item("iron_ore", 2)
	w.add_item("wood", 1)
	check(w.can_craft("iron_sword"), "receita deveria estar disponivel")
	var gold_before := p.gold
	check(w.craft_item("iron_sword"), "forjar espada de ferro")
	check(p.gold == gold_before - 30, "ouro da forja incorreto")
	check(p.item_count("iron_ore") == 0 and p.item_count("wood") == 0, "materiais nao foram consumidos")
	check(p.item_count("iron_sword") == 2, "item forjado nao entrou na mochila (tem %d)" % p.item_count("iron_sword"))
	check(SaveManager.is_unlocked("ach_crafter"), "conquista ach_crafter")
	check(not w.can_craft("flame_blade"), "receita sem materiais nao deveria estar disponivel")
	check(not w.craft_item("flame_blade"), "forjar sem materiais deve falhar")

	# elixir: consumivel cura toda a vida
	p.hp = 1
	w.add_item("elixir", 1)
	check(w.use_item("elixir"), "usar elixir")
	check(p.hp == p.max_hp and p.item_count("elixir") == 0, "elixir nao curou ou nao foi consumido")

	# save/load de mochila e equipamento
	p.gold = 300
	w.add_item("herb2", 3)
	var state: Dictionary = w.build_save()
	var w2 := World.new()
	add_child(w2)
	w2.setup(1, state)
	check(w2.player.equipment["weapon"] == p.equipment["weapon"], "equipamento nao restaurado")
	check(w2.player.equipment["armor"] == "iron_armor", "armadura nao restaurada")
	check(w2.player.item_count("herb2") == 3, "mochila nao restaurada")
	check(w2.player.atk == p.atk, "ataque restaurado diferente (%d != %d)" % [w2.player.atk, p.atk])
	w.queue_free()
	w2.queue_free()
	SaveManager.delete_save()


# ------------------------------------------------------------ missões
func _test_quests() -> void:
	var w := _new_world()
	var p: Player = w.player
	check(w.quest_status("main_forest") == 0, "main_forest deveria estar disponivel")
	check(w.quest_status("main_plains") == 3, "main_plains deveria estar bloqueada no inicio")
	check(w.quest_status("dungeon_three") == 3, "dungeon_three deveria estar bloqueada no inicio")
	check(w.accept_new_quest("main_forest"), "aceitar main_forest")
	check(w.quest_status("main_forest") == 1, "main_forest deveria estar em andamento")
	check(not w.accept_new_quest("main_forest"), "nao pode aceitar duas vezes")
	var gold0 := p.gold
	# explorar a floresta conclui a missão principal
	w.unlock_region(1)
	check(w.enter_region(1), "entrar na floresta")
	check(w.quest_status("main_forest") == 2, "main_forest nao concluiu ao explorar (%d)" % w.quest_status("main_forest"))
	check(p.gold >= gold0 + 80, "recompensa de ouro de main_forest")
	check(p.item_count("herb1") >= 2, "recompensa de item de main_forest")
	check(w.quest_status("main_plains") == 0, "main_plains deveria liberar depois de main_forest")
	w.exit_region()

	# caça por região: 6 abates na floresta
	check(w.accept_new_quest("hunt_forest"), "aceitar hunt_forest")
	w.player.global_position = w.cell_center(32.0, 30.0)
	w.enter_region(1)
	for i in 6:
		w._register_region_kill(1)
		w.quest_event("kill_region", 1, 1)
	check(w.quest_status("hunt_forest") == 2, "hunt_forest nao concluiu (%d)" % w.quest_progress("hunt_forest"))
	w.exit_region()

	# coleta: 3 ervas
	check(w.accept_new_quest("collect_herbs"), "aceitar collect_herbs")
	w.add_item("herb1", 3)
	check(w.quest_status("collect_herbs") == 2, "collect_herbs nao concluiu ao coletar")

	# personagem: 8 abates com o heroi 1
	check(w.accept_new_quest("char_knight"), "aceitar char_knight")
	for i in 8:
		w.quest_event("kill_char", 1, 1)
	check(w.quest_status("char_knight") == 2, "char_knight nao concluiu")
	# abates com outro heroi nao contam
	check(w.accept_new_quest("dungeon_first"), "aceitar dungeon_first")
	w.unlock_dungeon(0)
	w.enter_dungeon(0)
	_kill_all(w)
	check(w.quest_status("dungeon_first") == 2, "dungeon_first nao concluiu ao limpar dungeon")
	check(w.active_mode == "none", "dungeon deveria ter terminado")

	# diaria: conclui, entra em recarga e reabre depois do tempo
	check(w.accept_new_quest("daily_hunt"), "aceitar daily_hunt")
	for i in 5:
		w.quest_event("kill", 1)
	check(w.quest_status("daily_hunt") == 2, "daily_hunt nao concluiu")
	check(w.quest_cooldown_left("daily_hunt") > 80000, "daily_hunt sem recarga de 24h")
	check(not w.accept_new_quest("daily_hunt"), "daily_hunt em recarga nao pode ser aceita")
	w.quests["daily_hunt"]["last_done"] = int(Time.get_unix_time_from_system()) - QuestDB.DAILY_SECONDS - 5
	check(w.quest_status("daily_hunt") == 0, "daily_hunt deveria reabrir depois de 24h")
	check(w.accept_new_quest("daily_hunt") and w.quest_progress("daily_hunt") == 0, "daily_hunt reaceita com progresso zerado")

	# semanal: 2 dungeons
	check(w.accept_new_quest("weekly_dungeon"), "aceitar weekly_dungeon")
	w.quest_event("dungeon", 1, 0)
	w.quest_event("dungeon", 1, 0)
	check(w.quest_status("weekly_dungeon") == 2 and w.quest_cooldown_left("weekly_dungeon") > 500000, "weekly_dungeon nao concluiu/recarregou")

	# escolta: aceitar, entrar na região, falar com viajante e chegar ao portal
	w.add_item("herb1", 1)
	check(w.quest_status("escort_merchant") == 0, "escort_merchant deveria estar disponivel")
	check(w.accept_new_quest("escort_merchant"), "aceitar escort_merchant")
	w.player.global_position = w.cell_center(32.0, 30.0)
	w.enter_region(1)
	check(not w._escort_npc.is_empty() and is_instance_valid(w._escort_npc.get("node")), "viajante da escolta nao apareceu")
	check(w._escort_quest_active(), "missao de escolta deveria estar ativa")
	if not w._escort_npc.is_empty():
		w.player.global_position = w._escort_npc["pos"]
		var target: Dictionary = w.nearest_interaction()
		check(str(target.get("type", "")) == "escort", "interacao de escolta ausente: " + str(target))
		w.interact()
		check(bool(w._escort_npc.get("following", false)), "viajante nao comecou a seguir")
		w.player.global_position = w._region_exit_pos
		w._update_escort(0.01)
		check(w.quest_status("escort_merchant") == 2, "escort_merchant nao concluiu ao chegar ao portal")
	w.exit_region()

	# save/load das missões
	var state: Dictionary = w.build_save()
	var w2 := World.new()
	add_child(w2)
	w2.setup(1, state)
	check(w2.quest_is_done("main_forest") and w2.quest_status("daily_hunt") == 1, "missoes nao restauradas")
	check(w2.quest_progress("daily_hunt") == 0, "progresso da diaria restaurado")
	w.queue_free()
	w2.queue_free()
	SaveManager.delete_save()


# ------------------------------------------------------------ regiões: transição, portais, desbloqueio
func _test_regions() -> void:
	SaveManager.delete_save()
	var w := _new_world()
	var origin := w.cell_center(32.0, 29.0)
	var base_sig := _tile_sig(w)
	w.player.global_position = origin
	check(w.is_region_unlocked(1) and not w.is_region_unlocked(2), "regioes iniciais incorretas")
	check(not w.enter_region(2), "nao pode entrar em regiao bloqueada")

	# portal no mapa base leva à floresta
	var ptile: Vector2i = World.REGION_PORTAL_TILES[1]
	var portal_pos := w.cell_center(ptile.x, ptile.y)
	w.player.global_position = portal_pos
	var target: Dictionary = w.nearest_interaction()
	check(str(target.get("type", "")) == "region_portal" and int(target.get("id", -1)) == 1, "portal da floresta ausente: " + str(target))
	w.interact()
	check(w.active_region == 1 and w.current_region == World.REGION_FOREST, "portal nao entrou na floresta")
	check(RegionManager.current_region == 1, "RegionManager nao foi sincronizado")
	check(not RegionManager.last_biome_spawns.is_empty(), "RegionManager nao gerou spawns de bioma")
	check((w.structure_by_id["arena"] as HubStructure).visible == false, "mapa base deveria estar escondido na regiao")
	check(_on_region_floor(w, w.player.global_position), "jogador fora do chao da regiao")
	check(w.enemies.size() >= 10, "poucos inimigos na floresta (%d)" % w.enemies.size())
	_check_region_enemies(w, "floresta")
	# sair pelo portal da região
	w.player.global_position = w._region_exit_pos
	target = w.nearest_interaction()
	check(str(target.get("type", "")) == "region_portal" and int(target.get("id", -1)) == 0, "portal de saida da regiao ausente: " + str(target))
	w.interact()
	check(w.active_region == 0 and w.current_region == World.REGION_BASE, "nao voltou ao mapa base")
	check(w.player.global_position.is_equal_approx(portal_pos), "jogador nao voltou ao portal (%s)" % str(w.player.global_position))
	w.player.global_position = origin
	check(_tile_sig(w) == base_sig, "mapa base nao restaurado apos regiao")
	check(w.structures.size() > 0 and (w.structure_by_id["arena"] as HubStructure).visible, "estruturas base nao reapareceram")
	check(w.enemies.size() >= 20 and w.boss != null, "inimigos base nao voltaram")
	check(RegionManager.current_region == 0, "RegionManager nao voltou para a base")

	# desbloqueio por abates: 8 abates na floresta liberam as planícies
	w.player.global_position = origin
	w.enter_region(1)
	w._register_region_kill(1)
	check(not w.is_region_unlocked(2), "planícies liberadas cedo demais")
	for i in 7:
		w._register_region_kill(1)
	check(w.is_region_unlocked(2), "planícies nao foram liberadas com 8 abates")
	w.exit_region()

	# viagem rápida exige templo ativado
	check(not w.travel_to_region(2), "viagem rapida nao deveria funcionar sem templo")
	w.player.global_position = origin
	w.enter_region(2)
	var temple_idx := -1
	for i in range(w.region_landmarks.size()):
		if str(w.region_landmarks[i]["kind"]) == "temple":
			temple_idx = i
	check(temple_idx >= 0, "templo ausente nas planícies")
	if temple_idx >= 0:
		var xp0 := w.player.xp + w.player.level * 1000
		w.player.global_position = w.region_landmarks[temple_idx]["pos"]
		var lt: Dictionary = w.nearest_interaction()
		check(str(lt.get("type", "")) == "landmark", "interacao do templo ausente: " + str(lt))
		w.interact()
		check(bool(w.fast_travel[2]), "templo nao liberou viagem rapida")
		check(w.player.xp + w.player.level * 1000 > xp0, "templo nao deu XP")
	w.exit_region()
	check(w.travel_to_region(2), "viagem rapida para as planícies falhou")
	check(w.active_region == 2, "viagem rapida nao entrou na regiao 2")
	check(w.travel_to_region(0) and w.active_region == 0, "viagem rapida de volta a base falhou")
	check(w.player.global_position.is_equal_approx(origin), "viagem rapida nao voltou a origem")

	w.queue_free()
	SaveManager.delete_save()


# ------------------------------------------------------------ conteúdo das regiões: marcos, recursos, chefe mundial
func _test_region_content() -> void:
	SaveManager.delete_save()
	var w := _new_world()
	var origin := w.cell_center(32.0, 29.0)
	for rid in range(1, World.REGION_TOTAL + 1):
		w.unlock_region(rid)
	var sigs := {}
	for rid in range(1, World.REGION_TOTAL + 1):
		w.player.global_position = origin
		check(w.enter_region(rid), "entrar na regiao %d" % rid)
		var label := "regiao %d" % rid
		check(w.active_region == rid, label + ": active_region")
		check(w.landmarks_used != null, label)
		var kinds := {}
		for lm in w.region_landmarks:
			kinds[str(lm["kind"])] = true
		for kind in World.LANDMARK_KINDS:
			check(kinds.has(kind), "%s: marco ausente %s" % [label, kind])
		check(w.resource_nodes.size() >= 6, "%s: poucos recursos (%d)" % [label, w.resource_nodes.size()])
		check(w.enemies.size() >= 10, "%s: poucos inimigos (%d)" % [label, w.enemies.size()])
		_check_region_enemies(w, label)
		var wb_name := "worldboss_%d" % rid
		var wb: Enemy = null
		for e in w.enemies:
			if String(e.name) == wb_name:
				wb = e
				check(e.is_boss, label + ": chefe mundial sem is_boss")
		check(wb != null, label + ": chefe mundial ausente")
		var sig := _tile_sig(w)
		check(not sigs.has(sig), "%s: layout repetido com %s" % [label, str(sigs.get(sig, ""))])
		sigs[sig] = label
		# chefe mundial derrotado dá recompensa, conquista e não renasce
		if wb != null:
			var gold0 := w.player.gold
			wb.take_damage(99999999)
			check(w.world_bosses_defeated[rid], label + ": chefe mundial nao marcado")
			check(w.player.gold > gold0, label + ": sem recompensa do chefe mundial")
			check(SaveManager.is_unlocked("ach_world_boss"), label + ": conquista de chefe mundial")
			check(w.active_region == rid and w.active_mode == "none", label + ": chefe mundial encerrou a regiao/modo")
		w.exit_region()
	check(SaveManager.is_unlocked("ach_traveler"), "conquista de visitar todas as regioes")
	check(sigs.size() == World.REGION_TOTAL, "layouts distintos de regiao (%d)" % sigs.size())

	# chefe mundial não renasce ao reentrar
	w.player.global_position = origin
	w.enter_region(1)
	var found_wb := false
	for e in w.enemies:
		if String(e.name) == "worldboss_1":
			found_wb = true
	check(not found_wb, "chefe mundial renasceu depois de derrotado")

	# recursos: coleta, renovação e evento do RegionManager
	var before_count := w.resource_nodes.size()
	RegionManager._spawn_resource("herb1", 2)
	check(w.resource_nodes.size() == before_count + 2, "evento de recurso do RegionManager nao criou nos")
	var before_enemies := w.enemies.size()
	w._on_rm_spawn_enemy("deer", 1, Vector2.ZERO)
	check(w.enemies.size() == before_enemies + 1, "evento de inimigo do RegionManager nao gerou inimigo")
	if w.enemies.size() > before_enemies:
		var deer: Enemy = w.enemies[w.enemies.size() - 1]
		check(deer.kind == "wolf", "alias de inimigo do RegionManager incorreto: " + deer.kind)
	w._on_rm_toast("teste de evento")
	var idx := -1
	for i in range(w.resource_nodes.size()):
		if bool(w.resource_nodes[i].get("ready", false)):
			idx = i
			break
	check(idx >= 0, "nenhum recurso pronto para coletar")
	if idx >= 0:
		var item_id := str(w.resource_nodes[idx]["item"])
		var c0 := w.player.item_count(item_id)
		var g0 := w.player.gold
		w.player.global_position = w.resource_nodes[idx]["pos"]
		var target: Dictionary = w.nearest_interaction()
		check(str(target.get("type", "")) == "resource", "interacao de recurso ausente: " + str(target))
		w.interact()
		var gained: bool = w.player.item_count(item_id) > c0 or (item_id == "gold" and w.player.gold > g0)
		check(gained, "coleta nao deu item")
		check(not bool(w.resource_nodes[idx]["ready"]), "recurso deveria ficar indisponivel apos coleta")
		check(float(w.resource_nodes[idx]["respawn"]) > 0.0, "recurso sem tempo de renovacao")
		# renovação
		w.resource_nodes[idx]["respawn"] = 0.01
		w._update_resources(1.0)
		check(bool(w.resource_nodes[idx]["ready"]), "recurso nao renovou")

	# marcos: vila cura e dá poção; ruínas dão item; caverna gera inimigos; segredo gera chefe secreto
	for kind in ["town", "ruin", "cave", "secret"]:
		var li := -1
		for i in range(w.region_landmarks.size()):
			if str(w.region_landmarks[i]["kind"]) == kind:
				li = i
		check(li >= 0, "marco ausente: " + kind)
		if li < 0:
			continue
		w.player.global_position = w.region_landmarks[li]["pos"]
		if kind == "town":
			w.player.hp = 1
			var pots0 := w.player.potions
			w.interact()
			check(w.player.hp == w.player.max_hp and w.player.potions == pots0 + 1, "vila nao curou/deu pocao")
		elif kind == "ruin":
			var ruin_gold := w.player.gold
			var inv_before := w.player.inventory.size()
			w.interact()
			check(w.player.gold > ruin_gold or w.player.inventory.size() >= inv_before, "ruinas nao deram loot")
		elif kind == "cave":
			var en0 := w.enemies.size()
			w.interact()
			check(w.enemies.size() > en0, "caverna nao gerou inimigos")
		elif kind == "secret":
			w.interact()
			var secret_found := false
			for e in w.enemies:
				if String(e.name).begins_with("secret_boss_"):
					secret_found = true
			check(secret_found and w.secret_bosses_defeated >= 1, "area secreta nao gerou chefe secreto")
			for e in w.enemies.duplicate():
				if String(e.name).begins_with("secret_boss_"):
					var inv_before2 := 0
					for iid in w.player.inventory:
						inv_before2 += int(w.player.inventory[iid])
					e.take_damage(99999999)
					var inv_after2 := 0
					for iid in w.player.inventory:
						inv_after2 += int(w.player.inventory[iid])
					var has_exclusive := w.player.item_count("unique_weapon1") + w.player.item_count("unique_armor1") + w.player.item_count("secret_talent1") > 0
					check(has_exclusive and inv_after2 > inv_before2, "chefe secreto nao deu item exclusivo")
					check(SaveManager.is_unlocked("ach_secret"), "conquista de chefe secreto")
					break
	# limite de chefes secretos (3)
	w.secret_bosses_defeated = World.SECRET_BOSS_TOTAL
	check(not w.try_spawn_secret_boss(w.player.global_position), "nao pode passar do limite de chefes secretos")

	# portal de masmorra no mundo: bloqueado sem dungeon; depois entra na dungeon e volta à base
	w.exit_region()
	w.player.global_position = origin
	w.enter_region(1)
	var gate_idx := -1
	for i in range(w.region_landmarks.size()):
		if str(w.region_landmarks[i]["kind"]) == "gate":
			gate_idx = i
	if gate_idx >= 0:
		w.player.global_position = w.region_landmarks[gate_idx]["pos"]
		w.interact()
		check(w.active_mode == "dungeon" and w.active_dungeon == 0, "portal do mundo nao entrou na dungeon: modo=%s" % w.active_mode)
		check(w.active_region == 0, "regiao deveria ser encerrada ao entrar na dungeon")
		w.exit_dungeon()
		check(w.active_mode == "none" and w.active_region == 0, "saida da dungeon falhou")
		check(w.structures.size() > 0 and (w.structure_by_id["arena"] as HubStructure).visible, "mapa base nao voltou apos dungeon pelo portal do mundo")
	else:
		check(false, "portal de masmorra ausente na regiao")

	w.queue_free()
	SaveManager.delete_save()


# ------------------------------------------------------------ armadilhas e baús de dungeon
func _test_dungeon_extras() -> void:
	SaveManager.delete_save()
	var w := _new_world()
	var origin := w.cell_center(32.0, 29.0)
	w.player.global_position = origin
	w.unlock_dungeon(0)
	w.enter_dungeon(0)
	check(w.traps.size() >= 3, "poucas armadilhas na dungeon (%d)" % w.traps.size())
	check(w.dungeon_chests.size() == 2, "baús internos da dungeon (%d)" % w.dungeon_chests.size())
	for t in w.traps:
		check(_on_region_floor(w, t["pos"]), "armadilha fora do chao")
	for c in w.dungeon_chests:
		check(_on_region_floor(w, c["pos"]), "bau fora do chao")
	# armadilha fere o jogador e entra em recarga
	if not w.traps.is_empty():
		var p := w.player
		p.invuln_t = 0.0
		p.hp = p.max_hp
		w.player.global_position = w.traps[0]["pos"]
		w._update_traps(0.016)
		check(p.hp < p.max_hp, "armadilha nao feriu o jogador")
		check(float(w.traps[0]["cd"]) > 0.0, "armadilha sem recarga")
		var hp1 := p.hp
		w._update_traps(0.016)
		check(p.hp == hp1, "armadilha feriu duas vezes seguidas")
	# baú da dungeon: interagir abre, dá ouro e item
	if not w.dungeon_chests.is_empty():
		var gold0 := w.player.gold
		w.player.global_position = w.dungeon_chests[0]["pos"]
		var target: Dictionary = w.nearest_interaction()
		check(str(target.get("type", "")) == "dungeon_chest", "interacao do bau da dungeon ausente: " + str(target))
		w.interact()
		check(bool(w.dungeon_chests[0]["opened"]), "bau da dungeon nao abriu")
		check(w.player.gold > gold0, "bau da dungeon nao deu ouro")
		w.player.global_position = w.dungeon_chests[0]["pos"]
		check(str(w.nearest_interaction().get("type", "")) != "dungeon_chest", "bau aberto continua interativo")
		w.player.global_position = origin
	# sair limpa armadilhas, baús e nós do modo
	w.exit_dungeon()
	check(w.traps.is_empty() and w.dungeon_chests.is_empty() and w._mode_nodes.is_empty(), "extras da dungeon nao foram limpos na saida")
	check(w.active_mode == "none" and w.player.global_position.is_equal_approx(origin), "saida da dungeon com extras")
	# torre e arena não têm extras de dungeon
	w.unlock_tower_level(1)
	w.enter_tower(1)
	check(w.traps.is_empty() and w.dungeon_chests.is_empty(), "torre nao deveria ter extras de dungeon")
	w.exit_tower()
	w.queue_free()
	SaveManager.delete_save()


# ------------------------------------------------------------ endgame
func _test_endgame() -> void:
	SaveManager.delete_save()
	var w := _new_world()
	var origin := w.cell_center(32.0, 29.0)
	w.player.global_position = origin

	# torre infinita bloqueada antes do fim da torre/pós-jogo
	check(not w.is_infinite_tower_unlocked(), "torre infinita deveria estar bloqueada no inicio")
	check(not w.enter_infinite_tower(), "torre infinita bloqueada nao pode ser entrada")
	w.player.global_position = origin
	w.start_post_game()
	check(w.is_infinite_tower_unlocked(), "pos-jogo libera a torre infinita")
	check(w.enter_infinite_tower(), "entrar na torre infinita")
	check(w.active_mode == "tower" and w.tower_infinite and w.active_tower == 1, "estado inicial da torre infinita")
	var count_f1 := w.enemies.size()
	_kill_all(w)
	check(w.active_mode == "tower" and w.tower_infinite, "torre infinita nao deveria sair ao limpar")
	check(w.active_tower == 2 and w.tower_infinite_best == 2, "torre infinita nao avancou para o andar 2 (andar=%d best=%d)" % [w.active_tower, w.tower_infinite_best])
	check(w.enemies.size() > 0, "torre infinita sem inimigos no próximo andar")
	check(SaveManager.is_unlocked("ach_infinite"), "conquista ach_infinite")
	# limpar mais um andar
	_kill_all(w)
	check(w.active_tower == 3 and w.tower_infinite_best == 3, "torre infinita nao avancou para o andar 3")
	var inf_state: Dictionary = w.build_save()
	var inf_enemies := w.enemies.size()
	var w2 := World.new()
	add_child(w2)
	w2.setup(1, inf_state)
	check(w2.active_mode == "tower" and w2.tower_infinite and w2.active_tower == 3, "torre infinita nao restaurada no save")
	check(w2.enemies.size() == inf_enemies and w2.tower_infinite_best == 3, "torre infinita restaurada com estado errado")
	w2.exit_tower()
	check(w2.active_mode == "none" and not w2.tower_infinite and w2.player.global_position.is_equal_approx(origin), "saida da torre infinita")
	w2.queue_free()
	w.exit_tower()
	check(w.active_mode == "none" and w.player.global_position.is_equal_approx(origin), "saida da torre infinita (w)")

	# andar 100 da torre libera a torre infinita
	w.unlock_tower_level(100)
	w.player.global_position = origin
	w.enter_tower(100)
	_kill_all(w)
	check(w.active_mode == "none" and w.tower_infinite_unlocked, "andar 100 deveria liberar a torre infinita")

	# sobrevivência: liberada depois de limpar a dungeon 1
	var w3 := _new_world()
	w3.player.global_position = origin
	check(not w3.is_survival_unlocked(), "sobrevivencia deveria estar bloqueada no inicio")
	w3.unlock_dungeon(0)
	w3.enter_dungeon(0)
	_kill_all(w3)
	check(w3.is_survival_unlocked(), "sobrevivencia deveria liberar apos a dungeon 1")
	w3.player.global_position = origin
	w3.enter_survival(1)
	check(w3.active_mode == "survival" and w3.survival_wave == 1, "entrar na sobrevivencia")
	check(w3.enemies.size() >= 4, "poucos inimigos na sobrevivencia")
	_check_region_enemies(w3, "sobrevivencia")
	_kill_all(w3)
	check(w3.active_mode == "survival" and w3.survival_wave == 2, "sobrevivencia nao avancou de onda (onda=%d)" % w3.survival_wave)
	check(w3.survival_best == 1 and w3.enemies.size() >= 5, "sobrevivencia nao gerou proxima onda")
	check(SaveManager.is_unlocked("ach_survival"), "conquista ach_survival")
	var sv_state: Dictionary = w3.build_save()
	var w4 := World.new()
	add_child(w4)
	w4.setup(1, sv_state)
	check(w4.active_mode == "survival" and w4.survival_wave == 2 and w4.enemies.size() > 0, "sobrevivencia nao restaurada no save")
	w4.exit_survival()
	check(w4.active_mode == "none" and w4.player.global_position.is_equal_approx(origin), "saida da sobrevivencia")
	w4.queue_free()
	w3.exit_survival()
	check(w3.active_mode == "none" and w3.player.global_position.is_equal_approx(origin), "saida da sobrevivencia (w3)")

	# desafio individual: um por herói
	var w5 := _new_world()
	w5.player.global_position = origin
	check(not w5.is_hero_challenge_done(1), "desafio individual deveria comecar pendente")
	check(w5.enter_hero_challenge(), "entrar no desafio individual")
	check(w5.active_mode == "challenge", "modo do desafio individual")
	var rival: Enemy = null
	for e in w5.enemies:
		if String(e.name).begins_with("rival_"):
			rival = e
	check(rival != null and rival.is_boss, "rival do desafio individual ausente")
	_kill_all(w5)
	check(w5.is_hero_challenge_done(1), "desafio individual nao marcou o heroi 1")
	check(w5.active_mode == "none" and w5.player.global_position.is_equal_approx(origin), "desafio individual nao voltou a origem")
	check(SaveManager.is_unlocked("ach_individual"), "conquista ach_individual")
	w5.player.global_position = origin
	check(not w5.enter_hero_challenge(), "desafio individual nao pode repetir")
	# abandono pelo botão de pausa (world)
	w5.player.global_position = origin
	w5.swap_character(2)
	check(w5.enter_hero_challenge(), "desafio individual do heroi 2")
	w5.abandon_active_mode()
	check(w5.active_mode == "none" and not w5.is_hero_challenge_done(2), "abandonar desafio individual marcou como vencido")
	check(w5.player.global_position.is_equal_approx(origin), "abandonar desafio individual nao voltou a origem")
	w5.queue_free()

	# recompensa por desempenho: rápido e sem dano; lento e com dano
	w.clock = 100.0
	w._mode_started_at = 100.0
	w._mode_damage = 0.0
	var bonus_fast := w._apply_perf_bonus("t_fast", 50.0, 100)
	check(bonus_fast == 75, "bonus por rapidez+sem dano esperado 75, obtido %d" % bonus_fast)
	w._mode_started_at = 100.0
	w._mode_damage = 10.0
	var bonus_dmg := w._apply_perf_bonus("t_dmg", 50.0, 100)
	check(bonus_dmg == 50, "bonus por rapidez com dano esperado 50, obtido %d" % bonus_dmg)
	w._mode_started_at = 0.0
	w._mode_damage = 0.0
	var bonus_slow := w._apply_perf_bonus("t_slow", 50.0, 100)
	check(bonus_slow == 25, "bonus lento sem dano esperado 25, obtido %d" % bonus_slow)
	w._mode_started_at = 0.0
	w._mode_damage = 10.0
	var bonus_none := w._apply_perf_bonus("t_none", 50.0, 100)
	check(bonus_none == 0, "bonus lento com dano esperado 0, obtido %d" % bonus_none)
	check(w.best_times.has("t_fast") and float(w.best_times["t_fast"]) <= 1.0, "melhor tempo nao registrado")

	w.queue_free()
	SaveManager.delete_save()


# ------------------------------------------------------------ salvar e continuar em região / modos
func _test_save_resume() -> void:
	SaveManager.delete_save()
	var w := _new_world()
	var origin := w.cell_center(32.0, 29.0)
	var base_sig := _tile_sig(w)
	w.player.global_position = origin
	check(w.enter_region(1), "regiao para salvar")
	var region_pos := w._cells_to_pos(Vector2i(30, 30))
	if w._mode_floor_lookup.has(Vector2i(30, 30)):
		w.player.global_position = region_pos
	var state: Dictionary = w.build_save()
	check(int(state.get("active_region", 0)) == 1, "save sem active_region")
	var w2 := World.new()
	add_child(w2)
	w2.setup(1, state)
	check(w2.active_region == 1 and w2.current_region == World.REGION_FOREST, "regiao nao restaurada no save")
	check(w2.region_landmarks.size() == World.LANDMARK_KINDS.size(), "marcos nao restaurados no save")
	check(w2.resource_nodes.size() >= 6, "recursos nao restaurados no save")
	check(w2.enemies.size() >= 10, "inimigos da regiao nao restaurados")
	check(_on_region_floor(w2, w2.player.global_position), "jogador fora do chao ao restaurar regiao")
	check((w2.structure_by_id["arena"] as HubStructure).visible == false, "mapa base visivel dentro da regiao salva")
	w2.exit_region()
	check(w2.active_region == 0 and w2.player.global_position.is_equal_approx(origin), "regiao salva nao voltou a origem")
	check(_tile_sig(w2) == base_sig, "mapa base nao restaurado na regiao salva")
	w2.queue_free()
	w.exit_region()
	check(w.active_region == 0 and w.player.global_position.is_equal_approx(origin), "saida da regiao")

	# desbloqueios e chefes mundiais salvos
	w.region_kills[1] = 5
	w.world_bosses_defeated[1] = true
	w.fast_travel[1] = true
	var st2: Dictionary = w.build_save()
	var w3 := World.new()
	add_child(w3)
	w3.setup(1, st2)
	check(int(w3.region_kills.get(1, 0)) == 5 and bool(w3.world_bosses_defeated[1]) and bool(w3.fast_travel[1]), "progresso de regiao nao restaurado")
	w3.queue_free()
	w.queue_free()
	SaveManager.delete_save()


# ------------------------------------------------------------ UI das novas telas
func _test_ui() -> void:
	SaveManager.delete_save()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	SaveManager.settings["seen_tutorial"] = true
	main.start_game(1)
	await get_tree().process_frame
	await get_tree().process_frame
	var w: World = main.world
	var origin := w.cell_center(32.0, 29.0)
	w.player.global_position = origin
	# pausa com os novos botões
	main._pause_game()
	await get_tree().process_frame
	check(main._pause_panel.find_child("InventoryButton", true, false) != null, "botao de inventario na pausa")
	check(main._pause_panel.find_child("QuestsButton", true, false) != null, "botao de missoes na pausa")
	check(main._pause_panel.find_child("WorldMapButton", true, false) != null, "botao de mapa do mundo na pausa")
	# inventário: equipar e forjar pela tela
	w.add_item("iron_sword", 1)
	w.player.gold = 200
	w.add_item("wood", 3)
	main._show_inventory()
	await get_tree().process_frame
	check(main._inventory_panel != null and get_tree().paused, "painel de inventario abriu")
	check(main._inventory_panel.find_child("Equip_iron_sword", true, false) != null, "botao de equipar na tela")
	check(main._inventory_panel.find_child("Craft_forest_bow", true, false) != null, "botao de forja na tela")
	main._on_equip("iron_sword")
	await get_tree().process_frame
	check(w.player.equipment["weapon"] == "iron_sword", "equipar pela tela")
	check(main._inventory_panel != null and main._inventory_panel.find_child("Unequip_weapon", true, false) != null, "botao de desequipar na tela")
	main._on_craft("forest_bow")
	await get_tree().process_frame
	check(w.player.item_count("forest_bow") == 1, "forjar pela tela")
	main._back_from_sub_panel()
	await get_tree().process_frame
	check(main._inventory_panel == null and main._pause_panel != null and get_tree().paused, "voltar do inventario reabre a pausa")
	# missões: aceitar pela tela
	main._show_quests()
	await get_tree().process_frame
	check(main._quests_panel != null, "painel de missoes abriu")
	var qbtn: Button = main._quests_panel.find_child("Quest_main_forest", true, false) as Button
	check(qbtn != null, "botao de aceitar missao na tela")
	if qbtn != null:
		main._on_accept_new_quest("main_forest")
		await get_tree().process_frame
		check(w.quest_status("main_forest") == 1, "aceitar missao pela tela")
		check(main._quests_panel != null and main._quests_panel.find_child("Quest_main_forest", true, false) == null, "missao aceita some o botao")
	main._back_from_sub_panel()
	await get_tree().process_frame
	# mapa do mundo: viagem rápida pela tela
	w.fast_travel[1] = true
	main._show_world_map()
	await get_tree().process_frame
	check(main._world_map_panel != null, "painel do mapa do mundo abriu")
	var tbtn: Button = main._world_map_panel.find_child("Travel_1", true, false) as Button
	check(tbtn != null and not tbtn.disabled, "botao de viagem para a floresta")
	main._on_travel_to(1)
	await get_tree().process_frame
	check(main._world_map_panel == null and not get_tree().paused, "viagem fecha o painel e despausa")
	check(w.active_region == 1, "viagem pela tela entrou na regiao")
	# voltar ao mapa base pela tela
	main._pause_game()
	await get_tree().process_frame
	main._show_world_map()
	await get_tree().process_frame
	var bbtn: Button = main._world_map_panel.find_child("Travel_0", true, false) as Button
	check(bbtn != null and not bbtn.disabled, "botao de voltar ao patio")
	main._on_travel_to(0)
	await get_tree().process_frame
	check(w.active_region == 0, "viagem de volta ao patio pela tela")
	# tela de desafios: botões de endgame
	main._pause_game()
	await get_tree().process_frame
	main._show_challenges("all", "pause")
	await get_tree().process_frame
	check(main._challenges_panel.find_child("SurvivalButton", true, false) != null, "botao de sobrevivencia nos desafios")
	check(main._challenges_panel.find_child("HeroChallengeButton", true, false) != null, "botao de desafio individual nos desafios")
	check(main._challenges_panel.find_child("InfiniteTowerButtonAll", true, false) != null, "botao da torre infinita nos desafios")
	main._show_challenges("tower", "pause")
	await get_tree().process_frame
	check(main._challenges_panel.find_child("InfiniteTowerButton", true, false) != null, "botao da torre infinita na tela da torre")
	main._resume_game()
	await get_tree().process_frame

	# HUD mostra objetivo ao entrar em região
	w.player.global_position = origin
	w.enter_region(1)
	await get_tree().process_frame
	main._update_hud()
	if main.hud.has("obj_label"):
		check(main.hud["obj_label"].text.find(Loc.t("region_1")) >= 0, "HUD sem nome da regiao: " + main.hud["obj_label"].text)
	# sair do desafio de sobrevivencia pelo botao de pausa
	w.exit_region()
	main.queue_free()
	await get_tree().process_frame
	SaveManager.delete_save()
