extends Node
## Verificação automática de layout da UI: roda o jogo de verdade, percorre as telas
## e MEDE os Controls (não depende de olhar imagens).
##
## Uso (display real ou Xvfb + Mesa llvmpipe; NÃO usar --headless):
##   godot --path . --rendering-driver opengl3 res://tests/ui_verify_runner.tscn -- \
##       [--lang=pt|en] [--shots-dir=/caminho] [--tag=prefixo] \
##       [--inject=overflow|truncate|overlap|blank]
##
## Para cada tela (menu, seleção dos 50 heróis + detalhes de cada herói, tutorial,
## gameplay com HUD, pausa, opções, diálogos, loja, game over, vitória, conquistas,
## ranking, créditos) o script verifica:
##   (a) imagem renderizada em branco/uniforme (mede cores e "tinta") e presença dos
##       textos esperados da tela;
##   (b) todo Control visual fora de ScrollContainer que ultrapassa o viewport ou a
##       área segura (4 px), ou que sai do container visual que o abriga;
##   (c) texto cortado/truncado/maior que o recipiente: mede o texto com a fonte real
##       (Label: largura/altura do texto; Button/CheckButton/OptionButton: texto vs
##       área útil descontando margens, ícone e separação) e compara com o tamanho
##       mínimo do nó;
##   (d) sobreposição: dois controles com texto visível cujos retângulos de texto
##       desenhados se cruzam (mais de 2 px em cada eixo).
##
## Escopo: Controls de UI (ui_root e HUD). Rótulos presos ao mundo (nome de NPC,
## número de dano) são entidades do jogo em coordenadas de mundo, não da UI.
##
## --inject=KIND injeta uma violação conhecida na tela de menu e serve para provar
## que a verificação falha (usado por tools/verify_ui.sh --self-test).

const SAFE_MARGIN := 4.0
const EPS := 1.0
const MIN_COLORS := 3
const MIN_INK_RATIO := 0.0012

var mode_lang := "pt"
var out_dir := ""
var tag := ""
var inject := ""
var main: Node = null
var violations: Array = []
var screens_checked := 0
var nodes_checked := 0
var images_checked := 0
var current_screen := ""
var last_img_w := 0
var last_img_h := 0
var last_colors := 0
var last_ink := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--lang="):
			mode_lang = arg.substr("--lang=".length())
		elif arg.begins_with("--shots-dir="):
			out_dir = arg.substr("--shots-dir=".length())
		elif arg.begins_with("--tag="):
			tag = arg.substr("--tag=".length())
		elif arg.begins_with("--inject="):
			inject = arg.substr("--inject=".length())
	if out_dir != "":
		DirAccess.make_dir_recursive_absolute(out_dir)
	_run()


func _wait(frames: int = 3) -> void:
	for i in range(frames):
		await get_tree().process_frame


func _add(msg: String) -> void:
	violations.append("[%s] %s" % [current_screen, msg])


func _finish() -> void:
	var seen := {}
	var unique: Array = []
	for v in violations:
		if not seen.has(v):
			seen[v] = true
			unique.append(v)
	if unique.is_empty():
		print("UI VERIFY OK lang=%s screens=%d nodes=%d images=%d violations=0" % [mode_lang, screens_checked, nodes_checked, images_checked])
		get_tree().quit(0)
	else:
		print("UI VERIFY FAILED lang=%s screens=%d nodes=%d images=%d violations=%d unique=%d" % [mode_lang, screens_checked, nodes_checked, images_checked, violations.size(), unique.size()])
		for v in unique:
			print("VIOLATION " + str(v))
		get_tree().quit(1)


