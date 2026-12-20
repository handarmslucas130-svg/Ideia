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
		check(str(c.get("profile_card", "")) != "" and ResourceLoader.exists(str(c["profile_card"])), "card de perfil ausente: " + str(c["nome"]))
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

	_test_hub_structures()
	_test_hub_team()


# ------------------------------------------------------------ praça central e estruturas do hub
func _test_hub_structures() -> void:
	var hw := World.new()
	add_child(hw)
	hw.setup(1, {})
	var defs_count: int = World.STRUCTURE_DEFS.size()
	check(defs_count == 11, "11 estruturas definidas na praça (obtido " + str(defs_count) + ")")
	check(hw.structures.size() == defs_count, "estruturas criadas na praça (obtido " + str(hw.structures.size()) + ")")
	check(hw.structure_by_id.size() == defs_count, "indice de estruturas por id")
	check(hw.team_ids == [1], "equipe inicial tem so o heroi ativo (obtido " + str(hw.team_ids) + ")")

	var ids := {}
	var collision_circles: Array = []
	var collision_by_id := {}
	for s in hw.structures:
		var hs: HubStructure = s
		check(hs is HubStructure, "estrutura nao e HubStructure")
		check(hs.structure_id != "" and not ids.has(hs.structure_id), "id de estrutura vazio ou repetido: " + hs.structure_id)
		ids[hs.structure_id] = true
		check(hs.title != "" and hs.title != str(hs.structure_id), "titulo localizado ausente: " + hs.structure_id)
		check(hs.description != "" and hs.description != str(hs.structure_id), "descricao localizada ausente: " + hs.structure_id)
		check(hw.structure_by_id.get(hs.structure_id) == hs, "estrutura fora do indice: " + hs.structure_id)
		check(World.PLAZA_CLEAR_RECT.has_point(hs.interact_pos), "ponto de interacao fora da praça: " + hs.structure_id)
		var spr := hs.get_node_or_null("StructureSprite") as Sprite2D
		check(spr != null and spr.texture != null, "arte ausente: " + hs.structure_id)
		check(hs.get_node_or_null("Sign") is Sprite2D, "placa ausente: " + hs.structure_id)
		var name_lbl := hs.get_node_or_null("NameLabel") as Label
		check(name_lbl != null and name_lbl.text == hs.title, "nome visivel ausente: " + hs.structure_id)
		var body := hs.get_node_or_null("StructureCollision") as StaticBody2D
		check(body != null and body.get_child_count() == 1, "corpo fisico ausente: " + hs.structure_id)
		if body != null:
			var col := body.get_child(0) as CollisionShape2D
			var shape := col.shape as CircleShape2D if col != null else null
			check(shape != null and shape.radius > 0.0, "colisao sem forma circular: " + hs.structure_id)
			if shape != null:
				var center: Vector2 = hs.position + body.position
				collision_circles.append({"id": hs.structure_id, "center": center, "radius": shape.radius})
				collision_by_id[hs.structure_id] = {"center": center, "radius": shape.radius}
				check(hs.footprint.has_point(center) and hs.footprint.size.x >= shape.radius * 2.0,
					"footprint nao cobre a colisao: " + hs.structure_id)
		var prompt := hs.get_node_or_null("InteractPrompt")
		check(prompt != null and not prompt.visible, "indicador de interacao deveria iniciar oculto: " + hs.structure_id)
		var ptitle := hs.find_child("PromptTitle", true, false) as Label
		var pdesc := hs.find_child("PromptDescription", true, false) as Label
		check(ptitle != null and ptitle.text == "[E] " + hs.title, "titulo do indicador incorreto: " + hs.structure_id)
		check(pdesc != null and pdesc.text == hs.description, "descricao do indicador incorreta: " + hs.structure_id)
		hs.set_near(true)
		check(hs.is_near and prompt != null and prompt.visible, "indicador nao aparece ao aproximar: " + hs.structure_id)
		hs.set_near(false)
		for _i in range(4):
			hs._process(0.25)
		check(not hs.is_near and prompt != null and not prompt.visible, "indicador nao some ao afastar: " + hs.structure_id)

	check(ids.has("tower") and ids.has("arena") and ids.has("portal") and ids.has("heroes") and ids.has("team") and ids.has("market") and ids.has("achievements") and ids.has("ranking") and ids.has("options") and ids.has("credits") and ids.has("postgame"), "ids esperados das estruturas ausentes: " + str(ids.keys()))

	# colisoes das estruturas nao se sobrepoem
	for i in range(collision_circles.size()):
		for j in range(i + 1, collision_circles.size()):
			var a: Dictionary = collision_circles[i]
			var b: Dictionary = collision_circles[j]
			var dist: float = (a["center"] as Vector2).distance_to(b["center"] as Vector2)
			check(dist > float(a["radius"]) + float(b["radius"]), "colisoes sobrepostas: %s x %s" % [a["id"], b["id"]])

	# cada estrutura tem um ponto alcancavel (fora das colisoes) que devolve a interacao correta
	for s in hw.structures:
		var hs: HubStructure = s
		var info: Dictionary = collision_by_id[hs.structure_id]
		var center: Vector2 = info["center"]
		var radius: float = float(info["radius"])
		var stand_pos: Vector2 = center + Vector2(0.0, radius + 14.0)
		var blocked := false
		for c in collision_circles:
			if stand_pos.distance_to(c["center"]) <= float(c["radius"]) + 2.0:
				blocked = true
		check(not blocked, "ponto de acesso bloqueado por colisao: " + hs.structure_id)
		check(stand_pos.distance_to(hs.interact_pos) <= hs.interact_radius,
			"ponto de acesso fora do raio de interacao: " + hs.structure_id)
		hw.player.global_position = stand_pos
		hw._update_structure_prompts()
		var target: Dictionary = hw.nearest_interaction()
		check(str(target.get("type", "")) == "structure" and str(target.get("id", "")) == hs.structure_id,
			"interacao errada em %s: %s" % [hs.structure_id, str(target)])
		check(str(target.get("label", "")) == hs.title, "rotulo de interacao incorreto em " + hs.structure_id)
		var res: Dictionary = hw.interact()
		check(str(res.get("type", "")) == "structure" and str(res.get("id", "")) == hs.structure_id,
			"interact() nao devolveu a estrutura %s: %s" % [hs.structure_id, str(res)])
		check(hs.is_near, "indicador deveria estar ativo em " + hs.structure_id)
		for other in hw.structures:
			if other != hs:
				check(not (other as HubStructure).is_near, "indicador de %s ativo a distancia" % (other as HubStructure).structure_id)

	# longe da praça nao ha estrutura como alvo
	hw.player.global_position = hw.cell_center(6.0, 6.0)
	hw._update_structure_prompts()
	var far_target: Dictionary = hw.nearest_interaction()
	check(str(far_target.get("type", "")) != "structure", "estrutura alvo fora da praça: " + str(far_target))
	for s in hw.structures:
		check(not (s as HubStructure).is_near, "indicador ativo longe da praça: " + (s as HubStructure).structure_id)

	# portal e pos-jogo tem elementos animados proprios
	var portal: HubStructure = hw.structure_by_id["portal"]
	check(portal.is_animating() and portal.get_node_or_null("PortalEnergy") != null, "portal sem animacao de energia")
	check(portal.find_child("MagicParticles", true, false) is CPUParticles2D, "portal sem particulas")
	var post: HubStructure = hw.structure_by_id["postgame"]
	check(post.is_animating() and post.find_child("MagicParticles", true, false) is CPUParticles2D, "altar do pos-jogo sem chama/particulas")
	var market: HubStructure = hw.structure_by_id["market"]
	check(not market.is_animating() and market.get_node_or_null("StructureSprite") != null, "mercado deveria ter arte simples")

	hw.queue_free()
	SaveManager.delete_save()


