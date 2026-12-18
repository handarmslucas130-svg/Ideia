extends Node
## Teste de fumaça da UI e do fluxo principal (headless).
## Uso: godot --headless --path . res://tests/smoke_runner.tscn

var failures: Array = []
var main: Node = null


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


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