# =================================================================== fluxo real
func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(6)
	Loc.set_lang(mode_lang)

	# menu principal
	main.show_menu()
	await _wait(6)
	if inject != "":
		await _run_injection()
		return
	await _audit_screen("menu", [Loc.t("game_title"), Loc.t("game_subtitle"), Loc.t("play"),
		Loc.t("achievements"), Loc.t("ranking"), Loc.t("options"), Loc.t("credits"), Loc.t("quit")])

	# seleção dos 50 heróis
	main.show_char_select()
	await _wait(5)
	var c1: Dictionary = GameData.get_character(1)
	await _audit_screen("hero_select", [Loc.t("choose_hero"), Loc.t("start_adventure"), Loc.t("back"),
		Loc.t("skills"), Loc.t("hp"), str(c1["nome"]), str(c1["classe"])])
	_expect_count("botoes de heroi (Hero_01..Hero_50)", _count_named("Hero_"), 50, true)
	# detalhes de cada um dos 50 heróis no idioma corrente (nomes, classes e 8 habilidades)
	for c in GameData.all_characters():
		main._on_char_selected(int(c["id"]))
		await _wait(2)
		await _audit_screen("hero_select_detalhes_%02d" % int(c["id"]), [str(c["nome"]), str(c["classe"]), Loc.t("skills")])
	main._on_char_selected(25)
	await _wait(2)

	# partida + tutorial
	SaveManager.settings["seen_tutorial"] = false
	main.start_game(25)
	await _wait(5)
	await _audit_screen("tutorial", [Loc.t("tutorial_title"), Loc.t("tutorial_start"), "W A S D"])
	main._close_tutorial()
	await _wait(3)

	# gameplay com HUD completo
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
	var hud_expect := [Loc.t("attack"), Loc.t("potion"), Loc.t("gold"), Loc.t("objectives"),
		Loc.t("hp"), Loc.t("xp"), Loc.t("level"), Loc.t("level_up", [p.level])]
	await _audit_screen("gameplay", hud_expect)
	_expect_count("slots de habilidade (SkillSlot_1..8)", _count_named("SkillSlot_"), 8, true)
	await get_tree().create_timer(0.3).timeout
	p.cast_skill(2)
	await get_tree().create_timer(0.1).timeout
	await _audit_screen("gameplay_skill2", [Loc.t("attack"), Loc.t("potion"), Loc.t("gold"), Loc.t("hp")])

	# pausa
	main._pause_game()
	await _wait(4)
	await _audit_screen("pause", [Loc.t("pause"), Loc.t("resume"), Loc.t("options"), Loc.t("save"),
		Loc.t("save_exit"), Loc.t("main_menu")])

	# inventário, missões, mapa do mundo e desafios (expansão)
	w.add_item("iron_sword", 1)
	w.add_item("leather_armor", 1)
	w.add_item("herb1", 2)
	w.equip_item("iron_sword")
	w.player.gold = 400
	w.accept_new_quest("main_forest")
	main._show_inventory()
	await _wait(4)
	await _audit_screen("inventory", [Loc.t("inventory"), Loc.t("crafting"), Loc.t("slot_weapon"),
		Loc.t("slot_armor"), Loc.t("slot_accessory"), Loc.t("equip")])
	main._show_quests()
	await _wait(4)
	await _audit_screen("quests", [Loc.t("quests"), Loc.t("quest_type_main"), Loc.t("quest_type_daily"),
		Loc.t("quest_accept")])
	main._show_world_map()
	await _wait(4)
	await _audit_screen("world_map", [Loc.t("world_map"), Loc.t("region_1"), Loc.t("wm_travel"), Loc.t("wm_current")])
	main._resume_game()
	await _wait(2)
	main._pause_game()
	await _wait(2)
	main._show_challenges("all", "pause")
	await _wait(4)
	await _audit_screen("challenges_all", [Loc.t("challenges"), Loc.t("tower_infinite"), Loc.t("hero_challenge"),
		Loc.t("survival")])
	main._show_challenges("tower", "pause")
	await _wait(4)
	await _audit_screen("challenges_tower", [Loc.t("tower_infinite_best", [w.tower_infinite_best]), Loc.t("enter")])
	main._back_from_challenges()
	await _wait(3)

	# opções
	main._show_settings("pause")
	await _wait(4)
	await _audit_screen("settings", [Loc.t("settings"), Loc.t("music"), Loc.t("sfx"), Loc.t("language"),
		Loc.t("screen_shake"), Loc.t("damage_numbers"), Loc.t("back")])
	main._close_settings()
	await _wait(3)
	main._resume_game()
	await _wait(3)

	# diálogo do Ancião (pronto para recompensa)
	w.quest_kills = World.QUEST_TARGET
	p.global_position = w.cell_center(29.5, 27.3)
	await _wait(3)
	main._do_interact()
	await _wait(4)
	await _audit_screen("dialogue_elder", [Loc.t("elder_name"), Loc.t("elder_ready"), Loc.t("receive_reward"), Loc.t("close")])
	main._close_dialogue()
	await _wait(2)

	# loja do Mercador
	main._open_npc_dialogue("merchant")
	await _wait(4)
	await _audit_screen("dialogue_merchant", [Loc.t("merchant_name"), Loc.t("merchant_intro"),
		Loc.t("buy_potion"), Loc.t("buy_atk"), Loc.t("buy_def"), Loc.t("close")])
	main._close_dialogue()
	await _wait(2)

	# Salão dos Personagens (estrutura real da praça)
	var hall_heroes: HubStructure = w.structure_by_id.get("heroes")
	if hall_heroes == null:
		_add("estrutura do Salao dos Personagens ausente")
	else:
		p.global_position = _stand_pos(hall_heroes)
		await _wait(3)
		main._do_interact()
		await _wait(4)
		await _audit_screen("hall_heroes", [Loc.t("characters_hall_title"), Loc.t("same_hero"),
			Loc.t("choose_active_hero"), Loc.t("hub_back_map"), str(GameData.get_character(25).get("nome", ""))])
		main._close_hall()
		await _wait(2)

	# Salão da Equipe (estrutura real da praça, com equipe cheia)
	var hall_team: HubStructure = w.structure_by_id.get("team")
	if hall_team == null:
		_add("estrutura do Salao da Equipe ausente")
	else:
		w.set_team([25, 1, 2])
		var team_names: Array = []
		for cid in w.team_ids:
			team_names.append(str(GameData.get_character(int(cid)).get("nome", "")))
		p.global_position = _stand_pos(hall_team)
		await _wait(3)
		main._do_interact()
		await _wait(4)
		await _audit_screen("hall_team", [Loc.t("team_hall_title"), Loc.t("team_current", [", ".join(team_names)]),
			Loc.t("team_leader_note"), Loc.t("set_as_leader"), Loc.t("remove_from_team"), Loc.t("hub_back_map")])
		main._close_hall()
		await _wait(2)
		w.set_team([25])

	# game over
	p.invuln_t = 0.0
	p.shield_hp = 0.0
	p.take_damage(999999.0)
	await _wait(5)
	await _audit_screen("game_over", [Loc.t("game_over"), Loc.t("retry"), Loc.t("main_menu")])

	# vitória
	main._on_retry()
	await _wait(5)
	main._on_victory()
	await _wait(5)
	await _audit_screen("victory", [Loc.t("victory"), Loc.t("victory_sub"), Loc.t("new_game"), Loc.t("main_menu")])

	# telas secundárias
	main.show_menu()
	await _wait(4)
	main._show_achievements()
	await _wait(4)
	var ach_expect: Array = [Loc.t("achievements_title")]
	for id in Loc.ACHIEVEMENTS:
		ach_expect.append(Loc.t(str(id)))
	await _audit_screen("achievements", ach_expect)
	main._show_ranking()
	await _wait(4)
	await _audit_screen("ranking", [Loc.t("ranking_title"), Loc.t("victories"), Loc.t("best_time"), Loc.t("best_level")])
	main._show_credits()
	await _wait(4)
	await _audit_screen("credits", [Loc.t("credits_title"), "Eldergard", "Godot 4.4.1"])

	SaveManager.delete_save()
	Loc.set_lang(str(SaveManager.settings.get("lang", "pt")))
	_finish()