# ------------------------------------------------------------ equipe e troca de herói ativo
func _test_hub_team() -> void:
	var hw := World.new()
	add_child(hw)
	hw.setup(1, {})
	hw.player.gain_xp(100)
	var lv0: int = hw.player.level
	check(lv0 >= 2, "heroi deveria subir de nivel no teste")
	hw.player.gold = 77
	hw.player.potions = 4
	hw.player.xp = 12
	var pos0 := hw.cell_center(32.0, 29.5)
	hw.player.global_position = pos0

	# montar equipe: lider + 2 companheiros, limite de 3
	check(hw.toggle_team_member(5), "adicionar primeiro companheiro")
	check(hw.toggle_team_member(7), "adicionar segundo companheiro")
	check(hw.team_ids == [1, 5, 7], "equipe montada incorreta: " + str(hw.team_ids))
	check(not hw.toggle_team_member(9), "limite de 3 herois nao respeitado")
	check(hw.team_ids.size() == 3, "equipe passou do limite: " + str(hw.team_ids))
	check(hw.toggle_team_member(5), "remover companheiro")
	check(hw.team_ids == [1, 7], "companheiro nao removido: " + str(hw.team_ids))
	check(not hw.toggle_team_member(1), "lider nao pode ser removido")
	check(hw.team_ids.has(1), "lider sumiu da equipe")
	check(not hw.toggle_team_member(999), "id invalido nao pode entrar na equipe")
	check(hw.toggle_team_member(5), "readicionar companheiro")

	# troca de heroi ativo preserva progresso e vira lider
	var hp_ratio0: float = float(hw.player.hp) / float(hw.player.max_hp)
	check(not hw.swap_character(1), "trocar pelo mesmo heroi deve falhar")
	check(not hw.swap_character(999), "trocar por heroi invalido deve falhar")
	check(hw.swap_character(12), "trocar para o heroi 12")
	check(int(hw.player.data.get("id", 0)) == 12, "heroi ativo nao mudou para 12")
	check(hw.player.level == lv0, "nivel perdido na troca")
	check(hw.player.xp == 12, "xp perdido na troca")
	check(hw.player.gold == 77, "ouro perdido na troca")
	check(hw.player.potions == 4, "pocoes perdidas na troca")
	check(hw.player.global_position == pos0, "posicao perdida na troca")
	check(absf(float(hw.player.hp) / float(hw.player.max_hp) - hp_ratio0) < 0.05, "proporcao de vida perdida na troca")
	check(hw.team_ids[0] == 12 and hw.team_ids.size() == 3 and hw.team_ids.has(1) and hw.team_ids.has(7),
		"lider/companheiros apos troca: " + str(hw.team_ids))
	check(int(hw.build_save().get("character_id", 0)) == 12, "save nao reflete o novo heroi ativo")

	# save/load da equipe
	hw.set_team([12, 5, 7])
	var state: Dictionary = hw.build_save()
	check(state.get("team", []) == [12, 5, 7], "save da equipe incorreto: " + str(state.get("team", [])))
	var hw2 := World.new()
	add_child(hw2)
	hw2.setup(12, state)
	check(hw2.team_ids == [12, 5, 7], "equipe restaurada incorreta: " + str(hw2.team_ids))
	check(hw2.player.gold == 77 and hw2.player.level == lv0, "progresso restaurado junto com a equipe")
	# lider sempre volta como heroi ativo, mesmo se a lista salva o colocar depois
	hw2.set_team([5, 12, 7])
	check(hw2.team_ids == [12, 5, 7], "heroi ativo deveria ser o lider: " + str(hw2.team_ids))

	hw.queue_free()
	hw2.queue_free()
	SaveManager.delete_save()
