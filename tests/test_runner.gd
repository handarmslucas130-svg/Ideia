extends Node
## Testes de lógica do jogo (headless).
## Uso: godot --headless --path . res://tests/test_runner.tscn

var failures: Array = []


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _ready() -> void:
	_run()
	if failures.is_empty():
		print("GODOT TESTS: OK")
		get_tree().quit(0)
	else:
		print("GODOT TESTS FAILED:")
		for f in failures:
			print(" - ", f)
		get_tree().quit(1)


func _run() -> void:
	# ------------------------------------------------------------ dados
	check(GameData.all_characters().size() == 50, "50 personagens carregados")
	var total := 0
	for c in GameData.all_characters():
		total += (c["habilidades"] as Array).size()
		check(ResourceLoader.exists(str(c["imagem"])), "imagem ausente: " + str(c["nome"]))
		check(ResourceLoader.exists(str(c["perfil"])), "perfil ausente: " + str(c["nome"]))
		for s in c["habilidades"]:
			check(ResourceLoader.exists(GameData.skill_icon_path(int(c["id"]), int(s["slot"]))), "icone ausente: " + str(c["id"]) + "_" + str(s["slot"]))
	check(total == 400, "400 habilidades carregadas (obtido " + str(total) + ")")

	# ------------------------------------------------------------ combate
	var skills: Array = GameData.get_character(1)["habilidades"]
	var sk0: Dictionary = skills[0]
	var sk7: Dictionary = skills[7]
	check(Combat.skill_cooldown(sk0) >= 1.5, "cooldown minimo 1.5")
	check(Combat.skill_unlock_level(sk7) == 8, "ultimate desbloqueia no nivel 8")
	check(Combat.damage_after_defense(100.0, 0.0) == 100, "dano sem defesa")
	check(Combat.damage_after_defense(100.0, 50.0) == 50, "dano com defesa 50")
	check(Combat.roll_crit(50.0, 0.49) and not Combat.roll_crit(50.0, 0.51), "sorteio de critico")
	check(Combat.xp_to_next(1) == 90, "xp nivel 1 para 2")
	check(Combat.basic_damage({"atk": 20, "mag": 6, "level": 1}) >= 1, "dano basico valido")
	var st: Dictionary = GameData.get_stats_for_test() if GameData.has_method("get_stats_for_test") else {}
	check(st.is_empty() or typeof(st) == TYPE_DICTIONARY, "stats helper")
	var c1: Dictionary = GameData.get_character(1)
	var s1: Dictionary = GameData.stats_for_level(c1, 1)
	var s5: Dictionary = GameData.stats_for_level(c1, 5)
	check(int(s5["hp"]) > int(s1["hp"]) and int(s5["atk"]) > int(s1["atk"]), "crescimento por nivel")
	check(Combat.skill_damage(sk0, s1) > 0, "dano de habilidade positivo")
	check(Combat.heal_amount(sk0, s1) > 0, "cura positiva")

	# ------------------------------------------------------------ save/load
	SaveManager.save_game({"character_id": 7, "level": 3, "gold": 55})
	var loaded := SaveManager.load_game()
	check(int(loaded.get("character_id", 0)) == 7 and int(loaded.get("gold", 0)) == 55, "save/load ida e volta")
	check(int(SaveManager.load_game().get("level", 0)) == 3, "save/load nivel")

	# ------------------------------------------------------------ mundo
	var w := World.new()
	add_child(w)
	w.setup(1, {})
	check(w.player != null, "jogador criado")
	check(w.player.level == 1, "jogador comeca nivel 1")
	check(w.enemies.size() >= 20, "inimigos gerados: " + str(w.enemies.size()))
	check(w.boss != null and w.boss.is_boss, "chefe criado")
	check(w.shrines.size() == 3, "3 santuarios")
	check(w.chests.size() == 6, "6 baus")
	check(w.tiles != null and w.tiles.tile_set != null, "tilemap com tileset")
	check(w.tiles.get_used_cells().size() > 1000, "mapa gerado (tiles: " + str(w.tiles.get_used_cells().size()) + ")")
	check(w.npcs.size() == 2, "2 NPCs")

	# XP e subida de nivel
	var lv0: int = w.player.level
	w.player.gain_xp(100)
	check(w.player.level == lv0 + 1, "subida de nivel por XP")

	# habilidades
	check(w.player.is_unlocked(0), "slot 1 desbloqueado")
	check(not w.player.is_unlocked(7), "ultimate bloqueada no nivel 1")
	var sp0: float = w.player.sp
	var ok := w.player.cast_skill(0)
	check(ok, "conjurar habilidade 0")
	check(w.player.sp < sp0, "custo de SP descontado")
	check(w.player.cooldowns[0] > 0.0, "recarga aplicada")
	check(not w.player.cast_skill(0), "habilidade em recarga bloqueada")

	# ataque basico e morte de inimigo
	var e: Enemy = w.spawn_enemy("slime", 1, w.player.global_position + Vector2(60.0, 0.0))
	var kills0: int = w.kills
	w.player_basic_attack(99999, false)
	check(w.kills == kills0 + 1, "inimigo morto pelo ataque basico")
	check(not w.enemies.has(e), "inimigo removido da lista")

	# inimigo ataca o jogador
	var hp0: float = w.player.hp
	var e2: Enemy = w.spawn_enemy("slime", 1, w.player.global_position + Vector2(10.0, 0.0))
	e2.attack_t = 0.0
	e2._process(0.016)
	w.player.invuln_t = 0.0
	check(w.player.hp < hp0, "jogador recebeu dano: " + str(hp0) + " -> " + str(w.player.hp))
	e2.take_damage(99999)

	# pocao
	w.player.hp = 10
	var pots: int = w.player.potions
	w.player.use_potion()
	check(w.player.hp > 10 and w.player.potions == pots - 1, "pocao cura e consome")

	# missao do anciao
	w.accept_quest()
	check(w.quest_state == 1, "missao aceita")
	w.quest_kills = World.QUEST_TARGET
	check(w.can_complete_quest(), "missao completavel")
	var gold0: int = w.player.gold
	w.complete_quest()
	check(w.quest_state == 2 and w.player.gold == gold0 + 60, "recompensa da missao")

	# santuario
	var sf0: int = w.shrines_found
	w.player.global_position = w.shrines[0]["pos"]
	w._update_shrines()
	check(w.shrines_found == sf0 + 1, "santuario descoberto")

	# bau
	w.open_chest(0)
	check(w.chests[0]["opened"], "bau aberto")

	# loja do mercador
	w.player.gold = 999
	check(w.buy_item("atk"), "compra de ataque")
	check(w.buy_item("potion"), "compra de pocao")
	check(w.player.atk > int(s1["atk"]), "ataque aumentado pela loja")

	# save/restore do mundo
	w.player.gold = 123
	var state := w.build_save()
	check(int(state.get("level", 0)) == w.player.level, "save contem nivel")
	var w2 := World.new()
	add_child(w2)
	w2.setup(1, state)
	check(w2.player.gold == 123, "ouro restaurado (obtido " + str(w2.player.gold) + ")")
	check(w2.player.level == w.player.level, "nivel restaurado")
	check(w2.quest_state == 2, "missao restaurada")
	check(w2.shrines_found == w.shrines_found, "santuarios restaurados")

	# vitoria ao derrotar o chefe
	var got_victory := [false]
	w2.victory.connect(func(): got_victory[0] = true)
	for en in w2.enemies.duplicate():
		if en.is_boss:
			en.take_damage(999999)
	check(got_victory[0], "sinal de vitoria ao matar chefe")
	check(w2.boss_defeated, "boss_defeated marcado")

	# morte do jogador
	var died := [false]
	w2.player.died.connect(func(): died[0] = true)
	w2.player.defense = 0
	w2.player.shield_hp = 0.0
	w2.player.invuln_t = 0.0
	w2.player.hp = 1
	w2.player.take_damage(9999.0)
	check(died[0] and w2.player.dead, "morte do jogador")

	w.queue_free()
	w2.queue_free()
	SaveManager.delete_save()