func _run_injection() -> void:
	var vp := get_viewport().get_visible_rect()
	var fake := Control.new()
	fake.name = "InjectedRoot"
	fake.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fake.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main.ui_root.add_child(fake)
	match inject:
		"overflow":
			var l := Label.new()
			l.name = "InjectedOverflowLabel"
			l.text = "INJECTED TEXT OUTSIDE THE VIEWPORT LIMIT"
			l.position = Vector2(vp.size.x - 40.0, 40.0)
			fake.add_child(l)
		"truncate":
			var l := Label.new()
			l.name = "InjectedTruncatedLabel"
			l.text = "INJECTED TRUNCATED TEXT FAR TOO LONG FOR THIS BOX"
			l.position = Vector2(200.0, 240.0)
			l.size = Vector2(90.0, 24.0)
			l.clip_text = true
			fake.add_child(l)
		"overlap":
			for i in range(2):
				var l := Label.new()
				l.name = "InjectedOverlapLabel%d" % (i + 1)
				l.text = "INJECTED OVERLAPPING TEXT %s" % ("A" if i == 0 else "B")
				l.position = Vector2(300.0, 300.0 + 4.0 * float(i))
				l.add_theme_font_size_override("font_size", 22)
				fake.add_child(l)
		"blank":
			for c in main.ui_root.get_children():
				if c != fake:
					c.queue_free()
			await _wait(3)
			var cr := ColorRect.new()
			cr.name = "InjectedBlankLayer"
			cr.color = Color(0.2, 0.2, 0.2)
			cr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			fake.add_child(cr)
		_:
			_add("injecao desconhecida: " + inject)
	await _wait(3)
	await _audit_screen("injetado_" + inject, [Loc.t("game_title"), Loc.t("play")])
	_finish()


