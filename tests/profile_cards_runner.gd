extends Node
## Testes dos cards de perfil (fotos de perfil dos 50 personagens).
## Uso: godot --headless --path . res://tests/profile_cards_runner.tscn

var failures: Array = []
var main: Node = null


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _card_path(tex: Texture2D) -> String:
	return tex.resource_path if tex != null else ""


func _expect_card(root: Node, node_name: String, char_id: int, label: String) -> void:
	var card := root.find_child(node_name, true, false) as TextureRect
	check(card != null, label + ": card ausente")
	if card == null:
		return
	var want := str(GameData.get_character(char_id).get("profile_card", ""))
	check(_card_path(card.texture) == want, label + ": card errado (esperado %s)" % want)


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


func _ready() -> void:
	_run()


func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame

	# 1) banco de dados: 50 cards validos, unicos, com cache
	var chars := GameData.all_characters()
	check(chars.size() == 50, "esperado 50 personagens")
	var seen := {}
	for c in chars:
		var cid := int(c.get("id", 0))
		var path := str(c.get("profile_card", ""))
		check(path.begins_with("res://assets/characters/profile_cards/"), "card fora da pasta: " + str(cid))
		check(path.ends_with("_card.jpg"), "nome padrao do card: " + str(cid))
		check(not seen.has(path), "card duplicado: " + path)
		seen[path] = cid
		var tex := GameData.profile_card_texture(cid)
		check(tex != null, "textura do card nao carregou: " + str(cid))
		check(tex != null and tex.resource_path == path, "textura do card trocada: " + str(cid))
		check(GameData.profile_card_texture(cid) == tex, "cache do card: " + str(cid))

	# 2) selecao de personagens: percorre os 50 e confere o card de cada um
	main.show_char_select()
	await get_tree().process_frame
	await get_tree().process_frame
	for c in chars:
		var cid := int(c.get("id", 0))
		main._on_char_selected(cid)
		await get_tree().process_frame
		_expect_card(main._details_box, "HeroProfileCard", cid, "selecao id %d" % cid)
	main._on_char_selected(25)
	main._on_char_selected(7)
	check(main.selected_char_id == 7, "troca de selecao")

	# 3) equipe: cards dos integrantes e atualizacao automatica
	SaveManager.settings["seen_tutorial"] = true
	main.start_game(1)
	await get_tree().process_frame
	await get_tree().process_frame
	var w: World = main.world
	w.set_team([1, 5, 7])
	main._show_hall("team")
	await get_tree().process_frame
	check(main._hall_team_cards != null and main._hall_team_cards.get_child_count() == 3, "equipe com 3 cards")
	for cid in [1, 5, 7]:
		_expect_card(main._hall_team_cards, "ProfileCard_%02d" % int(cid), int(cid), "equipe slot %d" % int(cid))
	main._on_hall_toggle_team(5)
	await get_tree().process_frame
	check(main._hall_team_cards.get_child_count() == 2, "equipe atualiza ao remover")
	main._on_hall_toggle_team(12)
	await get_tree().process_frame
	check(main._hall_team_cards.get_child_count() == 3, "equipe atualiza ao adicionar")
	_expect_card(main._hall_team_cards, "ProfileCard_12", 12, "equipe slot 12")
	main._close_hall()

	# salao dos personagens: cada linha tem o card do personagem
	main._show_hall("heroes")
	await get_tree().process_frame
	var listed_cards := 0
	for c in chars:
		if main._hall_panel.find_child("ProfileCard_%02d" % int(c.get("id", 0)), true, false) != null:
			listed_cards += 1
	check(listed_cards == 50, "salao dos personagens com 50 cards (obtido %d)" % listed_cards)
	main._close_hall()

	# 4) arena: desafiante x adversario, avanco de onda e persistencia do perfil
	w.set_team([1])
	main._show_challenges("arena", "map")
	await get_tree().process_frame
	var pid := int(w.player.data.get("id", 0))
	_expect_card(main._challenges_panel, "ArenaChallengerCard", pid, "arena desafiante")
	var rival1: int = int(main._arena_rival_id(1))
	check(rival1 != pid, "adversario nao pode ser o desafiante")
	_expect_card(main._challenges_panel, "ArenaOpponentCard", rival1, "arena adversario onda 1")
	main._back_from_challenges()

	w.unlock_arena_wave(2)
	main._show_challenges("arena", "map")
	await get_tree().process_frame
	var rival2: int = int(main._arena_rival_id(2))
	check(rival2 != rival1, "proximo desafiante muda com a onda")
	_expect_card(main._challenges_panel, "ArenaOpponentCard", rival2, "arena adversario onda 2")
	var active_name := str(GameData.get_character(pid).get("nome", ""))
	check(_has_text(main._challenges_panel, Loc.t("arena_winner", [1, active_name])), "arena mostra vencedor da onda anterior")
	check(_has_text(main._challenges_panel, Loc.t("arena_next_challenger", [str(GameData.get_character(rival2).get("nome", ""))])), "arena mostra proximo desafiante")
	main._back_from_challenges()

	w.enter_arena(1)
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_card(main.hud_layer, "PlayerAvatar", pid, "HUD na arena")
	check(w.current_arena_wave == 1, "arena onda 1 ativa")
	w.exit_arena()
	await get_tree().process_frame
	_expect_card(main.hud_layer, "PlayerAvatar", pid, "HUD apos sair da arena")

	# 5) salvar e retornar: heroi e card continuam os mesmos
	SaveManager.save_game(w.build_save())
	var loaded := SaveManager.load_game()
	main.show_menu()
	await get_tree().process_frame
	main.start_game(int(loaded.get("character_id", 1)), loaded)
	await get_tree().process_frame
	await get_tree().process_frame
	var back_id := int(main.world.player.data.get("id", 0))
	check(back_id == pid, "heroi salvo restaurado")
	_expect_card(main.hud_layer, "PlayerAvatar", back_id, "HUD apos continuar")

	SaveManager.delete_save()
	if failures.is_empty():
		print("PROFILE CARDS TESTS: OK")
		get_tree().quit(0)
	else:
		print("PROFILE CARDS TESTS FAILED:")
		for f in failures:
			print(" - ", f)
		get_tree().quit(1)
