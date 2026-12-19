extends Node
## Teste de fumaça da UI e do fluxo principal (headless).
## Uso: godot --headless --path . res://tests/smoke_runner.tscn

var failures: Array = []
var main: Node = null


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _has_text(root: Node, text: String) -> bool:
	if root == null or text == "":
		return false
	if root is Label and (root as Label).text.find(text) >= 0:
		return true
	if root is Button and (root as Button).text.find(text) >= 0:
		return true
	for c in root.get_children():
		if _has_text(c, text):
			return true
	return false


func _stand_pos(hs: HubStructure) -> Vector2:
	var body := hs.get_node("StructureCollision") as Node2D
	var col := body.get_child(0) as CollisionShape2D
	var shape := col.shape as CircleShape2D
	return hs.position + body.position + Vector2(0.0, shape.radius + 14.0)


func _ready() -> void:
	_run()


func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	check(main.state == "menu", "estado inicial deve ser menu")
	check(main.ui_root != null, "menu deve ter interface")

	# seleção de personagem
	main.show_char_select()
	await get_tree().process_frame
	main._on_char_selected(25)
	main._on_char_selected(50)
	check(main.selected_char_id == 50, "selecao de personagem")

	# iniciar partida (tutorial aparece na primeira vez)
	SaveManager.settings["seen_tutorial"] = false
	main.start_game(1)
	await get_tree().process_frame
	await get_tree().process_frame
	check(main.state == "game", "estado deve ser game")
	check(main.world != null and main.world.player != null, "mundo e jogador criados")
	check(main.hud.has("hp") and main.hud.has("slots") and main.hud["slots"].size() == 8, "HUD com barras e 8 slots")
	check(get_tree().paused, "tutorial deve pausar o jogo")
	main._close_tutorial()
	check(not get_tree().paused, "fechar tutorial deve despausar")

	# ações do jogador
	main._do_attack()
	await get_tree().create_timer(0.35).timeout
	main._do_skill(0)
	main._do_skill(7)
	main._do_potion()
	main._do_interact()
	main._on_toast("teste")
	await get_tree().process_frame
	await get_tree().process_frame
	main._update_hud()

	# pausa e configurações
	main._pause_game()
	check(get_tree().paused, "pausa deve pausar")
	main._on_save_pressed()
	check(SaveManager.has_save(), "salvar manual deve criar save")
	main._show_settings("pause")
	await get_tree().process_frame
	main._on_music_changed(50.0)
	main._on_sfx_changed(40.0)
	main._on_lang_selected(1)
	main._on_lang_selected(0)
	main._on_shake_toggled(false)
	main._on_shake_toggled(true)
	main._on_dmg_toggled(false)
	main._on_dmg_toggled(true)
	main._close_settings()
	check(get_tree().paused, "deve continuar pausado apos configuracoes")
	check(main._pause_panel != null, "painel de pausa reconstruido")
	main._resume_game()
	check(not get_tree().paused, "continuar deve despausar")

	# menu principal + continuar
	var gold_before: int = main.world.player.gold
	main.show_menu()
	check(main.state == "menu", "menu apos sair")
	check(SaveManager.has_save(), "save preservado")
	main._continue_game()
	await get_tree().process_frame
	await get_tree().process_frame
	check(main.state == "game", "continuar inicia partida")
	check(main.world.player.gold == gold_before, "continuar restaura ouro")
	check(not get_tree().paused, "continuar sem tutorial")

	# diálogos de NPC
	main._open_npc_dialogue("elder")
	check(get_tree().paused and main._dialogue_panel != null, "dialogo do anciao")
	main._on_accept_quest("elder")
	main._close_dialogue()
	check(not get_tree().paused, "fechar dialogo despausa")
	main._open_npc_dialogue("merchant")
	main.world.player.gold = 200
	main._on_buy("merchant", "potion")
	main._on_buy("merchant", "atk")
	main._on_buy("merchant", "def")
	main._close_dialogue()
	check(not get_tree().paused, "fechar loja despausa")

	# telas do hub abertas pelas estruturas da praça
	check(main.world.structures.size() == World.STRUCTURE_DEFS.size(), "praça com todas as estruturas")
	var secs := {"tower": "hub_tower_name", "arena": "hub_arena_name", "portal": "hub_portal_name", "postgame": "hub_postgame_name"}
	for sid in secs:
		var hs: HubStructure = main.world.structure_by_id.get(sid)
		check(hs != null, "estrutura ausente: " + str(sid))
		if hs == null:
			continue
		main.world.player.global_position = _stand_pos(hs)
		main._do_interact()
		check(main._challenges_panel != null and get_tree().paused, "estrutura %s nao abriu desafios" % sid)
		check(main._challenges_back == "map", "voltar de %s deve ir ao mapa" % sid)
		check(_has_text(main._challenges_panel, Loc.t(str(secs[sid]))), "titulo correto em %s" % sid)
		var back_btn := main._challenges_panel.find_child("ChallengesBackButton", true, false) as Button
		check(back_btn != null and back_btn.text == Loc.t("hub_back_map"), "botao voltar ao mapa em %s" % sid)
		if sid == "tower":
			check(main._challenges_panel.find_child("TowerFloor_1", true, false) != null, "torre sem andar 1")
			check(main._challenges_panel.find_child("TowerFloor_%d" % World.TOWER_TOTAL, true, false) != null, "torre sem ultimo andar")
			check(main._challenges_panel.find_child("TowerEnterButton", true, false) != null, "torre sem botao entrar")
		elif sid == "arena":
			check(main._challenges_panel.find_child("ArenaWave_1", true, false) != null, "arena sem onda 1")
			check(main._challenges_panel.find_child("ArenaWave_%d" % World.ARENA_WAVE_TOTAL, true, false) != null, "arena sem ultima onda")
			check(main._challenges_panel.find_child("ArenaEnterButton", true, false) != null, "arena sem botao entrar")
		elif sid == "portal":
			check(main._challenges_panel.find_child("Dungeon_1", true, false) != null, "portal sem dungeon 1")
			check(main._challenges_panel.find_child("Dungeon_%d" % World.DUNGEON_TOTAL, true, false) != null, "portal sem ultima dungeon")
		else:
			check(_has_text(main._challenges_panel, Loc.t("locked_boss")) or main._challenges_panel.find_child("PostGameButton", true, false) != null, "altar sem estado de pos-jogo")
		main._back_from_challenges()
		check(main._challenges_panel == null and main._challenges_back == "pause" and not get_tree().paused, "voltar ao mapa apos %s" % sid)

	# Salão dos Personagens: abrir pela estrutura, bloquear herói atual e trocar o ativo
	var heroes: HubStructure = main.world.structure_by_id.get("heroes")
	check(heroes != null, "estrutura do salao dos personagens")
	if heroes != null:
		main.world.player.global_position = _stand_pos(heroes)
		main._do_interact()
		check(main._hall_panel != null and get_tree().paused and main._hall_mode == "heroes", "salao dos personagens aberto")
		check(_has_text(main._hall_panel, Loc.t("characters_hall_title")), "titulo do salao dos personagens")
		check(_has_text(main._hall_panel, str(GameData.get_character(1).get("nome", ""))), "salao lista o heroi ativo")
		var hall_back := main._hall_panel.find_child("HallBackButton", true, false) as Button
		check(hall_back != null and hall_back.text == Loc.t("hub_back_map"), "salao com botao voltar ao mapa")
		main._on_hall_choose_hero(1)
		check(main._hall_panel != null and get_tree().paused and int(main.world.player.data.get("id", 0)) == 1, "escolher o heroi ja ativo nao muda nada")
		main._on_hall_choose_hero(12)
		check(int(main.world.player.data.get("id", 0)) == 12, "salao troca o heroi ativo")
		check(main._hall_panel == null and not get_tree().paused, "trocar heroi fecha o salao e despausa")
		check(main.hud.has("hp") and main.hud_layer != null and is_instance_valid(main.hud_layer), "HUD reconstruido apos troca")
		check(main.last_char_id == 12, "retry deve usar o heroi ativo escolhido")
		main.world.set_team([12])

	# Salão da Equipe: adicionar/remover companheiros, limite de 3 e lider bloqueado
	var team: HubStructure = main.world.structure_by_id.get("team")
	check(team != null, "estrutura do salao da equipe")
	if team != null:
		main.world.player.global_position = _stand_pos(team)
		main._do_interact()
		check(main._hall_panel != null and get_tree().paused and main._hall_mode == "team", "salao da equipe aberto")
		check(_has_text(main._hall_panel, Loc.t("team_hall_title")), "titulo do salao da equipe")
		check(main._hall_team_label != null and main._hall_team_label.text == Loc.t("team_current", [str(GameData.get_character(12).get("nome", ""))]), "rotulo inicial da equipe: " + (main._hall_team_label.text if main._hall_team_label != null else "nulo"))
		check(_has_text(main._hall_panel, Loc.t("team_leader_note")), "nota do lider no salao da equipe")
		main._on_hall_toggle_team(12)
		check(main.world.team_ids == [12], "lider nao pode ser removido pelo salao")
		main._on_hall_toggle_team(5)
		check(main.world.team_ids.has(5) and main.world.team_ids.size() == 2, "adicionar companheiro pelo salao")
		var name5 := str(GameData.get_character(5).get("nome", ""))
		check(main._hall_team_label != null and main._hall_team_label.text.find(name5) >= 0, "rotulo da equipe atualizado ao adicionar")
		main._on_hall_toggle_team(7)
		check(main.world.team_ids.size() == 3, "equipe com lider e dois companheiros")
		main._on_hall_toggle_team(9)
		check(main.world.team_ids.size() == 3 and not main.world.team_ids.has(9), "limite de 3 herois pelo salao")
		main._on_hall_toggle_team(5)
		check(not main.world.team_ids.has(5) and main.world.team_ids.size() == 2, "remover companheiro pelo salao")
		check(main._hall_team_label != null and main._hall_team_label.text.find(name5) < 0, "rotulo da equipe atualizado ao remover")
		main._close_hall()
		check(main._hall_panel == null and main._hall_team_label == null and not get_tree().paused, "fechar salao da equipe")
		main.world.set_team([12])

	# telas do hub: conquistas, ranking, creditos, opcoes e mercado
	var info_secs := {"achievements": "achievements_title", "ranking": "ranking_title", "credits": "credits_title"}
	for sid in info_secs:
		main._open_hub_screen(sid)
		check(main._info_panel != null and get_tree().paused, "tela %s nao abriu" % sid)
		check(_has_text(main._info_panel, Loc.t(str(info_secs[sid]))), "titulo correto em %s" % sid)
		var iback := main._info_panel.find_child("InfoBackButton", true, false) as Button
		check(iback != null and iback.text == Loc.t("hub_back_map"), "botao voltar ao mapa em %s" % sid)
		if sid == "achievements":
			var all_ok := true
			for aid in Loc.ACHIEVEMENTS:
				if not _has_text(main._info_panel, Loc.t(str(aid))):
					all_ok = false
			check(all_ok, "santuario deveria listar todas as conquistas")
		main._close_info_panel()
		check(main._info_panel == null and not get_tree().paused, "fechar info %s" % sid)

	main._open_hub_screen("options")
	check(main._settings_panel != null and get_tree().paused and main.settings_back == "map", "oficina de opcoes aberta")
	check(_has_text(main._settings_panel, Loc.t("settings")), "titulo das opcoes")
	check(_has_text(main._settings_panel, Loc.t("controls")), "secao de controles nas opcoes")
	check(main.hud_layer != null and not main.hud_layer.visible, "HUD oculto nas opcoes")
	main._close_settings()
	check(main._settings_panel == null and not get_tree().paused, "fechar opcoes despausa a partida")
	check(main.hud_layer != null and main.hud_layer.visible and main.settings_back == "map", "HUD restaurado apos opcoes")

	var market: HubStructure = main.world.structure_by_id.get("market")
	check(market != null, "estrutura do mercado")
	if market != null:
		main.world.player.global_position = _stand_pos(market)
		main._do_interact()
		check(main._dialogue_panel != null and get_tree().paused, "mercado abre dialogo do mercador")
		check(_has_text(main._dialogue_panel, Loc.t("merchant_name")), "dialogo do mercado com titulo do mercador")
		check(_has_text(main._dialogue_panel, Loc.t("buy_potion")), "dialogo do mercado com compra de pocao")
		main._close_dialogue()
		check(main._dialogue_panel == null and not get_tree().paused, "fechar mercado despausa")

	# game over e tentar de novo
	main.world.player.invuln_t = 0.0
	main.world.player.shield_hp = 0.0
	main.world.player.take_damage(999999.0)
	await get_tree().process_frame
	check(main.state == "game_over", "game over")
	main._on_retry()
	await get_tree().process_frame
	await get_tree().process_frame
	check(main.state == "game" and not get_tree().paused, "tentar novamente")

	# vitória
	main._on_victory()
	await get_tree().process_frame
	check(main.state == "victory", "vitoria")
	check(SaveManager.is_unlocked("ach_boss"), "conquista do chefe")
	check(not SaveManager.has_save(), "save apagado apos vitoria")

	# telas secundárias
	main.show_char_select()
	main._show_achievements()
	main._show_ranking()
	main._show_credits()
	main._show_settings("menu")
	await get_tree().process_frame
	main._close_settings()
	await get_tree().process_frame
	check(main.state == "menu" and main.ui_root != null, "volta ao menu")

	SaveManager.delete_save()
	if failures.is_empty():
		print("SMOKE TESTS: OK")
		get_tree().quit(0)
	else:
		print("SMOKE TESTS FAILED:")
		for f in failures:
			print(" - ", f)
		get_tree().quit(1)