# =================================================================== coleta
func _ui_roots() -> Array:
	var roots: Array = []
	if main == null:
		return roots
	if main.ui_root != null and is_instance_valid(main.ui_root):
		roots.append(main.ui_root)
	if main.hud_layer != null and is_instance_valid(main.hud_layer):
		for ch in main.hud_layer.get_children():
			if ch is Control:
				roots.append(ch)
	return roots


func _collect_controls(node: Node, out: Array) -> void:
	for ch in node.get_children():
		if ch is Control:
			out.append(ch)
			_collect_controls(ch, out)


func _all_controls() -> Array:
	var controls: Array = []
	for root in _ui_roots():
		_collect_controls(root, controls)
	return controls


func _control_text(c: Control) -> String:
	if c is Label:
		return (c as Label).text
	if c is OptionButton:
		var ob := c as OptionButton
		if ob.selected >= 0:
			return ob.get_item_text(ob.selected)
	if c is BaseButton:
		return str(c.get("text"))
	return ""


func _describe(c: Control) -> String:
	var parts: Array = []
	var n: Node = c
	while n != null and n is Control:
		var nm := String(n.name)
		if n is Label:
			var tx := (n as Label).text.replace("\n", " / ")
			if tx.strip_edges() != "":
				if tx.length() > 26:
					tx = tx.substr(0, 23) + "..."
				nm += "['" + tx + "']"
		elif n is BaseButton:
			var bt := _control_text(n as Control).replace("\n", " / ")
			if bt != "":
				nm += "['" + bt + "']"
		parts.push_front(nm)
		n = n.get_parent()
	while parts.size() > 5:
		parts.pop_front()
	return "/".join(parts)


func _is_visual(c: Control) -> bool:
	return (c is Label) or (c is BaseButton) or (c is PanelContainer) or (c is Panel) \
		or (c is ColorRect) or (c is TextureRect) or (c is Range) or (c is VirtualJoystick)


func _clip_rect(c: Control, vp: Rect2) -> Rect2:
	var clip := vp
	var n: Node = c.get_parent()
	while n != null and n is Control:
		var ac := n as Control
		if ac.clip_contents:
			clip = clip.intersection(ac.get_global_rect())
		n = n.get_parent()
	return clip


func _same_rect(a: Rect2, b: Rect2) -> bool:
	return absf(a.position.x - b.position.x) < 0.05 and absf(a.position.y - b.position.y) < 0.05 \
		and absf(a.size.x - b.size.x) < 0.05 and absf(a.size.y - b.size.y) < 0.05


func _count_named(prefix: String) -> int:
	var n := 0
	for c in _all_controls():
		if String(c.name).begins_with(prefix) and c.is_visible_in_tree():
			n += 1
	return n


func _expect_count(desc: String, got: int, want: int, exact: bool) -> void:
	if (exact and got != want) or (not exact and got < want):
		_add("ELEMENTO AUSENTE: %s esperado %s%d, encontrado %d" % [desc, "==" if exact else ">=", want, got])


