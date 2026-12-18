extends Node
## Gera capturas de tela reais do jogo em execução.
## Precisa de um display (Xvfb + Mesa llvmpipe, ou área de trabalho). Não usar com --headless.
##
## Uso:
##   godot --path . --rendering-driver opengl3 res://tests/screenshot_runner.tscn -- \
##       --shots-dir=/caminho/absoluto [--tag=prefixo_] [--only=menu|select|game|pause...]
##
## O script percorre o fluxo principal (menu, seleção, tutorial, gameplay, pausa,
## opções, diálogos, game over, vitória, conquistas, ranking, créditos) e salva um PNG
## de cada tela com o tamanho real da janela.

var out_dir := ""
var tag := ""

var main: Node = null
var saved := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots-dir="):
			out_dir = arg.substr("--shots-dir=".length())
		elif arg.begins_with("--tag="):
			tag = arg.substr("--tag=".length())
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("user://screenshots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run()


func _wait(frames: int = 3) -> void:
	for i in range(frames):
		await get_tree().process_frame


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := Image.new()
	img = get_viewport().get_texture().get_image()
	var path := out_dir.path_join(tag + file_name)
	var err := img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x", img.get_height(), " err=", err)


func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(6)

	# 1) menu principal com a capa
	main.show_menu()
	await _wait(6)
	await _shot("01_menu.png")

	# 2) seleção dos 50 heróis
	main.show_char_select()
	await _wait(5)
	main._on_char_selected(1)
	await _wait(3)
	await _shot("02_char_select.png")
	main._on_char_selected(25)
	await _wait(3)
	await _shot("02b_char_select_mage.png")

	# 3) início da partida + tutorial
	SaveManager.settings["seen_tutorial"] = false
	main.start_game(25)
	await _wait(5)
	await _shot("03_tutorial.png")
	main._close_tutorial()
	await _wait(3)

	# 4) gameplay com HUD completo
	var w: World = main.world
	var p: Player = w.player
	p.gain_xp(Combat.xp_to_next(1) + Combat.xp_to_next(2) + Combat.xp_to_next(3) + 25)
	p.gold = 137
	p.potions = 4
	w.quest_state = 1
	w.quest_kills = 3
	w.shrines_found = 1
	p.max_hp = p.max_hp
	p.hp = int(p.max_hp * 0.72)
	p.sp = int(p.max_sp * 0.78)
	p.mp = int(p.max_mp * 0.62)
	var base: Vector2 = p.global_position
	w.spawn_enemy("slime", 2, base + Vector2(130.0, -34.0))
	w.spawn_enemy("wolf", 2, base + Vector2(-150.0, 62.0))
	w.spawn_enemy("skeleton", 3, base + Vector2(78.0, 138.0))
	await _wait(3)
	p.facing = Vector2(1.0, 0.0)
	p.cast_skill(0)
	await get_tree().create_timer(0.08).timeout
	await _shot("04_gameplay.png")
	await get_tree().create_timer(0.35).timeout
	p.cast_skill(2)
	await get_tree().create_timer(0.1).timeout
	await _shot("04b_gameplay_skill2.png")

	# 5) pausa
	main._pause_game()
	await _wait(4)
	await _shot("05_pause.png")

	# 6) opções
	main._show_settings("pause")
	await _wait(4)
	await _shot("06_settings.png")
	main._close_settings()
	await _wait(3)
	main._resume_game()
	await _wait(3)

	# 7) diálogos (Ancião pronto para recompensa e Mercador)
	w.quest_kills = World.QUEST_TARGET
	p.global_position = w.cell_center(29.5, 27.3)
	await _wait(3)
	main._do_interact()
	await _wait(4)
	await _shot("07_dialogue_elder.png")
	main._close_dialogue()
	await _wait(2)
	main._open_npc_dialogue("merchant")
	await _wait(4)
	await _shot("07b_dialogue_merchant.png")
	main._close_dialogue()
	await _wait(2)

	# 7c) chefe em combate: Cavaleiro das Sombras no pátio do castelo
	# (sobe o nível direto para não disparar aviso de level up na captura)
	p._apply_base(12)
	p.hp = p.max_hp
	p.sp = p.max_sp
	p.mp = p.max_mp
	p.invuln_t = 0.0
	p.global_position = w.cell_center(51.2, 10.4)
	w.camera.reset_smoothing()
	await _wait(4)
	var boss: Enemy = w.boss
	if boss != null and is_instance_valid(boss):
		boss.global_position = w.cell_center(53.2, 10.2)
		boss.attack_t = 0.0
		boss.take_damage(180, false)
		p.facing = Vector2(1.0, 0.0)
		p.basic_attack()
		await get_tree().create_timer(0.12).timeout
		p.cast_skill(0)
		await get_tree().create_timer(0.14).timeout
		await _shot("13_boss_fight.png")
		await get_tree().create_timer(0.3).timeout

	# 8) game over
	p.invuln_t = 0.0
	p.shield_hp = 0.0
	p.take_damage(999999.0)
	await _wait(5)
	await _shot("08_game_over.png")

	# 9) vitória
	main._on_retry()
	await _wait(5)
	main._on_victory()
	await _wait(5)
	await _shot("09_victory.png")

	# 10) telas secundárias
	main.show_menu()
	await _wait(4)
	main._show_achievements()
	await _wait(4)
	await _shot("10_achievements.png")
	main._show_ranking()
	await _wait(4)
	await _shot("11_ranking.png")
	main._show_credits()
	await _wait(4)
	await _shot("12_credits.png")

	SaveManager.delete_save()
	print("SCREENSHOTS DONE")
	get_tree().quit(0)