# =================================================================== (a) imagem e textos esperados
func _audit_image(screen: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if out_dir != "":
		img.save_png(out_dir.path_join(tag + screen + ".png"))
	images_checked += 1
	var w := img.get_width()
	var h := img.get_height()
	last_img_w = w
	last_img_h = h
	var step := maxi(1, int(round(minf(float(w), float(h)) / 180.0)))
	var buckets := {}
	var total := 0
	for y in range(step / 2, h, step):
		for x in range(step / 2, w, step):
			var col := img.get_pixel(x, y)
			var key: int = ((col.r8 >> 3) << 10) | ((col.g8 >> 3) << 5) | (col.b8 >> 3)
			buckets[key] = int(buckets.get(key, 0)) + 1
			total += 1
	var dom_count := 0
	for k in buckets:
		if int(buckets[k]) > dom_count:
			dom_count = int(buckets[k])
	last_colors = buckets.size()
	last_ink = 1.0 - float(dom_count) / float(maxi(1, total))
	if buckets.size() < MIN_COLORS or last_ink < MIN_INK_RATIO:
		_add("TELA EM BRANCO/UNIFORME: imagem %dx%d cores=%d tinta=%.4f (minimo %.4f)" % [w, h, buckets.size(), last_ink, MIN_INK_RATIO])


func _stand_pos(hs: HubStructure) -> Vector2:
	var body := hs.get_node("StructureCollision") as Node2D
	var col := body.get_child(0) as CollisionShape2D
	var shape := col.shape as CircleShape2D
	return hs.position + body.position + Vector2(0.0, shape.radius + 14.0)


func _audit_expected(expects: Array) -> void:
	if expects.is_empty():
		return
	var texts: Array = []
	for c in _all_controls():
		if not c.is_visible_in_tree():
			continue
		var txt := _control_text(c)
		if txt.strip_edges() != "":
			texts.append(txt)
	for e in expects:
		var needle := str(e)
		var found := false
		for t in texts:
			if str(t).find(needle) >= 0:
				found = true
				break
		if not found:
			_add("ELEMENTO AUSENTE: texto esperado '%s' nao aparece em nenhum controle visivel" % needle)


func _audit_screen(screen: String, expects: Array) -> void:
	current_screen = screen
	var n0 := nodes_checked
	var v0 := violations.size()
	await _audit_image(screen)
	_audit_expected(expects)
	_audit_layout()
	screens_checked += 1
	print("[screen] %-30s lang=%s nodes=%-3d %dx%d cores=%-4d tinta=%.3f viol=%d" % [screen, mode_lang, nodes_checked - n0, last_img_w, last_img_h, last_colors, last_ink, violations.size() - v0])


# =================================================================== (b)(c)(d) layout
func _measure_text(c: Control) -> Dictionary:
	var font: Font = null
	var fs := 0
	var txt := ""
	if c is Label:
		var lab := c as Label
		txt = lab.text
		if txt.strip_edges() == "":
			return {}
		font = lab.get_theme_font("font")
		fs = lab.get_theme_font_size("font_size")
		var wrap := lab.autowrap_mode != TextServer.AUTOWRAP_OFF
		var warg: float = lab.size.x if wrap else -1.0
		var ts: Vector2 = font.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, warg, fs)
		return {"kind": "label", "w": ts.x, "h": ts.y}
	if c is BaseButton:
		txt = _control_text(c)
		if txt.strip_edges() == "":
			return {}
		font = c.get_theme_font("font")
		fs = c.get_theme_font_size("font_size")
		var sb := c.get_theme_stylebox("normal")
		var avail: Vector2 = c.size - sb.get_minimum_size()
		var icon: Variant = c.get("icon")
		if icon != null and icon is Texture2D:
			var iw := float((icon as Texture2D).get_width())
			# O Button desenha o ícone limitado por icon_max_width (se definido).
			if c.has_theme_constant("icon_max_width"):
				var imw := float(c.get_theme_constant("icon_max_width"))
				if imw > 0.0:
					iw = minf(iw, imw)
			avail.x -= iw + 4.0
		if c is CheckButton:
			var ic: Texture2D = c.get_theme_icon("checked")
			if ic != null:
				avail.x -= float(ic.get_width()) + 8.0
		var max_w := 0.0
		var total_h := 0.0
		for line in txt.split("\n"):
			max_w = maxf(max_w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x)
			total_h += font.get_height(fs)
		return {"kind": "button", "w": max_w, "h": total_h, "avail_w": avail.x, "avail_h": avail.y}
	return {}


func _text_rect(c: Control, t: Dictionary, vis: Rect2) -> Rect2:
	if t["kind"] != "label":
		return c.get_global_rect().intersection(vis)
	var lab := c as Label
	var tw: float = minf(float(t["w"]), vis.size.x)
	var th: float = minf(float(t["h"]), vis.size.y)
	var x := vis.position.x
	match lab.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			x = vis.position.x + (vis.size.x - tw) * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT:
			x = vis.end.x - tw
		_:
			x = vis.position.x
	var y := vis.position.y
	match lab.vertical_alignment:
		VERTICAL_ALIGNMENT_CENTER:
			y = vis.position.y + (vis.size.y - th) * 0.5
		VERTICAL_ALIGNMENT_BOTTOM:
			y = vis.end.y - th
		_:
			y = vis.position.y
	return Rect2(Vector2(x, y), Vector2(tw, th))


func _audit_layout() -> void:
	var vp := get_viewport().get_visible_rect()
	var safe := vp.grow(-SAFE_MARGIN)
	var controls: Array = []
	for root in _ui_roots():
		_collect_controls(root, controls)
	var text_items: Array = []
	for c in controls:
		if not c.is_visible_in_tree():
			continue
		nodes_checked += 1
		var rect: Rect2 = c.get_global_rect()
		var clip := _clip_rect(c, vp)
		var vis := rect.intersection(clip)
		if vis.size.x < 1.0 or vis.size.y < 1.0:
			continue
		var clipped_by_scroll := not _same_rect(clip, vp)
		var visual := _is_visual(c)
		var full_bleed := (c is ColorRect or c is TextureRect) and rect.size.x >= vp.size.x * 0.98 and rect.size.y >= vp.size.y * 0.98
		var desc := _describe(c)

		# ---- (b) viewport, area segura e container
		if visual and not clipped_by_scroll:
			if rect.position.x < vp.position.x - EPS or rect.position.y < vp.position.y - EPS or rect.end.x > vp.end.x + EPS or rect.end.y > vp.end.y + EPS:
				_add("FORA DO VIEWPORT: %s rect=(%.1f,%.1f,%.1f,%.1f) viewport=(%.1f,%.1f)" % [desc, rect.position.x, rect.position.y, rect.size.x, rect.size.y, vp.size.x, vp.size.y])
			elif not full_bleed and (rect.position.x < safe.position.x - EPS or rect.position.y < safe.position.y - EPS or rect.end.x > safe.end.x + EPS or rect.end.y > safe.end.y + EPS):
				_add("FORA DA AREA SEGURA (%.0f px): %s rect=(%.1f,%.1f,%.1f,%.1f)" % [SAFE_MARGIN, desc, rect.position.x, rect.position.y, rect.size.x, rect.size.y])
			var anc: Node = c.get_parent()
			while anc != null and anc is Control:
				var ac := anc as Control
				if _is_visual(ac):
					var ar := ac.get_global_rect()
					if rect.position.x < ar.position.x - EPS or rect.position.y < ar.position.y - EPS or rect.end.x > ar.end.x + EPS or rect.end.y > ar.end.y + EPS:
						_add("EXTRAPOLA O CONTAINER: %s cabe em %s" % [desc, _describe(ac)])
					break
				anc = anc.get_parent()

		# ---- (c) texto cortado / truncado / maior que o recipiente
		var t := _measure_text(c)
		if t.is_empty():
			continue
		var min_sz: Vector2 = c.get_combined_minimum_size()
		if c.size.x + EPS < min_sz.x or c.size.y + EPS < min_sz.y:
			_add("COMPRIMIDO (texto cortado): %s size=(%.1f,%.1f) minimo=(%.1f,%.1f)" % [desc, c.size.x, c.size.y, min_sz.x, min_sz.y])
		if t["kind"] == "label":
			if float(t["w"]) > c.size.x + EPS:
				_add("TEXTO MAIOR QUE O RECIPIENTE (largura): %s texto=%.1f > rect=%.1f" % [desc, t["w"], c.size.x])
			if float(t["h"]) > c.size.y + EPS:
				_add("TEXTO MAIOR QUE O RECIPIENTE (altura): %s texto=%.1f > rect=%.1f" % [desc, t["h"], c.size.y])
		else:
			if float(t["w"]) > float(t["avail_w"]) + EPS:
				_add("TEXTO TRUNCADO: %s texto=%.1f > disponivel=%.1f" % [desc, t["w"], t["avail_w"]])
			if float(t["h"]) > float(t["avail_h"]) + EPS:
				_add("TEXTO TRUNCADO (altura): %s texto=%.1f > disponivel=%.1f" % [desc, t["h"], t["avail_h"]])

		# ---- (d) retângulo do texto para a checagem de sobreposição
		var tr := _text_rect(c, t, vis)
		if tr.size.x > 0.0 and tr.size.y > 0.0:
			text_items.append({"node": c, "desc": desc, "rect": tr})

	for i in range(text_items.size()):
		for j in range(i + 1, text_items.size()):
			var a: Dictionary = text_items[i]
			var b: Dictionary = text_items[j]
			var na: Control = a["node"]
			var nb: Control = b["node"]
			if na.is_ancestor_of(nb) or nb.is_ancestor_of(na):
				continue
			var ra: Rect2 = a["rect"]
			var rb: Rect2 = b["rect"]
			var inter := ra.intersection(rb)
			if inter.size.x > 2.0 and inter.size.y > 2.0:
				_add("SOBREPOSICAO DE TEXTO: %s x %s em (%.1f,%.1f,%.1f,%.1f)" % [a["desc"], b["desc"], inter.position.x, inter.position.y, inter.size.x, inter.size.y])
