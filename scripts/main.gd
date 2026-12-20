extends Node
## Controla o fluxo do jogo: menu, seleção de personagem, partida, pausa,
## configurações, conquistas, ranking, créditos, game over e vitória.

const MENU_BG := "res://assets/ui/menu_bg.png"
const ItemDB = preload("res://scripts/game/item_db.gd")
const QuestDB = preload("res://scripts/game/quest_db.gd")

var ui_layer: CanvasLayer
var ui_root: Control
var theme_res: Theme
var _font_title: Font
var _font_body: Font

var world: World = null
var hud_layer: CanvasLayer
var hud: Dictionary = {}
var state := "menu"
var selected_char_id := 1
var last_char_id := 1
var settings_back := "menu"

var _toast_label: Label = null
var _toast_t := 0.0
var _toast_text := ""
var _toast_queue: Array = []
var _pause_panel: Control = null
var _challenges_panel: Control = null
var _challenges_back := "pause"
var _hall_panel: Control = null
var _hall_mode := "heroes"
var _hall_team_label: Label = null
var _hall_team_cards: HBoxContainer = null
var _hall_primary_btn: Button = null
var _hall_team_btn: Button = null
var _info_panel: Control = null
var _inventory_panel: Control = null
var _quests_panel: Control = null
var _world_map_panel: Control = null
var _sub_hid_hud := false
var _settings_panel: Control = null
var _dialogue_panel: Control = null
var _tutorial_panel: Control = null
var _over_panel: Control = null
var _victory_panel: Control = null
var _details_box: VBoxContainer = null
var _rebinding_action := ""
var _rebind_buttons: Dictionary = {}
var _settings_hid_hud := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists("res://assets/fonts/Cinzel.ttf"):
		_font_title = load("res://assets/fonts/Cinzel.ttf")
	if ResourceLoader.exists("res://assets/fonts/EBGaramond.ttf"):
		_font_body = load("res://assets/fonts/EBGaramond.ttf")
	theme_res = Theme.new()
	if _font_body != null:
		theme_res.default_font = _font_body
	theme_res.default_font_size = 18
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui_layer)
	show_menu()


# =================================================================== helpers
func _label(text: String, size: int = 18, color: Color = Color(0.92, 0.9, 0.85), title: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if title and _font_title != null:
		l.add_theme_font_override("font", _font_title)
	return l


func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.08, 0.07, 0.95)
	sb.border_color = Color(0.78, 0.62, 0.32, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(14)
	return sb


func _style_button(b: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.14, 0.12, 0.1, 0.96)
	normal.border_color = Color(0.62, 0.5, 0.28)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(8)
	normal.set_content_margin_all(8)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color(0.22, 0.18, 0.12, 0.98)
	hover.border_color = Color(0.95, 0.78, 0.4)
	var pressed: StyleBoxFlat = normal.duplicate()
	pressed.bg_color = Color(0.3, 0.24, 0.15)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_color_override("font_color", Color(0.94, 0.9, 0.82))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.75))


func _button(text: String, cb: Callable, min_size: Vector2 = Vector2(260, 46), size: int = 20) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(_on_ui_sound)
	b.pressed.connect(cb)
	_style_button(b)
	return b


func _on_ui_sound() -> void:
	AudioManager.play_sfx("ui")


func _spacer(h: float) -> Control:
	var s := Control.new()
	s.custom_minimum_size = Vector2(0, h)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


func _make_root() -> Control:
	for c in ui_layer.get_children():
		c.queue_free()
	ui_root = Control.new()
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.theme = theme_res
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(ui_root)
	return ui_root


func _add_bg(texture_path: String = "") -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.08, 0.11)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(bg)
	if texture_path != "" and ResourceLoader.exists(texture_path):
		var tr := TextureRect.new()
		tr.texture = load(texture_path)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui_root.add_child(tr)
		var dim := ColorRect.new()
		dim.color = Color(0.02, 0.02, 0.05, 0.6)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui_root.add_child(dim)


func _make_overlay_panel() -> Array:
	var overlay := Control.new()
	overlay.name = "Overlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.04, 0.65)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(dim)
	ui_root.add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size = Vector2(400, 0)
	panel.add_child(v)
	return [overlay, v]


func _fmt_time(t: float) -> String:
	return "%02d:%02d" % [int(t) / 60, int(t) % 60]


# =================================================================== menu
func show_menu() -> void:
	get_tree().paused = false
	state = "menu"
	_clear_world()
	_make_root()
	_add_bg(MENU_BG)
	AudioManager.play_music("menu")

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	center.add_child(v)

	var title := _label(Loc.t("game_title"), 52, Color(0.97, 0.83, 0.45), true)
	title.name = "MenuTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.02))
	title.add_theme_constant_override("outline_size", 10)
	v.add_child(title)
	var sub := _label(Loc.t("game_subtitle"), 20, Color(0.9, 0.87, 0.8))
	sub.name = "MenuSubtitle"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	v.add_child(_spacer(14))

	v.add_child(_button(Loc.t("play"), show_char_select, Vector2(360, 48)))
	if SaveManager.has_save():
		v.add_child(_button(Loc.t("continue"), _continue_game, Vector2(360, 48)))
	v.add_child(_button(Loc.t("achievements"), _show_achievements, Vector2(360, 48)))
	v.add_child(_button(Loc.t("ranking"), _show_ranking, Vector2(360, 48)))
	v.add_child(_button(Loc.t("options"), _show_settings.bind("menu"), Vector2(360, 48)))
	v.add_child(_button(Loc.t("credits"), _show_credits, Vector2(360, 48)))
	v.add_child(_button(Loc.t("quit"), _on_quit, Vector2(360, 48)))

	var ver := _label(Loc.t("version"), 13, Color(0.62, 0.6, 0.52))
	ver.name = "VersionLabel"
	ver.anchor_left = 1.0
	ver.anchor_top = 1.0
	ver.anchor_right = 1.0
	ver.anchor_bottom = 1.0
	ver.offset_left = -90.0
	ver.offset_top = -28.0
	ver.offset_right = -12.0
	ver.offset_bottom = -6.0
	ui_root.add_child(ver)


func _on_quit() -> void:
	get_tree().quit()


func _continue_game() -> void:
	var saved := SaveManager.load_game()
	if saved.is_empty():
		show_menu()
		return
	start_game(int(saved.get("character_id", 1)), saved)


# =================================================================== seleção de personagem
func show_char_select() -> void:
	get_tree().paused = false
	state = "menu"
	_make_root()
	_add_bg("")
	AudioManager.play_music("menu")

	var header := _label(Loc.t("choose_hero"), 34, Color(0.97, 0.83, 0.45), true)
	header.name = "HeroSelectTitle"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.anchor_left = 0.0
	header.anchor_right = 1.0
	header.offset_left = 16.0
	header.offset_top = 10.0
	header.offset_right = -16.0
	header.offset_bottom = 58.0
	ui_root.add_child(header)

	var main := HBoxContainer.new()
	main.anchor_left = 0.0
	main.anchor_top = 0.0
	main.anchor_right = 1.0
	main.anchor_bottom = 1.0
	main.offset_left = 14.0
	main.offset_top = 60.0
	main.offset_right = -14.0
	main.offset_bottom = -64.0
	main.add_theme_constant_override("separation", 10)
	ui_root.add_child(main)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	for c in GameData.all_characters():
		var b := Button.new()
		b.name = "Hero_%02d" % int(c.get("id", 1))
		var nome := str(c.get("nome", ""))
		var classe := str(c.get("classe", ""))
		b.text = "%s\n  %s" % [nome, classe]
		var cid := int(c.get("id", 1))
		var mini := _mini_tex(cid, 96)
		if mini != null:
			b.icon = mini
			# 56 px: em retrato a barra de scroll estreita a grelha e o nome longo da
			# classe ("Manipulador de Sombras") deixava de caber ao lado do icone.
			b.add_theme_constant_override("icon_max_width", 56)
		b.custom_minimum_size = Vector2(262, 82)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_font_size_override("font_size", 15)
		_style_button(b)
		b.pressed.connect(_on_char_selected.bind(cid))
		grid.add_child(b)

	var details_panel := PanelContainer.new()
	details_panel.name = "HeroDetailsPanel"
	details_panel.custom_minimum_size = Vector2(410, 0)
	details_panel.add_theme_stylebox_override("panel", _panel_style())
	main.add_child(details_panel)
	_details_box = VBoxContainer.new()
	_details_box.add_theme_constant_override("separation", 4)
	details_panel.add_child(_details_box)

	var back_btn := _button(Loc.t("back"), show_menu, Vector2(200, 44))
	back_btn.name = "BackButton"
	back_btn.anchor_left = 0.0
	back_btn.anchor_top = 1.0
	back_btn.anchor_right = 0.0
	back_btn.anchor_bottom = 1.0
	back_btn.offset_left = 16.0
	back_btn.offset_top = -60.0
	back_btn.offset_right = 216.0
	back_btn.offset_bottom = -16.0
	ui_root.add_child(back_btn)

	var start_btn := _button(Loc.t("start_adventure"), _on_start_adventure, Vector2(270, 44), 22)
	start_btn.name = "StartButton"
	start_btn.anchor_left = 1.0
	start_btn.anchor_top = 1.0
	start_btn.anchor_right = 1.0
	start_btn.anchor_bottom = 1.0
	start_btn.offset_left = -286.0
	start_btn.offset_top = -60.0
	start_btn.offset_right = -16.0
	start_btn.offset_bottom = -16.0
	ui_root.add_child(start_btn)

	_on_char_selected(selected_char_id)


func _on_start_adventure() -> void:
	start_game(selected_char_id)


func _on_char_selected(id: int) -> void:
	selected_char_id = id
	_refresh_details()


## Miniatura 2D do personagem no tamanho certo para cada interface (sem redimensionar em tempo real).
func _mini_path(cid: int, size: int = 96) -> String:
	if cid <= 0:
		return ""
	var p := "res://assets/characters/miniatures/ui/char_%02d_%d.png" % [cid, size]
	if ResourceLoader.exists(p):
		return p
	var legacy := "res://assets/ui/portraits/%02d.png" % cid
	if ResourceLoader.exists(legacy):
		return legacy
	return ""


func _mini_tex(cid: int, size: int = 96) -> Texture2D:
	var p := _mini_path(cid, size)
	return load(p) if p != "" else null


func _profile_card_tex(cid: int) -> Texture2D:
	var tex := GameData.profile_card_texture(cid)
	if tex != null:
		return tex
	return _mini_tex(cid, 96)


func _make_profile_card(cid: int, card_size: Vector2) -> TextureRect:
	## Foto de perfil (card) com a proporcao original preservada.
	var card := TextureRect.new()
	card.name = "ProfileCard_%02d" % cid
	card.texture = _profile_card_tex(cid) if cid > 0 else null
	card.custom_minimum_size = card_size
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return card


func _refresh_details() -> void:
	if _details_box == null or not is_instance_valid(_details_box):
		return
	for ch in _details_box.get_children():
		_details_box.remove_child(ch)
		ch.queue_free()
	var c := GameData.get_character(selected_char_id)
	if c.is_empty():
		return
	var nome := str(c.get("nome", ""))
	var classe := str(c.get("classe", ""))
	var cat := str(c.get("categoria", ""))

	var prof := _make_profile_card(int(c.get("id", 0)), Vector2(0, 168))
	prof.name = "HeroProfileCard"
	_details_box.add_child(prof)

	_details_box.add_child(_label(nome, 24, Color(0.97, 0.83, 0.45), true))
	_details_box.add_child(_label("%s  -  %s" % [classe, cat], 14, Color(0.88, 0.85, 0.78)))

	var st := GameData.stats_for_level(c, 1)
	_details_box.add_child(_label("%s %d   %s %d   %s %d" % [Loc.t("hp"), st["hp"], Loc.t("sp"), st["sp"], Loc.t("mp"), st["mp"]], 13, Color(0.86, 0.86, 0.8)))
	_details_box.add_child(_label("ATK %d  DEF %d  MAG %d  INT %d" % [st["atk"], st["def"], st["mag"], st["intel"]], 12, Color(0.86, 0.86, 0.8)))
	_details_box.add_child(_label("SOR %d  %s %.0f%%  %s %d" % [st["sor"], Loc.t("crit_short"), st["crit"], Loc.t("speed_short"), st["speed"]], 12, Color(0.86, 0.86, 0.8)))

	_details_box.add_child(_label(Loc.t("skills"), 17, Color(0.97, 0.83, 0.45), true))
	var skills_scroll := ScrollContainer.new()
	skills_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	skills_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_details_box.add_child(skills_scroll)
	var skills_v := VBoxContainer.new()
	skills_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skills_v.add_theme_constant_override("separation", 3)
	skills_scroll.add_child(skills_v)

	var cid := selected_char_id
	var habs: Array = c.get("habilidades", [])
	for i in range(habs.size()):
		var s: Dictionary = habs[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(34, 34)
		ic.texture = GameData.skill_icon_texture(cid, int(s.get("slot", i + 1)))
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(ic)
		var txt := "%s (%s)\n%s %d %s  |  %s" % [
			str(s.get("nome", "")), str(s.get("tipo", "")),
			"SP/MP", int(s.get("custo", 0)), str(s.get("custo_tipo", "SP")),
			Loc.t("unlock_at", [Combat.skill_unlock_level(s)]),
		]
		var lbl := _label(txt, 11, Color(0.9, 0.88, 0.82))
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size = Vector2(316, 0)
		row.add_child(lbl)
		skills_v.add_child(row)


# =================================================================== partida
func _clear_world() -> void:
	get_tree().paused = false
	if world != null and is_instance_valid(world):
		world.queue_free()
	world = null
	if hud_layer != null and is_instance_valid(hud_layer):
		hud_layer.queue_free()
	hud_layer = null
	hud = {}
	_toast_label = null
	_toast_t = 0.0
	_toast_text = ""
	_toast_queue.clear()
	_pause_panel = null
	_challenges_panel = null
	_challenges_back = "pause"
	_hall_panel = null
	_hall_team_label = null
	_hall_team_cards = null
	_hall_primary_btn = null
	_hall_team_btn = null
	_info_panel = null
	_inventory_panel = null
	_quests_panel = null
	_world_map_panel = null
	_settings_panel = null
	_dialogue_panel = null
	_tutorial_panel = null
	_over_panel = null
	_victory_panel = null
	_details_box = null


func start_game(char_id: int, saved: Dictionary = {}) -> void:
	get_tree().paused = false
	last_char_id = char_id
	state = "game"
	_clear_world()
	_make_root()
	world = World.new()
	add_child(world)
	world.toast_event.connect(_on_toast)
	world.player_died.connect(_on_player_died)
	world.victory.connect(_on_victory)
	world.setup(char_id, saved)
	_build_hud()
	if not bool(SaveManager.settings.get("seen_tutorial", false)):
		_show_tutorial()


func _build_hud() -> void:
	hud = {}
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 5
	hud_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = theme_res
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(root)
	var p := world.player
	var c := world.data

	# --- painel do jogador (topo esquerdo)
	var tl := PanelContainer.new()
	tl.name = "PlayerPanel"
	tl.add_theme_stylebox_override("panel", _panel_style())
	tl.position = Vector2(12, 12)
	tl.custom_minimum_size = Vector2(424, 0)
	root.add_child(tl)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	tl.add_child(hb)
	var avatar := TextureRect.new()
	avatar.name = "PlayerAvatar"
	avatar.custom_minimum_size = Vector2(76, 76)
	avatar.texture = _profile_card_tex(int(c.get("id", 0)))
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(avatar)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(col)
	col.add_child(_label(str(c.get("nome", "")), 18, Color(0.97, 0.83, 0.45), true))
	hud["sub_label"] = _label("", 13, Color(0.86, 0.83, 0.76))
	hud["sub_label"].name = "PlayerClassLabel"
	col.add_child(hud["sub_label"])
	var hp_bar := _make_bar(Color(0.6, 0.14, 0.14), 304.0, 22.0, 12)
	col.add_child(hp_bar["bg"])
	hud["hp"] = hp_bar
	var sp_bar := _make_bar(Color(0.48, 0.36, 0.08), 304.0, 20.0, 11)
	col.add_child(sp_bar["bg"])
	hud["sp"] = sp_bar
	var mp_bar := _make_bar(Color(0.16, 0.3, 0.58), 304.0, 20.0, 11)
	col.add_child(mp_bar["bg"])
	hud["mp"] = mp_bar
	var xp_bar := _make_bar(Color(0.34, 0.2, 0.56), 304.0, 18.0, 11)
	col.add_child(xp_bar["bg"])
	hud["xp"] = xp_bar

	# --- painel de informações (topo direito)
	var tr := PanelContainer.new()
	tr.name = "InfoPanel"
	tr.add_theme_stylebox_override("panel", _panel_style())
	tr.anchor_left = 1.0
	tr.anchor_top = 0.0
	tr.anchor_right = 1.0
	tr.anchor_bottom = 0.0
	tr.offset_left = -286.0
	tr.offset_top = 12.0
	tr.offset_right = -12.0
	tr.offset_bottom = 136.0
	root.add_child(tr)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 4)
	tr.add_child(tv)
	tv.add_child(_label(Loc.t("gold") + ": 0", 16, Color(0.97, 0.83, 0.45)))
	hud["gold_label"] = tv.get_child(tv.get_child_count() - 1)
	hud["gold_label"].name = "GoldLabel"
	hud["obj_label"] = _label("", 12, Color(0.86, 0.83, 0.76))
	hud["obj_label"].name = "ObjectivesLabel"
	hud["obj_label"].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud["obj_label"].custom_minimum_size = Vector2(236, 0)
	tv.add_child(hud["obj_label"])

	var pause_btn := _button("II", _pause_game, Vector2(52, 48), 18)
	pause_btn.name = "PauseButton"
	pause_btn.anchor_left = 1.0
	pause_btn.anchor_top = 0.0
	pause_btn.anchor_right = 1.0
	pause_btn.anchor_bottom = 0.0
	pause_btn.offset_left = -350.0
	pause_btn.offset_top = 12.0
	pause_btn.offset_right = -298.0
	pause_btn.offset_bottom = 60.0
	root.add_child(pause_btn)

	# --- barra de habilidades (base, centro)
	var bar_holder := HBoxContainer.new()
	bar_holder.name = "SkillBar"
	bar_holder.anchor_left = 0.5
	bar_holder.anchor_top = 1.0
	bar_holder.anchor_right = 0.5
	bar_holder.anchor_bottom = 1.0
	bar_holder.offset_left = -276.0
	bar_holder.offset_top = -96.0
	bar_holder.offset_right = 276.0
	bar_holder.offset_bottom = -14.0
	bar_holder.alignment = BoxContainer.ALIGNMENT_CENTER
	bar_holder.add_theme_constant_override("separation", 6)
	root.add_child(bar_holder)
	hud["slots"] = []
	for i in range(8):
		var slot := _make_skill_slot(i, c)
		bar_holder.add_child(slot["root"])
		hud["slots"].append(slot)

	# --- botões de toque (canto inferior direito)
	var attack_btn := _button(Loc.t("attack"), _do_attack, Vector2(146, 112), 22)
	attack_btn.name = "AttackButton"
	attack_btn.anchor_left = 1.0
	attack_btn.anchor_top = 1.0
	attack_btn.anchor_right = 1.0
	attack_btn.anchor_bottom = 1.0
	attack_btn.offset_left = -176.0
	attack_btn.offset_top = -164.0
	attack_btn.offset_right = -30.0
	attack_btn.offset_bottom = -40.0
	root.add_child(attack_btn)

	var potion_btn := _button(Loc.t("potion") + " x3", _do_potion, Vector2(170, 46), 16)
	potion_btn.name = "PotionButton"
	potion_btn.anchor_left = 1.0
	potion_btn.anchor_top = 1.0
	potion_btn.anchor_right = 1.0
	potion_btn.anchor_bottom = 1.0
	potion_btn.offset_left = -206.0
	potion_btn.offset_top = -224.0
	potion_btn.offset_right = -30.0
	potion_btn.offset_bottom = -176.0
	root.add_child(potion_btn)
	hud["potion_btn"] = potion_btn

	var use_btn := _button("[E]", _do_interact, Vector2(170, 46), 15)
	use_btn.name = "UseButton"
	use_btn.anchor_left = 1.0
	use_btn.anchor_top = 1.0
	use_btn.anchor_right = 1.0
	use_btn.anchor_bottom = 1.0
	use_btn.offset_left = -206.0
	use_btn.offset_top = -284.0
	use_btn.offset_right = -30.0
	use_btn.offset_bottom = -236.0
	root.add_child(use_btn)
	hud["use_btn"] = use_btn

	# --- joystick virtual
	var joy := VirtualJoystick.new()
	joy.name = "Joystick"
	joy.anchor_left = 0.0
	joy.anchor_top = 1.0
	joy.anchor_right = 0.0
	joy.anchor_bottom = 1.0
	joy.offset_left = 20.0
	joy.offset_top = -214.0
	joy.offset_right = 204.0
	joy.offset_bottom = -30.0
	root.add_child(joy)
	joy.moved.connect(_on_joystick_moved)
	hud["joy"] = joy

	# --- aviso flutuante (toast)
	_toast_label = Label.new()
	_toast_label.name = "ToastLabel"
	_toast_label.anchor_left = 0.0
	_toast_label.anchor_right = 1.0
	_toast_label.anchor_top = 0.0
	_toast_label.offset_left = 16.0
	_toast_label.offset_top = 96.0
	_toast_label.offset_right = -16.0
	_toast_label.offset_bottom = 132.0
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 20)
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
	_toast_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
	_toast_label.add_theme_constant_override("outline_size", 6)
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.modulate.a = 0.0
	root.add_child(_toast_label)

	_update_hud()


func _make_bar(color: Color, width: float = 220.0, height: float = 16.0, font_size: int = 12) -> Dictionary:
	var bg := ColorRect.new()
	bg.name = "Bar"
	bg.color = Color(0.03, 0.03, 0.05, 0.92)
	bg.custom_minimum_size = Vector2(width, height)
	var fill := ColorRect.new()
	fill.color = color
	fill.position = Vector2(2.0, 2.0)
	fill.size = Vector2(width - 4.0, height - 4.0)
	bg.add_child(fill)
	var lbl := Label.new()
	lbl.name = "BarLabel"
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.offset_left = 6.0
	lbl.offset_right = -6.0
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.clip_text = true
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	bg.add_child(lbl)
	return {"bg": bg, "fill": fill, "label": lbl, "w": width - 4.0}


func _set_bar(bar: Dictionary, value: float, max_value: float, text: String) -> void:
	var ratio := 0.0
	if max_value > 0.0:
		ratio = clampf(value / max_value, 0.0, 1.0)
	bar["fill"].size.x = float(bar["w"]) * ratio
	bar["label"].text = text


func _make_skill_slot(i: int, c: Dictionary) -> Dictionary:
	var root := Control.new()
	root.name = "SkillSlot_%d" % (i + 1)
	root.custom_minimum_size = Vector2(64, 76)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var btn := Button.new()
	btn.name = "SkillButton"
	btn.focus_mode = Control.FOCUS_NONE
	btn.position = Vector2(0.0, 0.0)
	btn.size = Vector2(64.0, 60.0)
	btn.custom_minimum_size = Vector2(64.0, 60.0)
	btn.expand_icon = true
	var skill: Dictionary = {}
	if i < world.player.skills.size():
		skill = world.player.skills[i]
	btn.icon = GameData.skill_icon_texture(int(c.get("id", 1)), int(skill.get("slot", i + 1)))
	btn.tooltip_text = "%s (%s)" % [str(skill.get("nome", "")), str(skill.get("tipo", ""))]
	_style_button(btn)
	btn.pressed.connect(_on_skill_clicked.bind(i))
	root.add_child(btn)
	var hotkey := Label.new()
	hotkey.name = "Hotkey"
	hotkey.text = str(i + 1)
	hotkey.position = Vector2(4.0, 1.0)
	hotkey.add_theme_font_size_override("font_size", 12)
	hotkey.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7))
	hotkey.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
	hotkey.add_theme_constant_override("outline_size", 4)
	hotkey.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hotkey)
	var cd := Label.new()
	cd.name = "CooldownLabel"
	cd.position = Vector2(0.0, 14.0)
	cd.size = Vector2(64.0, 32.0)
	cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cd.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cd.add_theme_font_size_override("font_size", 18)
	cd.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	cd.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
	cd.add_theme_constant_override("outline_size", 5)
	cd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cd)
	var lock := Label.new()
	lock.name = "LockLabel"
	lock.position = Vector2(0.0, 58.0)
	lock.size = Vector2(64.0, 16.0)
	lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock.add_theme_font_size_override("font_size", 11)
	lock.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	lock.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
	lock.add_theme_constant_override("outline_size", 3)
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(lock)
	return {"root": root, "btn": btn, "hotkey": hotkey, "cd": cd, "lock": lock}


func _on_joystick_moved(v: Vector2) -> void:
	if world != null and is_instance_valid(world) and world.player != null:
		world.player.touch_move = v


func _on_skill_clicked(i: int) -> void:
	if state == "game" and world != null and is_instance_valid(world) and world.player != null:
		world.player.cast_skill(i)


func _do_attack() -> void:
	if state == "game" and world != null and is_instance_valid(world) and world.player != null and not world.player.dead:
		world.player.basic_attack()


func _do_skill(i: int) -> void:
	_on_skill_clicked(i)


func _do_potion() -> void:
	if state == "game" and world != null and is_instance_valid(world) and world.player != null and not world.player.dead:
		world.player.use_potion()


func _do_interact() -> void:
	if world == null or not is_instance_valid(world) or world.player == null or world.player.dead:
		return
	var target := world.interact()
	var target_type := str(target.get("type", ""))
	if target_type == "npc":
		_open_npc_dialogue(str(target.get("kind", "")))
	elif target_type == "structure":
		_open_hub_screen(str(target.get("id", "")))


func _open_hub_screen(structure_id: String) -> void:
	## Abre a tela correspondente a uma estrutura da praça central.
	if world == null or not is_instance_valid(world):
		return
	match structure_id:
		"tower":
			_show_challenges("tower", "map")
		"arena":
			_show_challenges("arena", "map")
		"portal":
			_show_challenges("dungeons", "map")
		"postgame":
			_show_challenges("postgame", "map")
		"heroes":
			_show_hall("heroes")
		"team":
			_show_hall("team")
		"market":
			_open_npc_dialogue("merchant")
		"achievements":
			_show_hub_info("achievements")
		"ranking":
			_show_hub_info("ranking")
		"credits":
			_show_hub_info("credits")
		"options":
			get_tree().paused = true
			_show_settings("map")


func _process(delta: float) -> void:
	# toast
	if _toast_label != null and is_instance_valid(_toast_label):
		# Avisos ficam escondidos enquanto um painel modal (pausa, opcoes, saloes etc.) esta aberto.
		if get_tree().paused:
			_toast_label.visible = false
		else:
			_toast_label.visible = true
			if _toast_t > 0.0:
				_toast_t -= delta
				_toast_label.modulate.a = clampf(_toast_t / 0.4, 0.0, 1.0)
				if _toast_t <= 0.0:
					_toast_label.modulate.a = 0.0
			if _toast_t <= 0.0 and not _toast_queue.is_empty():
				var txt: String = str(_toast_queue.pop_front())
				_toast_label.text = txt
				_toast_t = 2.4
				_toast_label.modulate.a = 1.0
	if state == "game" and world != null and is_instance_valid(world) and world.player != null:
		_update_hud()


func _on_toast(text: String) -> void:
	_toast_queue.append(text)
	if _toast_queue.size() > 5:
		_toast_queue.pop_front()


func _update_hud() -> void:
	if hud.is_empty() or world == null or not is_instance_valid(world) or world.player == null:
		return
	var p := world.player
	if hud.has("hp"):
		_set_bar(hud["hp"], p.hp, float(p.max_hp), "%s %d / %d" % [Loc.t("hp"), int(p.hp), p.max_hp])
		_set_bar(hud["sp"], p.sp, float(p.max_sp), "%s %d / %d" % [Loc.t("sp"), int(p.sp), p.max_sp])
		_set_bar(hud["mp"], p.mp, float(p.max_mp), "%s %d / %d" % [Loc.t("mp"), int(p.mp), p.max_mp])
		var next_xp := Combat.xp_to_next(p.level)
		_set_bar(hud["xp"], float(p.xp), float(next_xp), "%s %d / %d" % [Loc.t("xp"), p.xp, next_xp])
	if hud.has("sub_label"):
		hud["sub_label"].text = "%s  |  %s %d" % [str(world.data.get("classe", "")), Loc.t("level"), p.level]
	if hud.has("gold_label"):
		hud["gold_label"].text = "%s: %d" % [Loc.t("gold"), p.gold]
	if hud.has("obj_label"):
		var lines: Array = []
		lines.append(Loc.t("objectives") + ":")
		if world.active_region > 0:
			lines.append("- " + Loc.t("region_%d" % world.active_region))
			if world.active_region < World.REGION_TOTAL:
				var rk := mini(int(world.region_kills.get(world.active_region, 0)), World.REGION_KILLS_TO_UNLOCK)
				lines.append("- " + Loc.t("wm_goal", [rk, World.REGION_KILLS_TO_UNLOCK]))
		if world.active_dungeon >= 0:
			lines.append("- " + Loc.t("objective_dungeon", [world.active_dungeon + 1]))
		elif world.active_tower >= 1:
			if world.tower_infinite:
				lines.append("- " + Loc.t("objective_infinite", [world.active_tower, world.tower_infinite_best]))
			else:
				lines.append("- " + Loc.t("objective_tower", [world.active_tower, World.TOWER_TOTAL]))
		elif world.current_arena_wave > 0:
			lines.append("- " + Loc.t("objective_arena", [world.current_arena_wave, World.ARENA_WAVE_TOTAL]))
		elif world.active_mode == "survival":
			lines.append("- " + Loc.t("objective_survival", [world.survival_wave, world.survival_best]))
		elif world.active_mode == "challenge":
			lines.append("- " + Loc.t("objective_challenge"))
		if world.quest_state == 0:
			lines.append("- " + Loc.t("elder_name"))
		elif world.quest_state == 1 and not world.can_complete_quest():
			lines.append("- " + Loc.t("quest_active", [world.quest_kills, World.QUEST_TARGET]))
		elif world.quest_state == 1:
			lines.append("- " + Loc.t("elder_name"))
		else:
			lines.append("- " + Loc.t("boss_hp"))
		var active_q: Array = world.active_quest_ids()
		if not active_q.is_empty():
			var qid := str(active_q[0])
			var qt := int(QuestDB.get_quest(qid).get("target", 1))
			lines.append("- %s (%d/%d)" % [QuestDB.title(qid, Loc.lang), world.quest_progress(qid), qt])
		lines.append("- %s: %d / %d" % [Loc.t("shrines"), world.shrines_found, World.SHRINE_TOTAL])
		lines.append("- %s: %d" % [Loc.t("kills"), world.kills])
		hud["obj_label"].text = "\n".join(lines)
	if hud.has("slots"):
		for i in range(hud["slots"].size()):
			var slot: Dictionary = hud["slots"][i]
			var unlocked: bool = p.is_unlocked(i)
			slot["btn"].modulate = Color(1.0, 1.0, 1.0, 1.0) if unlocked else Color(0.35, 0.35, 0.42, 1.0)
			slot["cd"].text = ("%.1f" % p.cooldowns[i]) if p.cooldowns[i] > 0.05 else ""
			slot["lock"].text = "" if unlocked else "Nv %d" % Combat.skill_unlock_level(p.skills[i])
	if hud.has("potion_btn"):
		hud["potion_btn"].text = "%s x%d" % [Loc.t("potion"), p.potions]
	if hud.has("use_btn"):
		var target := world.nearest_interaction()
		if target.is_empty():
			hud["use_btn"].text = "[E]"
		elif target.has("label"):
			hud["use_btn"].text = "[E] %s" % str(target["label"])
		else:
			hud["use_btn"].text = "[E]"


# =================================================================== entrada
## Aceita teclado e gamepad pelos nomes de ação (ver scripts/autoload/input_setup.gd):
## ataque (Espaço/A), interagir (E/B), poção (Q/Y), habilidades 1-8 (teclas 1-8 ou
## X/LB/RB/LT/RT/L3/R3/Back) e pausa (Esc/Start). O botão B também fecha
## diálogos, tutorial, opções e pausa, como o Esc.
func _collect_focusable(root: Node, out: Array) -> void:
	if root == null or not is_instance_valid(root):
		return
	if root is Control and root.visible and root.focus_mode != Control.FOCUS_NONE:
		out.append(root)
	for child in root.get_children():
		_collect_focusable(child, out)


func _focus_first_control() -> void:
	if ui_root == null or not is_instance_valid(ui_root):
		return
	var focusables: Array = []
	_collect_focusable(ui_root, focusables)
	for c in focusables:
		if c is Control and c.is_visible_in_tree():
			(c as Control).grab_focus()
			return


func _navigate_focus(dir: Vector2) -> void:
	if ui_root == null or not is_instance_valid(ui_root):
		return
	var owner: Control = get_viewport().gui_get_focus_owner()
	var focusables: Array = []
	_collect_focusable(ui_root, focusables)
	if focusables.is_empty():
		return
	if owner == null:
		_focus_first_control()
		return
	var best: Control = null
	var best_score: float = INF
	var origin := owner.get_global_rect().get_center()
	for c in focusables:
		if c == owner or not (c is Control):
			continue
		var cc := c as Control
		if not cc.is_visible_in_tree():
			continue
		var target := cc.get_global_rect().get_center()
		var delta := target - origin
		if delta.dot(dir) <= 8.0:
			continue
		var score: float = delta.length() + abs(delta.cross(dir)) * 0.35
		if score < best_score:
			best_score = score
			best = cc
	if best != null:
		best.grab_focus()


func _handle_menu_navigation(event: InputEvent) -> bool:
	if _rebinding_action != "":
		return false
	var owner: Control = get_viewport().gui_get_focus_owner()
	if owner == null and (event.is_action_pressed("move_up") or event.is_action_pressed("move_down") or event.is_action_pressed("move_left") or event.is_action_pressed("move_right") or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_accept")):
		_focus_first_control()
		owner = get_viewport().gui_get_focus_owner()
	var nav_dir := Vector2.ZERO
	if event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
		nav_dir = Vector2.UP
	elif event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
		nav_dir = Vector2.DOWN
	elif event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		nav_dir = Vector2.LEFT
	elif event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		nav_dir = Vector2.RIGHT
	if nav_dir != Vector2.ZERO:
		if owner is HSlider and nav_dir.x != 0.0:
			var sld := owner as HSlider
			sld.value = clamp(sld.value + (sld.step if nav_dir.x > 0.0 else -sld.step), sld.min_value, sld.max_value)
			return true
		_navigate_focus(nav_dir)
		return true
	if event.is_action_pressed("ui_accept"):
		if owner is BaseButton:
			(owner as BaseButton).emit_signal("pressed")
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	var is_key: bool = event is InputEventKey and event.pressed and not event.echo
	var is_pad: bool = event is InputEventJoypadButton and event.pressed
	if not is_key and not is_pad:
		return
	# captura de tecla para remapeamento de controles
	if _rebinding_action != "":
		if is_key:
			var keycode := (event as InputEventKey).physical_keycode
			if keycode == 0:
				keycode = (event as InputEventKey).keycode
			if keycode == KEY_ESCAPE:
				var old_action := _rebinding_action
				_rebinding_action = ""
				if _rebind_buttons.has(old_action):
					(_rebind_buttons[old_action] as Button).text = GameInput.get_binding_text(old_action)
			else:
				GameInput.rebind_action(_rebinding_action, keycode)
				SaveManager.settings["bindings"][_rebinding_action] = [keycode]
				SaveManager.save_settings()
				if _rebind_buttons.has(_rebinding_action):
					(_rebind_buttons[_rebinding_action] as Button).text = GameInput.get_binding_text(_rebinding_action)
				_rebinding_action = ""
		return
	if state != "game":
		_handle_menu_navigation(event)
		if state == "menu_sub" and (event.is_action_pressed("pause") or (is_pad and event.is_action_pressed("interact"))):
			show_menu()
		return
	if event.is_action_pressed("pause"):
		if _dialogue_panel != null and is_instance_valid(_dialogue_panel):
			_close_dialogue()
		elif _tutorial_panel != null and is_instance_valid(_tutorial_panel):
			_close_tutorial()
		elif _hall_panel != null and is_instance_valid(_hall_panel):
			_close_hall()
		elif _info_panel != null and is_instance_valid(_info_panel):
			_close_info_panel()
		elif _settings_panel != null and is_instance_valid(_settings_panel):
			_close_settings()
		elif _challenges_panel != null and is_instance_valid(_challenges_panel):
			_back_from_challenges()
		elif _inventory_panel != null and is_instance_valid(_inventory_panel):
			_back_from_sub_panel()
		elif _quests_panel != null and is_instance_valid(_quests_panel):
			_back_from_sub_panel()
		elif _world_map_panel != null and is_instance_valid(_world_map_panel):
			_back_from_sub_panel()
		elif get_tree().paused:
			_resume_game()
		else:
			_pause_game()
		return
	if is_pad and event.is_action_pressed("interact"):
		# B fecha os painéis sobrepostos (diálogo, tutorial, opções) e retoma a pausa;
		# sem painel aberto, segue como interagir (conversar, abrir baús).
		if _dialogue_panel != null and is_instance_valid(_dialogue_panel):
			_close_dialogue()
			return
		if _tutorial_panel != null and is_instance_valid(_tutorial_panel):
			_close_tutorial()
			return
		if _hall_panel != null and is_instance_valid(_hall_panel):
			_close_hall()
			return
		if _info_panel != null and is_instance_valid(_info_panel):
			_close_info_panel()
			return
		if _settings_panel != null and is_instance_valid(_settings_panel):
			_close_settings()
			return
		if _challenges_panel != null and is_instance_valid(_challenges_panel):
			_back_from_challenges()
			return
		if _inventory_panel != null and is_instance_valid(_inventory_panel):
			_back_from_sub_panel()
			return
		if _quests_panel != null and is_instance_valid(_quests_panel):
			_back_from_sub_panel()
			return
		if _world_map_panel != null and is_instance_valid(_world_map_panel):
			_back_from_sub_panel()
			return
		if _pause_panel != null and is_instance_valid(_pause_panel):
			_resume_game()
			return
	if get_tree().paused:
		return
	if event.is_action_pressed("attack"):
		_do_attack()
	elif event.is_action_pressed("interact"):
		_do_interact()
	elif event.is_action_pressed("potion"):
		_do_potion()
	else:
		for i in range(8):
			if event.is_action_pressed("skill_%d" % (i + 1)):
				_do_skill(i)
				break


# =================================================================== diálogo
func _open_npc_dialogue(kind: String) -> void:
	_close_dialogue()
	if world == null or not is_instance_valid(world):
		return
	get_tree().paused = true
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	panel.anchor_left = 0.5
	panel.anchor_top = 1.0
	panel.anchor_right = 0.5
	panel.anchor_bottom = 1.0
	panel.offset_left = -420.0
	panel.offset_top = -270.0
	panel.offset_right = 420.0
	panel.offset_bottom = -100.0
	ui_root.add_child(panel)
	_dialogue_panel = panel
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var title_text := Loc.t("elder_name") if kind == "elder" else Loc.t("merchant_name")
	v.add_child(_label(title_text, 24, Color(0.97, 0.83, 0.45), true))

	var body_text := ""
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	if kind == "elder":
		if world.quest_state == 0:
			body_text = Loc.t("elder_intro")
			buttons.add_child(_button(Loc.t("accept_quest"), _on_accept_quest.bind(kind), Vector2(190, 40), 16))
		elif world.quest_state == 1 and world.can_complete_quest():
			body_text = Loc.t("elder_ready")
			buttons.add_child(_button(Loc.t("receive_reward"), _on_receive_reward.bind(kind), Vector2(200, 40), 16))
		elif world.quest_state == 1:
			body_text = Loc.t("elder_progress", [world.quest_kills, World.QUEST_TARGET])
		else:
			body_text = Loc.t("elder_done")
	elif kind == "merchant":
		body_text = Loc.t("merchant_intro")
		buttons.add_child(_button(Loc.t("buy_potion"), _on_buy.bind(kind, "potion"), Vector2(200, 40), 14))
		buttons.add_child(_button(Loc.t("buy_atk"), _on_buy.bind(kind, "atk"), Vector2(230, 40), 14))
		buttons.add_child(_button(Loc.t("buy_def"), _on_buy.bind(kind, "def"), Vector2(240, 40), 14))

	var body := _label(body_text, 16, Color(0.92, 0.89, 0.82))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(780, 0)
	v.add_child(body)
	var info := _label("%s: %d   |   %s: %d" % [Loc.t("gold"), world.player.gold, Loc.t("potion"), world.player.potions], 14, Color(0.97, 0.83, 0.45))
	v.add_child(info)
	v.add_child(buttons)
	buttons.add_child(_button(Loc.t("close"), _close_dialogue, Vector2(110, 40), 16))


func _on_accept_quest(kind: String) -> void:
	if world != null and is_instance_valid(world):
		world.accept_quest()
	_open_npc_dialogue(kind)


func _on_receive_reward(kind: String) -> void:
	if world != null and is_instance_valid(world):
		world.complete_quest()
	_open_npc_dialogue(kind)


func _on_buy(kind: String, item: String) -> void:
	if world != null and is_instance_valid(world):
		world.buy_item(item)
	_open_npc_dialogue(kind)


func _close_dialogue() -> void:
	if _dialogue_panel != null and is_instance_valid(_dialogue_panel):
		_dialogue_panel.queue_free()
	_dialogue_panel = null
	if state == "game" and _tutorial_panel == null and _pause_panel == null and _settings_panel == null:
		get_tree().paused = false


# =================================================================== tutorial
func _show_tutorial() -> void:
	get_tree().paused = true
	var res := _make_overlay_panel()
	var overlay: Control = res[0]
	var v: VBoxContainer = res[1]
	_tutorial_panel = overlay
	var t := _label(Loc.t("tutorial_title"), 30, Color(0.97, 0.83, 0.45), true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var body := _label(Loc.t("tutorial_body"), 16, Color(0.92, 0.89, 0.82))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(620, 0)
	v.add_child(body)
	var b := _button(Loc.t("tutorial_start"), _close_tutorial, Vector2(300, 46), 20)
	v.add_child(b)


func _close_tutorial() -> void:
	if _tutorial_panel != null and is_instance_valid(_tutorial_panel):
		_tutorial_panel.queue_free()
	_tutorial_panel = null
	SaveManager.settings["seen_tutorial"] = true
	SaveManager.save_settings()
	if state == "game" and _dialogue_panel == null and _pause_panel == null and _settings_panel == null:
		get_tree().paused = false


# =================================================================== pausa
func _pause_game() -> void:
	if state != "game" or get_tree().paused:
		return
	get_tree().paused = true
	_open_pause_panel()


func _open_pause_panel() -> void:
	if _pause_panel != null and is_instance_valid(_pause_panel):
		_pause_panel.queue_free()
		_pause_panel = null
	var res := _make_overlay_panel()
	var overlay: Control = res[0]
	var v: VBoxContainer = res[1]
	_pause_panel = overlay
	var t := _label(Loc.t("pause"), 32, Color(0.97, 0.83, 0.45), true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(_button(Loc.t("resume"), _resume_game, Vector2(340, 44)))
	if world != null and is_instance_valid(world) and world.active_mode != "none":
		var exit_btn := _button(Loc.t("exit_challenge"), _exit_active_challenge, Vector2(340, 44))
		exit_btn.name = "ExitChallengeButton"
		v.add_child(exit_btn)
	v.add_child(_button(Loc.t("challenges"), _show_challenges, Vector2(340, 44)))
	var inv_btn := _button(Loc.t("inventory"), _show_inventory, Vector2(340, 44))
	inv_btn.name = "InventoryButton"
	v.add_child(inv_btn)
	var quest_btn := _button(Loc.t("quests"), _show_quests, Vector2(340, 44))
	quest_btn.name = "QuestsButton"
	v.add_child(quest_btn)
	var map_btn := _button(Loc.t("world_map"), _show_world_map, Vector2(340, 44))
	map_btn.name = "WorldMapButton"
	v.add_child(map_btn)
	v.add_child(_button(Loc.t("options"), _show_settings.bind("pause"), Vector2(340, 44)))
	v.add_child(_button(Loc.t("save"), _on_save_pressed, Vector2(340, 44)))
	v.add_child(_button(Loc.t("save_exit"), _on_save_exit_pressed, Vector2(340, 44)))
	v.add_child(_button(Loc.t("main_menu"), _on_quit_to_menu, Vector2(340, 44)))


func _show_challenges(section: String = "all", back: String = "pause") -> void:
	## section: "all" (menu de pausa), "dungeons", "tower", "arena" ou "postgame".
	## back: "pause" (volta ao menu de pausa) ou "map" (estrutura da praça).
	if world == null or not is_instance_valid(world):
		return
	_challenges_back = back
	get_tree().paused = true
	if _pause_panel != null and is_instance_valid(_pause_panel):
		_pause_panel.queue_free()
		_pause_panel = null
	if _challenges_panel != null and is_instance_valid(_challenges_panel):
		_challenges_panel.queue_free()
		_challenges_panel = null
	var res := _make_overlay_panel()
	var overlay: Control = res[0]
	var v: VBoxContainer = res[1]
	_challenges_panel = overlay
	var focused := section != "all"
	if focused:
		v.custom_minimum_size = Vector2(432, 0)
	var title_key := "challenges_title"
	match section:
		"tower": title_key = "hub_tower_name"
		"arena": title_key = "hub_arena_name"
		"dungeons": title_key = "hub_portal_name"
		"postgame": title_key = "hub_postgame_name"
	var title := _label(Loc.t(title_key), 30, Color(0.97, 0.83, 0.45), true)
	title.name = "ChallengesTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	# ---------------------------------------------------------- dungeons
	if section == "all" or section == "dungeons":
		if section == "all":
			v.add_child(_label(Loc.t("dungeons"), 18, Color(0.95, 0.8, 0.45)))
		else:
			var d_intro := _label(Loc.t("dungeon_screen_intro"), 14, Color(0.9, 0.87, 0.8))
			d_intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d_intro.custom_minimum_size = Vector2(420, 0)
			v.add_child(d_intro)
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(420, 292) if focused else Vector2(360, 92)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		v.add_child(scroll)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 6)
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(grid)
		var d_w := 208.0 if focused else 172.0
		for i in range(World.DUNGEON_TOTAL):
			var unlocked := world.is_dungeon_unlocked(i)
			var b := _button(Loc.t("dungeon_n", [i + 1]), _enter_dungeon_from_menu.bind(i), Vector2(d_w, 46), 15)
			b.name = "Dungeon_%d" % (i + 1)
			b.disabled = not unlocked
			if not unlocked:
				b.modulate = Color(0.55, 0.55, 0.6, 0.8)
				b.tooltip_text = Loc.t("dungeon_locked")
			grid.add_child(b)

	# ---------------------------------------------------------- torre
	if section == "all" or section == "tower":
		if section == "tower":
			var t_intro := _label(Loc.t("tower_screen_intro"), 14, Color(0.9, 0.87, 0.8))
			t_intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			t_intro.custom_minimum_size = Vector2(420, 0)
			v.add_child(t_intro)
		var tower_lvl := _tower_progress()
		var tower_row := HBoxContainer.new()
		tower_row.add_theme_constant_override("separation", 8)
		var tower_text := Loc.t("tower_current", [tower_lvl, World.TOWER_TOTAL]) if section == "tower" else "%s — %s" % [Loc.t("tower"), Loc.t("tower_floor", [tower_lvl, World.TOWER_TOTAL])]
		var tower_lbl := _label(tower_text, 17, Color(0.93, 0.9, 0.83))
		tower_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tower_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tower_row.add_child(tower_lbl)
		var tower_enter := _button(Loc.t("enter"), _enter_tower_from_menu, Vector2(110, 38), 16)
		tower_enter.name = "TowerEnterButton"
		tower_row.add_child(tower_enter)
		v.add_child(tower_row)
		if section == "tower":
			var inf_row := HBoxContainer.new()
			inf_row.add_theme_constant_override("separation", 8)
			var inf_lbl := _label(Loc.t("tower_infinite_best", [world.tower_infinite_best]), 15, Color(0.93, 9.0 / 10.0, 0.83))
			inf_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			inf_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			inf_row.add_child(inf_lbl)
			var inf_btn := _button(Loc.t("enter"), _enter_infinite_tower_from_menu, Vector2(110, 38), 16)
			inf_btn.name = "InfiniteTowerButton"
			inf_btn.disabled = not world.is_infinite_tower_unlocked()
			if inf_btn.disabled:
				inf_btn.tooltip_text = Loc.t("tower_infinite_locked")
			inf_row.add_child(inf_btn)
			v.add_child(inf_row)
			var tscroll := ScrollContainer.new()
			tscroll.custom_minimum_size = Vector2(420, 244)
			tscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			v.add_child(tscroll)
			var tgrid := GridContainer.new()
			tgrid.columns = 3
			tgrid.add_theme_constant_override("h_separation", 6)
			tgrid.add_theme_constant_override("v_separation", 5)
			tgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tscroll.add_child(tgrid)
			for i in range(1, World.TOWER_TOTAL + 1):
				var unlocked_t := world.is_tower_level_unlocked(i)
				var tb := _button(Loc.t("tower_floor", [i, World.TOWER_TOTAL]), _enter_tower_floor_from_menu.bind(i), Vector2(132, 40), 12)
				tb.name = "TowerFloor_%d" % i
				tb.disabled = not unlocked_t
				if not unlocked_t:
					tb.modulate = Color(0.55, 0.55, 0.6, 0.8)
					tb.tooltip_text = Loc.t("floor_locked")
				elif i == tower_lvl:
					tb.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
				tgrid.add_child(tb)

	# ---------------------------------------------------------- arena
	if section == "all" or section == "arena":
		if section == "arena":
			var a_intro := _label(Loc.t("arena_screen_intro"), 14, Color(0.9, 0.87, 0.8))
			a_intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			a_intro.custom_minimum_size = Vector2(420, 0)
			v.add_child(a_intro)
			var wave_preview := _arena_progress()
			var active_id := 0
			if world != null and world.player != null:
				active_id = int(world.player.data.get("id", 0))
			var rival_id := _arena_rival_id(wave_preview)
			var active_name := str(GameData.get_character(active_id).get("nome", ""))
			var rival_name := str(GameData.get_character(rival_id).get("nome", ""))
			var duel := HBoxContainer.new()
			duel.name = "ArenaDuelRow"
			duel.alignment = BoxContainer.ALIGNMENT_CENTER
			duel.add_theme_constant_override("separation", 16)
			var lcol := VBoxContainer.new()
			lcol.add_theme_constant_override("separation", 2)
			var lcap := _label(Loc.t("arena_challenger"), 13, Color(0.95, 0.8, 0.45))
			lcap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lcol.add_child(lcap)
			var lcard := _make_profile_card(active_id, Vector2(64, 86))
			lcard.name = "ArenaChallengerCard"
			lcol.add_child(lcard)
			var lname := _label(active_name, 11, Color(0.92, 0.9, 0.84))
			lname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lname.custom_minimum_size = Vector2(112, 0)
			lname.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lcol.add_child(lname)
			duel.add_child(lcol)
			var vs := _label(Loc.t("arena_vs"), 22, Color(0.97, 0.83, 0.45), true)
			vs.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			duel.add_child(vs)
			var rcol := VBoxContainer.new()
			rcol.add_theme_constant_override("separation", 2)
			var rcap := _label(Loc.t("arena_opponent", [wave_preview]), 13, Color(0.95, 0.8, 0.45))
			rcap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			rcol.add_child(rcap)
			var rcard := _make_profile_card(rival_id, Vector2(64, 86))
			rcard.name = "ArenaOpponentCard"
			rcol.add_child(rcard)
			var rname := _label(rival_name, 11, Color(0.92, 0.9, 0.84))
			rname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			rname.custom_minimum_size = Vector2(112, 0)
			rname.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rcol.add_child(rname)
			duel.add_child(rcol)
			v.add_child(duel)
			var duel_txt := Loc.t("arena_next_challenger", [rival_name])
			if wave_preview > 1:
				duel_txt = Loc.t("arena_winner", [wave_preview - 1, active_name]) + "  |  " + duel_txt
			var duel_info := _label(duel_txt, 13, Color(0.88, 0.85, 0.78))
			duel_info.name = "ArenaDuelInfo"
			duel_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			duel_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			duel_info.custom_minimum_size = Vector2(420, 0)
			v.add_child(duel_info)
		var arena_wave := _arena_progress()
		var arena_row := HBoxContainer.new()
		arena_row.add_theme_constant_override("separation", 8)
		var arena_text := Loc.t("arena_current", [arena_wave, World.ARENA_WAVE_TOTAL]) if section == "arena" else "%s — %s" % [Loc.t("arena"), Loc.t("arena_wave", [arena_wave, World.ARENA_WAVE_TOTAL])]
		var arena_lbl := _label(arena_text, 17, Color(0.93, 0.9, 0.83))
		arena_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		arena_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		arena_row.add_child(arena_lbl)
		var arena_enter := _button(Loc.t("enter"), _enter_arena_from_menu, Vector2(110, 38), 16)
		arena_enter.name = "ArenaEnterButton"
		arena_row.add_child(arena_enter)
		v.add_child(arena_row)
		if section == "arena":
			var ascroll := ScrollContainer.new()
			ascroll.custom_minimum_size = Vector2(420, 214)
			ascroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			v.add_child(ascroll)
			var agrid := GridContainer.new()
			agrid.columns = 2
			agrid.add_theme_constant_override("h_separation", 8)
			agrid.add_theme_constant_override("v_separation", 5)
			agrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ascroll.add_child(agrid)
			for i in range(1, World.ARENA_WAVE_TOTAL + 1):
				var unlocked_a := world.is_arena_wave_unlocked(i)
				var ab := _button(Loc.t("arena_wave", [i, World.ARENA_WAVE_TOTAL]), _enter_arena_wave_from_menu.bind(i), Vector2(208, 42), 13)
				ab.name = "ArenaWave_%d" % i
				ab.disabled = not unlocked_a
				if not unlocked_a:
					ab.modulate = Color(0.55, 0.55, 0.6, 0.8)
					ab.tooltip_text = Loc.t("wave_locked")
				elif i == arena_wave:
					ab.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
				agrid.add_child(ab)

	# ---------------------------------------------------------- pós-jogo
	if section == "all" or section == "postgame":
		if section == "postgame":
			var p_intro := _label(Loc.t("postgame_screen_intro"), 14, Color(0.9, 0.87, 0.8))
			p_intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			p_intro.custom_minimum_size = Vector2(420, 0)
			v.add_child(p_intro)
		if world.is_post_game or world.boss_defeated:
			var pg_btn := _button(Loc.t("post_game_exit") if world.is_post_game else Loc.t("post_game_start"), _toggle_post_game_from_menu, Vector2(420 if focused else 360, 40), 18)
			pg_btn.name = "PostGameButton"
			v.add_child(pg_btn)
		else:
			var lock_lbl := _label(Loc.t("locked_boss"), 15, Color(0.72, 0.68, 0.58))
			lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lock_lbl.custom_minimum_size = Vector2(420 if focused else 360, 0)
			v.add_child(lock_lbl)

	# ---------------------------------------------------------- endgame (visão geral)
	if section == "all":
		var end_rows := VBoxContainer.new()
		end_rows.name = "EndgameRows"
		end_rows.add_theme_constant_override("separation", 4)
		var sv_btn := _button(Loc.t("survival"), _enter_survival_from_menu, Vector2(360, 42), 13)
		sv_btn.name = "SurvivalButton"
		sv_btn.disabled = not world.is_survival_unlocked()
		if sv_btn.disabled:
			sv_btn.tooltip_text = Loc.t("survival_locked")
		end_rows.add_child(sv_btn)
		var hc_btn := _button(Loc.t("hero_challenge"), _enter_hero_challenge_from_menu, Vector2(360, 42), 13)
		hc_btn.name = "HeroChallengeButton"
		hc_btn.disabled = world.is_hero_challenge_done(int(world.player.data.get("id", 1)))
		if hc_btn.disabled:
			hc_btn.tooltip_text = Loc.t("hero_challenge_done")
		end_rows.add_child(hc_btn)
		var it_btn := _button(Loc.t("tower_infinite"), _enter_infinite_tower_from_menu, Vector2(360, 42), 13)
		it_btn.name = "InfiniteTowerButtonAll"
		it_btn.disabled = not world.is_infinite_tower_unlocked()
		if it_btn.disabled:
			it_btn.tooltip_text = Loc.t("tower_infinite_locked")
		end_rows.add_child(it_btn)
		v.add_child(end_rows)

	var back_text := Loc.t("hub_back_map") if back == "map" else Loc.t("back")
	var back_btn := _button(back_text, _back_from_challenges, Vector2(200, 40), 18)
	back_btn.name = "ChallengesBackButton"
	v.add_child(back_btn)


func _back_from_challenges() -> void:
	if _challenges_back == "map":
		if _challenges_panel != null and is_instance_valid(_challenges_panel):
			_challenges_panel.queue_free()
		_challenges_panel = null
		_challenges_back = "pause"
		get_tree().paused = false
	else:
		_back_to_pause()


func _back_to_pause() -> void:
	if _challenges_panel != null and is_instance_valid(_challenges_panel):
		_challenges_panel.queue_free()
		_challenges_panel = null
	_open_pause_panel()



func _enter_tower_floor_from_menu(floor: int) -> void:
	if world == null or not is_instance_valid(world):
		return
	if not world.is_tower_level_unlocked(floor):
		return
	_resume_game()
	world.enter_tower(floor)
	_on_toast(Loc.t("tower_enter", [floor]))


func _enter_arena_wave_from_menu(wave: int) -> void:
	if world == null or not is_instance_valid(world):
		return
	if not world.is_arena_wave_unlocked(wave):
		return
	_resume_game()
	world.enter_arena(wave)
	_on_toast(Loc.t("arena_enter", [wave]))


func _refresh_hall_team_label() -> void:
	if _hall_team_label == null or not is_instance_valid(_hall_team_label):
		return
	if world == null or not is_instance_valid(world):
		return
	var names: Array = []
	for cid in world.team_ids:
		var c: Dictionary = GameData.get_character(int(cid))
		if not c.is_empty():
			names.append(str(c.get("nome", "")))
	_hall_team_label.text = Loc.t("team_current", [", ".join(names)])
	if _hall_team_cards == null or not is_instance_valid(_hall_team_cards):
		return
	for ch in _hall_team_cards.get_children():
		_hall_team_cards.remove_child(ch)
		ch.queue_free()
	for cid in world.team_ids:
		var slot := VBoxContainer.new()
		slot.name = "TeamSlot_%02d" % int(cid)
		slot.add_theme_constant_override("separation", 2)
		slot.add_child(_make_profile_card(int(cid), Vector2(48, 64)))
		var c2: Dictionary = GameData.get_character(int(cid))
		var nm := _label(str(c2.get("nome", "")), 10, Color(0.9, 0.88, 0.82))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.custom_minimum_size = Vector2(76, 0)
		slot.add_child(nm)
		_hall_team_cards.add_child(slot)


func _on_hall_choose_hero(char_id: int) -> void:
	if world == null or not is_instance_valid(world):
		return
	if world.swap_character(char_id):
		# o herói ativo passa a ser o personagem da partida (retry e seleção)
		selected_char_id = char_id
		last_char_id = char_id
		var nm := str(GameData.get_character(char_id).get("nome", ""))
		_on_toast(Loc.t("hero_swapped", [nm]))
		_rebuild_hud()
		_close_hall()


func _on_hall_toggle_team(char_id: int) -> void:
	if world == null or not is_instance_valid(world):
		return
	var is_leader: bool = world.team_ids.size() > 0 and world.team_ids[0] == char_id
	if is_leader:
		_on_toast(Loc.t("team_leader_only"))
		return
	var ok := world.toggle_team_member(char_id)
	if not ok:
		if world.team_ids.size() >= 3 and not world.team_ids.has(char_id):
			_on_toast(Loc.t("team_full"))
		return
	_refresh_hall_team_label()
	var nm := str(GameData.get_character(char_id).get("nome", ""))
	if world.team_ids.has(char_id):
		_on_toast(Loc.t("team_added", [nm]))
	else:
		_on_toast(Loc.t("team_removed", [nm]))


func _show_hall(mode: String) -> void:
	if world == null or not is_instance_valid(world):
		return
	_hall_mode = mode
	get_tree().paused = true
	if _hall_panel != null and is_instance_valid(_hall_panel):
		_hall_panel.queue_free()
		_hall_panel = null
	var res := _make_overlay_panel()
	var overlay: Control = res[0]
	var v: VBoxContainer = res[1]
	_hall_panel = overlay
	var title_key := "characters_hall_title" if mode == "heroes" else "team_hall_title"
	var title := _label(Loc.t(title_key), 30, Color(0.97, 0.83, 0.45), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	if mode == "team":
		var team_label := _label("", 16, Color(0.9, 0.88, 0.82))
		_hall_team_label = team_label
		v.add_child(team_label)
		var team_cards := HBoxContainer.new()
		team_cards.name = "TeamCardsRow"
		team_cards.alignment = BoxContainer.ALIGNMENT_CENTER
		team_cards.add_theme_constant_override("separation", 12)
		_hall_team_cards = team_cards
		v.add_child(team_cards)
		_refresh_hall_team_label()
		var note := _label(Loc.t("team_leader_note"), 13, Color(0.72, 0.68, 0.58))
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size = Vector2(420, 0)
		v.add_child(note)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(440, 250 if mode == "team" else 360)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	for c in GameData.all_characters():
		var cid := int(c.get("id", 0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var face := _make_profile_card(cid, Vector2(34, 46))
		row.add_child(face)
		var name_lbl := _label(str(c.get("nome", "")), 15, Color(0.93, 0.9, 0.83))
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_lbl)
		if mode == "heroes":
			var active_id := int(world.player.data.get("id", 0))
			var btn_text := Loc.t("same_hero") if cid == active_id else Loc.t("choose_active_hero")
			var btn := _button(btn_text, _on_hall_choose_hero.bind(cid), Vector2(180, 32), 13)
			btn.disabled = cid == active_id
			row.add_child(btn)
		else:
			var in_team := world.team_ids.has(cid)
			var is_leader: bool = world.team_ids.size() > 0 and world.team_ids[0] == cid
			var btn_text2 := Loc.t("remove_from_team") if in_team else Loc.t("add_to_team")
			var btn := _button(btn_text2, _on_hall_toggle_team.bind(cid), Vector2(180, 32), 13)
			if is_leader:
				btn.disabled = true
				btn.text = Loc.t("set_as_leader")
			row.add_child(btn)
		list.add_child(row)
	var back_btn := _button(Loc.t("hub_back_map"), _close_hall, Vector2(200, 40), 18)
	back_btn.name = "HallBackButton"
	v.add_child(back_btn)


func _close_hall() -> void:
	if _hall_panel != null and is_instance_valid(_hall_panel):
		_hall_panel.queue_free()
		_hall_panel = null
	_hall_team_label = null
	_hall_team_cards = null
	get_tree().paused = false


func _show_hub_info(kind: String) -> void:
	if world == null or not is_instance_valid(world):
		return
	get_tree().paused = true
	if _info_panel != null and is_instance_valid(_info_panel):
		_info_panel.queue_free()
		_info_panel = null
	var res := _make_overlay_panel()
	var overlay: Control = res[0]
	var v: VBoxContainer = res[1]
	_info_panel = overlay
	var title_key := "achievements_title"
	match kind:
		"achievements":
			title_key = "achievements_title"
		"ranking":
			title_key = "ranking_title"
		"credits":
			title_key = "credits_title"
	var title := _label(Loc.t(title_key), 30, Color(0.97, 0.83, 0.45), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	if kind == "achievements":
		for aid in Loc.ACHIEVEMENTS:
			var unlocked := SaveManager.is_unlocked(str(aid))
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			var mark := _label("[X]" if unlocked else "[  ]", 18, Color(0.45, 0.9, 0.55) if unlocked else Color(0.6, 0.58, 0.5))
			row.add_child(mark)
			var lbl := _label("%s - %s" % [Loc.t(str(aid)), Loc.t(str(aid) + "_d")], 17, Color(0.95, 0.92, 0.85) if unlocked else Color(0.6, 0.58, 0.52))
			lbl.custom_minimum_size = Vector2(420, 0)
			row.add_child(lbl)
			v.add_child(row)
	elif kind == "ranking":
		var rec: Dictionary = SaveManager.records
		var best_t := float(rec.get("best_time", 0.0))
		var lines := [
			Loc.t("victories") + ": " + str(int(rec.get("victories", 0))),
			Loc.t("best_time") + ": " + (_fmt_time(best_t) if best_t > 0.0 else "-"),
			Loc.t("best_level") + ": " + str(int(rec.get("best_level", 1))),
		]
		for ln in lines:
			var l := _label(str(ln), 20, Color(0.93, 0.9, 0.83))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
	elif kind == "credits":
		var body := _label(Loc.t("credits_body"), 18, Color(0.93, 0.9, 0.83))
		body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size = Vector2(420, 0)
		v.add_child(body)
	var back_btn := _button(Loc.t("hub_back_map"), _close_info_panel, Vector2(200, 40), 18)
	back_btn.name = "InfoBackButton"
	v.add_child(back_btn)


func _close_info_panel() -> void:
	if _info_panel != null and is_instance_valid(_info_panel):
		_info_panel.queue_free()
		_info_panel = null
	get_tree().paused = false


func _rebuild_hud() -> void:
	if hud_layer != null and is_instance_valid(hud_layer):
		hud_layer.queue_free()
		hud_layer = null
	hud = {}
	_build_hud()



func _tower_progress() -> int:
	var lvl := 1
	while lvl < World.TOWER_TOTAL and world.is_tower_level_unlocked(lvl + 1):
		lvl += 1
	return lvl


func _arena_progress() -> int:
	var wave := 1
	while wave < World.ARENA_WAVE_TOTAL and world.is_arena_wave_unlocked(wave + 1):
		wave += 1
	return wave


func _arena_rival_id(wave: int) -> int:
	## Adversario visual da onda: percorre os 50 personagens sem repetir o desafiante.
	var active_id := 1
	if world != null and is_instance_valid(world) and world.player != null:
		active_id = int(world.player.data.get("id", 1))
	var total := maxi(1, GameData.all_characters().size())
	var rid := (((maxi(1, wave) - 1) * 7) % total) + 1
	if rid == active_id:
		rid = (rid % total) + 1
	return rid


func _enter_dungeon_from_menu(dungeon_id: int) -> void:
	if world == null or not is_instance_valid(world):
		return
	if not world.is_dungeon_unlocked(dungeon_id):
		return
	_resume_game()
	world.enter_dungeon(dungeon_id)
	_on_toast(Loc.t("dungeon_enter", [dungeon_id + 1]))


func _enter_tower_from_menu() -> void:
	if world == null or not is_instance_valid(world):
		return
	var lvl := _tower_progress()
	_resume_game()
	world.enter_tower(lvl)
	_on_toast(Loc.t("tower_enter", [lvl]))


func _enter_arena_from_menu() -> void:
	if world == null or not is_instance_valid(world):
		return
	var wave := _arena_progress()
	_resume_game()
	world.enter_arena(wave)
	_on_toast(Loc.t("arena_enter", [wave]))


func _toggle_post_game_from_menu() -> void:
	if world == null or not is_instance_valid(world):
		return
	_resume_game()
	if world.is_post_game:
		world.exit_post_game()
	else:
		world.start_post_game()
		_on_toast(Loc.t("post_game_started"))


func _on_save_pressed() -> void:
	if world != null and is_instance_valid(world):
		SaveManager.save_game(world.build_save())
		_on_toast(Loc.t("saved"))


func _on_save_exit_pressed() -> void:
	if world != null and is_instance_valid(world):
		SaveManager.save_game(world.build_save())
	show_menu()


func _on_quit_to_menu() -> void:
	show_menu()


func _exit_active_challenge() -> void:
	## Abandona o desafio atual (dungeon, torre, arena, sobrevivência ou desafio
	## individual) e volta ao ponto de origem.
	if world == null or not is_instance_valid(world):
		return
	if world.active_mode == "none":
		return
	world.abandon_active_mode()
	_resume_game()
	SaveManager.save_game(world.build_save())
	_on_toast(Loc.t("challenge_abandoned"))


# =================================================================== inventário, missões, mapa do mundo e endgame
func _item_bonus_text(id: String) -> String:
	var bonus: Dictionary = ItemDB.equip_bonus(id)
	var parts: Array = []
	for k in bonus:
		var v = bonus[k]
		match str(k):
			"crit":
				parts.append("+%.0f%% CRIT" % float(v))
			"speed":
				parts.append("+%.0f %s" % [float(v), Loc.t("speed_short")])
			_:
				parts.append("+%d %s" % [int(v), str(k).to_upper()])
	return ", ".join(parts)


func _fmt_cooldown(sec: int) -> String:
	var h := sec / 3600
	var m := (sec % 3600) / 60
	if h > 0:
		return "%dh %02dmin" % [h, m]
	return "%dmin" % maxi(1, m)


func _close_sub_panels() -> void:
	for ref in [_inventory_panel, _quests_panel, _world_map_panel]:
		if ref != null and is_instance_valid(ref):
			ref.queue_free()
	_inventory_panel = null
	_quests_panel = null
	_world_map_panel = null
	if _sub_hid_hud:
		_sub_hid_hud = false
		if hud_layer != null and is_instance_valid(hud_layer):
			hud_layer.visible = true


func _back_from_sub_panel() -> void:
	_close_sub_panels()
	_open_pause_panel()


func _prep_sub_panel(_existing: Control) -> Array:
	get_tree().paused = true
	if _pause_panel != null and is_instance_valid(_pause_panel):
		_pause_panel.queue_free()
		_pause_panel = null
	_close_sub_panels()
	# esconde o HUD do jogo para os painéis não se sobreporem à barra de habilidades
	if hud_layer != null and is_instance_valid(hud_layer) and hud_layer.visible:
		hud_layer.visible = false
		_sub_hid_hud = true
	var res := _make_overlay_panel()
	var overlay: Control = res[0]
	var v: VBoxContainer = res[1]
	v.custom_minimum_size = Vector2(520, 0)
	return [overlay, v]


func _show_inventory() -> void:
	if world == null or not is_instance_valid(world) or world.player == null:
		return
	var res := _prep_sub_panel(_inventory_panel)
	var overlay: Control = res[0]
	var v: VBoxContainer = res[1]
	_inventory_panel = overlay
	var title := _label(Loc.t("inventory"), 28, Color(0.97, 0.83, 0.45), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var intro := _label(Loc.t("inventory_intro"), 12, Color(0.9, 0.87, 0.8))
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size = Vector2(520, 0)
	v.add_child(intro)
	var p: Player = world.player
	v.add_child(_label("%s %d   ATK %d   DEF %d   MAG %d   %s %.1f%%   %s %.0f" % [Loc.t("hp"), p.max_hp, p.atk, p.defense, p.mag, Loc.t("crit_short"), p.crit, Loc.t("speed_short"), p.move_speed], 13, Color(0.95, 0.88, 0.7)))
	# equipamentos (3 slots)
	for slot in ItemDB.SLOTS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var eid := str(p.equipment.get(slot, ""))
		var txt := "%s: %s" % [Loc.t("slot_%s" % slot), Loc.t("empty_slot")]
		if eid != "":
			txt = "%s: %s (%s)" % [Loc.t("slot_%s" % slot), ItemDB.display_name(eid, Loc.lang), _item_bonus_text(eid)]
		var elbl := _label(txt, 13, Color(0.6, 0.9, 0.6) if eid != "" else Color(0.7, 0.68, 0.6))
		elbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		elbl.clip_text = true
		row.add_child(elbl)
		if eid != "":
			var ub := _button(Loc.t("unequip"), _on_unequip.bind(str(slot)), Vector2(128, 34), 12)
			ub.name = "Unequip_%s" % str(slot)
			row.add_child(ub)
		v.add_child(row)
	# mochila
	v.add_child(_label(Loc.t("inventory"), 15, Color(0.95, 0.8, 0.45)))
	var scroll := ScrollContainer.new()
	scroll.name = "InventoryScroll"
	scroll.custom_minimum_size = Vector2(520, 136)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 3)
	scroll.add_child(list)
	var keys: Array = p.inventory.keys()
	keys.sort()
	if keys.is_empty():
		list.add_child(_label(Loc.t("no_items"), 13, Color(0.7, 0.68, 0.6)))
	for iid in keys:
		var id := str(iid)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(26, 26)
		var ipath := ItemDB.icon_path(id)
		if ResourceLoader.exists(ipath):
			ic.texture = load(ipath)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(ic)
		var nm := _label("%s x%d — %s" % [ItemDB.display_name(id, Loc.lang), p.item_count(id), ItemDB.describe(id, Loc.lang)], 12, ItemDB.rarity_color(id))
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.custom_minimum_size = Vector2(380, 0)
		row.add_child(nm)
		if ItemDB.equip_slot(id) != "":
			var eb := _button(Loc.t("equip"), _on_equip.bind(id), Vector2(96, 34), 12)
			eb.name = "Equip_%s" % id
			row.add_child(eb)
		elif p.is_consumable(id):
			var ub2 := _button(Loc.t("use"), _on_use_item.bind(id), Vector2(96, 34), 12)
			ub2.name = "Use_%s" % id
			ub2.disabled = not p.can_use_consumable(id)
			row.add_child(ub2)
		list.add_child(row)
	# forja
	v.add_child(_label(Loc.t("crafting"), 15, Color(0.95, 0.8, 0.45)))
	var fscroll := ScrollContainer.new()
	fscroll.name = "ForgeScroll"
	fscroll.custom_minimum_size = Vector2(520, 112)
	fscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(fscroll)
	var flist := VBoxContainer.new()
	flist.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flist.add_theme_constant_override("separation", 3)
	fscroll.add_child(flist)
	for rid in ItemDB.RECIPE_ORDER:
		var id2 := str(rid)
		var rec := ItemDB.recipe(id2)
		if rec.is_empty():
			continue
		var rrow := HBoxContainer.new()
		rrow.add_theme_constant_override("separation", 6)
		var need_txt: Array = []
		var need: Dictionary = rec.get("need", {})
		for mid in need:
			need_txt.append("%s x%d" % [ItemDB.display_name(str(mid), Loc.lang), int(need[mid])])
		var rlbl := _label("%s ← %s  (+%d %s)" % [ItemDB.display_name(id2, Loc.lang), ", ".join(need_txt), int(rec.get("gold", 0)), Loc.t("gold")], 12, ItemDB.rarity_color(id2))
		rlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rlbl.custom_minimum_size = Vector2(400, 0)
		rrow.add_child(rlbl)
		var cb := _button(Loc.t("craft"), _on_craft.bind(id2), Vector2(96, 34), 12)
		cb.name = "Craft_%s" % id2
		cb.disabled = not world.can_craft(id2)
		rrow.add_child(cb)
		flist.add_child(rrow)
	var back_btn := _button(Loc.t("back_pause"), _back_from_sub_panel, Vector2(220, 38), 16)
	back_btn.name = "InventoryBackButton"
	v.add_child(back_btn)


func _on_equip(id: String) -> void:
	if world != null and is_instance_valid(world) and world.equip_item(id):
		_show_inventory()


func _on_unequip(slot: String) -> void:
	if world != null and is_instance_valid(world) and world.unequip_item(slot):
		_show_inventory()


func _on_use_item(id: String) -> void:
	if world != null and is_instance_valid(world) and world.use_item(id):
		_show_inventory()


func _on_craft(id: String) -> void:
	if world != null and is_instance_valid(world) and world.craft_item(id):
		_show_inventory()


func _show_quests() -> void:
	if world == null or not is_instance_valid(world) or world.player == null:
		return
	var res := _prep_sub_panel(_quests_panel)
	var overlay: Control = res[0]
	var v: VBoxContainer = res[1]
	_quests_panel = overlay
	var title := _label(Loc.t("quests"), 28, Color(0.97, 0.83, 0.45), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var intro := _label(Loc.t("quests_intro"), 12, Color(0.9, 0.87, 0.8))
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size = Vector2(520, 0)
	v.add_child(intro)
	var scroll := ScrollContainer.new()
	scroll.name = "QuestsScroll"
	scroll.custom_minimum_size = Vector2(520, 386)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	for qid in QuestDB.ORDER:
		var id := str(qid)
		var st: int = world.quest_status(id)
		var q := QuestDB.get_quest(id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 1)
		col.add_child(_label("%s  [%s]" % [QuestDB.title(id, Loc.lang), Loc.t(QuestDB.type_key(id))], 14, Color(0.97, 0.83, 0.45) if st == 1 else Color(0.93, 0.9, 0.83)))
		var desc := _label(QuestDB.describe(id, Loc.lang), 11, Color(0.86, 0.83, 0.76))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(390, 0)
		col.add_child(desc)
		var target := int(q.get("target", 1))
		var status_txt := ""
		match st:
			0:
				status_txt = Loc.t("quest_available")
				if QuestDB.repeat_seconds(id) > 0:
					status_txt += " · " + Loc.t("quest_repeat")
			1:
				status_txt = "%s — %d / %d" % [Loc.t("quest_in_progress"), world.quest_progress(id), target]
			2:
				status_txt = Loc.t("quest_status_done")
				var wait := world.quest_cooldown_left(id)
				if wait > 0:
					status_txt += " · " + Loc.t("quest_repeat_wait", [_fmt_cooldown(wait)])
			3:
				var req := str(q.get("requires", ""))
				status_txt = Loc.t("quest_needs", [QuestDB.title(req, Loc.lang)])
		col.add_child(_label(status_txt, 11, Color(0.6, 0.9, 0.6) if st == 0 else Color(0.75, 0.72, 0.64)))
		row.add_child(col)
		if st == 0:
			var ab := _button(Loc.t("quest_accept"), _on_accept_new_quest.bind(id), Vector2(104, 30), 12)
			ab.name = "Quest_%s" % id
			row.add_child(ab)
		list.add_child(row)
	var back_btn := _button(Loc.t("back_pause"), _back_from_sub_panel, Vector2(220, 38), 16)
	back_btn.name = "QuestsBackButton"
	v.add_child(back_btn)


func _on_accept_new_quest(id: String) -> void:
	if world != null and is_instance_valid(world) and world.accept_new_quest(id):
		_show_quests()


func _show_world_map() -> void:
	if world == null or not is_instance_valid(world) or world.player == null:
		return
	var res := _prep_sub_panel(_world_map_panel)
	var overlay: Control = res[0]
	var v: VBoxContainer = res[1]
	_world_map_panel = overlay
	var title := _label(Loc.t("world_map"), 28, Color(0.97, 0.83, 0.45), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var intro := _label(Loc.t("world_map_intro"), 12, Color(0.9, 0.87, 0.8))
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size = Vector2(520, 0)
	v.add_child(intro)
	var scroll := ScrollContainer.new()
	scroll.name = "WorldMapScroll"
	scroll.custom_minimum_size = Vector2(520, 330)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	for rid in range(0, World.REGION_TOTAL + 1):
		var unlocked: bool = rid == 0 or world.is_region_unlocked(rid)
		var current: bool = (rid == 0 and world.active_region == 0) or (rid == world.active_region)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 1)
		col.add_child(_label(Loc.t("region_%d" % rid), 15, Color(0.97, 0.83, 0.45) if current else Color(0.93, 0.9, 0.83)))
		var info_txt := ""
		if rid >= 1:
			if unlocked:
				if rid < World.REGION_TOTAL:
					var rk := mini(int(world.region_kills.get(rid, 0)), World.REGION_KILLS_TO_UNLOCK)
					info_txt = Loc.t("wm_goal", [rk, World.REGION_KILLS_TO_UNLOCK])
				if bool(world.fast_travel[rid]):
					info_txt += ("  ·  " if info_txt != "" else "") + Loc.t("wm_temple_ready")
				else:
					info_txt += ("  ·  " if info_txt != "" else "") + Loc.t("wm_temple_needed")
			else:
				info_txt = Loc.t("wm_locked")
		if info_txt != "":
			col.add_child(_label(info_txt, 11, Color(0.75, 0.72, 0.64)))
		row.add_child(col)
		if current:
			row.add_child(_label(Loc.t("wm_current"), 12, Color(0.6, 0.9, 0.6)))
		else:
			var can_travel := false
			if world.active_mode == "none":
				if rid == 0:
					can_travel = world.active_region > 0
				elif unlocked and bool(world.fast_travel[rid]):
					can_travel = true
			var tb := _button(Loc.t("wm_travel"), _on_travel_to.bind(rid), Vector2(104, 30), 12)
			tb.name = "Travel_%d" % rid
			tb.disabled = not can_travel
			row.add_child(tb)
		list.add_child(row)
	var back_btn := _button(Loc.t("back_pause"), _back_from_sub_panel, Vector2(220, 38), 16)
	back_btn.name = "WorldMapBackButton"
	v.add_child(back_btn)


func _on_travel_to(rid: int) -> void:
	if world == null or not is_instance_valid(world):
		return
	_close_sub_panels()
	_resume_game()
	if world.travel_to_region(rid):
		SaveManager.save_game(world.build_save())


func _enter_survival_from_menu() -> void:
	if world == null or not is_instance_valid(world):
		return
	if not world.is_survival_unlocked():
		return
	_resume_game()
	world.enter_survival(1)


func _enter_hero_challenge_from_menu() -> void:
	if world == null or not is_instance_valid(world):
		return
	_resume_game()
	world.enter_hero_challenge()


func _enter_infinite_tower_from_menu() -> void:
	if world == null or not is_instance_valid(world):
		return
	if not world.is_infinite_tower_unlocked():
		return
	_resume_game()
	world.enter_infinite_tower()


func _resume_game() -> void:
	if _settings_panel != null and is_instance_valid(_settings_panel):
		_settings_panel.queue_free()
		_settings_panel = null
	if _challenges_panel != null and is_instance_valid(_challenges_panel):
		_challenges_panel.queue_free()
		_challenges_panel = null
	_close_sub_panels()
	if _pause_panel != null and is_instance_valid(_pause_panel):
		_pause_panel.queue_free()
		_pause_panel = null
	get_tree().paused = false


# =================================================================== configurações
func _show_settings(back: String) -> void:
	settings_back = back
	_rebind_buttons.clear()
	if _settings_panel != null and is_instance_valid(_settings_panel):
		_settings_panel.queue_free()
		_settings_panel = null
	# esconde o painel de pausa enquanto as opções estão abertas
	if _pause_panel != null and is_instance_valid(_pause_panel):
		_pause_panel.queue_free()
		_pause_panel = null
	# esconde o HUD do jogo para a tela de opções nao sobrepor os controles
	_settings_hid_hud = false
	if hud_layer != null and is_instance_valid(hud_layer) and hud_layer.visible:
		hud_layer.visible = false
		_settings_hid_hud = true
	var res := _make_overlay_panel()
	var overlay: Control = res[0]
	var v: VBoxContainer = res[1]
	_settings_panel = overlay
	var t := _label(Loc.t("settings"), 30, Color(0.97, 0.83, 0.45), true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)

	# música
	v.add_child(_label(Loc.t("music"), 16, Color(0.9, 0.88, 0.82)))
	var s_music := HSlider.new()
	s_music.min_value = 0.0
	s_music.max_value = 100.0
	s_music.step = 1.0
	s_music.value = float(SaveManager.settings.get("music", 0.7)) * 100.0
	s_music.custom_minimum_size = Vector2(340, 24)
	s_music.value_changed.connect(_on_music_changed)
	v.add_child(s_music)

	# efeitos
	v.add_child(_label(Loc.t("sfx"), 16, Color(0.9, 0.88, 0.82)))
	var s_sfx := HSlider.new()
	s_sfx.min_value = 0.0
	s_sfx.max_value = 100.0
	s_sfx.step = 1.0
	s_sfx.value = float(SaveManager.settings.get("sfx", 0.8)) * 100.0
	s_sfx.custom_minimum_size = Vector2(340, 24)
	s_sfx.value_changed.connect(_on_sfx_changed)
	v.add_child(s_sfx)

	# idioma
	v.add_child(_label(Loc.t("language"), 16, Color(0.9, 0.88, 0.82)))
	var opt := OptionButton.new()
	opt.add_item(Loc.t("portuguese"))
	opt.add_item(Loc.t("english"))
	opt.selected = 0 if Loc.lang == "pt" else 1
	opt.custom_minimum_size = Vector2(340, 42)
	opt.focus_mode = Control.FOCUS_ALL
	_style_button(opt)
	opt.item_selected.connect(_on_lang_selected)
	v.add_child(opt)

	# tremor de tela
	var cb_shake := CheckButton.new()
	cb_shake.text = Loc.t("screen_shake")
	cb_shake.button_pressed = bool(SaveManager.settings.get("shake", true))
	cb_shake.toggled.connect(_on_shake_toggled)
	v.add_child(cb_shake)

	# números de dano
	var cb_dmg := CheckButton.new()
	cb_dmg.text = Loc.t("damage_numbers")
	cb_dmg.button_pressed = bool(SaveManager.settings.get("damage_numbers", true))
	cb_dmg.toggled.connect(_on_dmg_toggled)
	v.add_child(cb_dmg)

	# controles (remapeamento)
	v.add_child(_label(Loc.t("controls"), 16, Color(0.9, 0.88, 0.82)))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(400, 150)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var controls_box := VBoxContainer.new()
	controls_box.add_theme_constant_override("separation", 6)
	controls_box.custom_minimum_size = Vector2(380, 0)
	scroll.add_child(controls_box)
	v.add_child(scroll)
	for spec in GameInput.ACTIONS:
		var action_name: String = spec[0]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var lbl := _label(GameInput.action_label(action_name), 14, Color(0.92, 0.9, 0.85))
		lbl.custom_minimum_size = Vector2(200, 24)
		row.add_child(lbl)
		var btn := _button(GameInput.get_binding_text(action_name), _start_rebind.bind(action_name), Vector2(160, 36), 14)
		_rebind_buttons[action_name] = btn
		row.add_child(btn)
		controls_box.add_child(row)

	var back_btn := _button(Loc.t("back"), _close_settings, Vector2(340, 44))
	v.add_child(back_btn)


func _start_rebind(action_name: String) -> void:
	_rebinding_action = action_name
	if _rebind_buttons.has(action_name):
		(_rebind_buttons[action_name] as Button).text = Loc.t("press_key")


func _on_music_changed(val: float) -> void:
	SaveManager.settings["music"] = val / 100.0
	AudioManager.set_music_volume(val / 100.0)
	SaveManager.save_settings()


func _on_sfx_changed(val: float) -> void:
	SaveManager.settings["sfx"] = val / 100.0
	AudioManager.set_sfx_volume(val / 100.0)
	SaveManager.save_settings()


func _on_lang_selected(idx: int) -> void:
	SaveManager.settings["lang"] = "en" if idx == 1 else "pt"
	Loc.set_lang(str(SaveManager.settings["lang"]))
	SaveManager.save_settings()
	_show_settings(settings_back)


func _on_shake_toggled(pressed: bool) -> void:
	SaveManager.settings["shake"] = pressed
	SaveManager.save_settings()


func _on_dmg_toggled(pressed: bool) -> void:
	SaveManager.settings["damage_numbers"] = pressed
	SaveManager.save_settings()


func _close_settings() -> void:
	if _settings_panel != null and is_instance_valid(_settings_panel):
		_settings_panel.queue_free()
	_settings_panel = null
	if _settings_hid_hud and hud_layer != null and is_instance_valid(hud_layer):
		hud_layer.visible = true
		_settings_hid_hud = false
	if settings_back == "menu":
		show_menu()
	elif settings_back == "pause":
		# reconstrói o menu de pausa no idioma atual
		if _pause_panel != null and is_instance_valid(_pause_panel):
			_pause_panel.queue_free()
			_pause_panel = null
		get_tree().paused = false
		_pause_game()
	elif settings_back == "map":
		get_tree().paused = false


# =================================================================== conquistas / ranking / créditos
func _show_achievements() -> void:
	state = "menu_sub"
	_make_root()
	_add_bg("")
	AudioManager.play_music("menu")
	var header := _label(Loc.t("achievements_title"), 32, Color(0.97, 0.83, 0.45), true)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.anchor_left = 0.0
	header.anchor_right = 1.0
	header.offset_left = 16.0
	header.offset_top = 16.0
	header.offset_right = -16.0
	header.offset_bottom = 64.0
	ui_root.add_child(header)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	center.add_child(v)
	for id in Loc.ACHIEVEMENTS:
		var unlocked := SaveManager.is_unlocked(str(id))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var mark := _label("[X]" if unlocked else "[  ]", 18, Color(0.45, 0.9, 0.55) if unlocked else Color(0.6, 0.58, 0.5))
		row.add_child(mark)
		var lbl := _label("%s - %s" % [Loc.t(str(id)), Loc.t(str(id) + "_d")], 17, Color(0.95, 0.92, 0.85) if unlocked else Color(0.6, 0.58, 0.52))
		lbl.custom_minimum_size = Vector2(540, 0)
		row.add_child(lbl)
		v.add_child(row)
	var back_btn := _button(Loc.t("back"), show_menu, Vector2(200, 44))
	back_btn.anchor_left = 0.0
	back_btn.anchor_top = 1.0
	back_btn.anchor_right = 0.0
	back_btn.anchor_bottom = 1.0
	back_btn.offset_left = 16.0
	back_btn.offset_top = -60.0
	back_btn.offset_right = 216.0
	back_btn.offset_bottom = -16.0
	ui_root.add_child(back_btn)


func _show_ranking() -> void:
	state = "menu_sub"
	_make_root()
	_add_bg("")
	AudioManager.play_music("menu")
	var header := _label(Loc.t("ranking_title"), 32, Color(0.97, 0.83, 0.45), true)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.anchor_left = 0.0
	header.anchor_right = 1.0
	header.offset_left = 16.0
	header.offset_top = 16.0
	header.offset_right = -16.0
	header.offset_bottom = 64.0
	ui_root.add_child(header)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	center.add_child(v)
	var rec: Dictionary = SaveManager.records
	var best_t := float(rec.get("best_time", 0.0))
	var lines := [
		Loc.t("victories") + ": " + str(int(rec.get("victories", 0))),
		Loc.t("best_time") + ": " + (_fmt_time(best_t) if best_t > 0.0 else Loc.t("earth")),
		Loc.t("best_level") + ": " + str(int(rec.get("best_level", 1))),
	]
	for ln in lines:
		var l := _label(str(ln), 20, Color(0.93, 0.9, 0.83))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var back_btn := _button(Loc.t("back"), show_menu, Vector2(200, 44))
	back_btn.anchor_left = 0.0
	back_btn.anchor_top = 1.0
	back_btn.anchor_right = 0.0
	back_btn.anchor_bottom = 1.0
	back_btn.offset_left = 16.0
	back_btn.offset_top = -60.0
	back_btn.offset_right = 216.0
	back_btn.offset_bottom = -16.0
	ui_root.add_child(back_btn)


func _show_credits() -> void:
	state = "menu_sub"
	_make_root()
	_add_bg("")
	AudioManager.play_music("menu")
	var header := _label(Loc.t("credits_title"), 32, Color(0.97, 0.83, 0.45), true)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.anchor_left = 0.0
	header.anchor_right = 1.0
	header.offset_left = 16.0
	header.offset_top = 16.0
	header.offset_right = -16.0
	header.offset_bottom = 64.0
	ui_root.add_child(header)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(center)
	var body := _label(Loc.t("credits_body"), 18, Color(0.93, 0.9, 0.83))
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(560, 0)
	center.add_child(body)
	var back_btn := _button(Loc.t("back"), show_menu, Vector2(200, 44))
	back_btn.anchor_left = 0.0
	back_btn.anchor_top = 1.0
	back_btn.anchor_right = 0.0
	back_btn.anchor_bottom = 1.0
	back_btn.offset_left = 16.0
	back_btn.offset_top = -60.0
	back_btn.offset_right = 216.0
	back_btn.offset_bottom = -16.0
	ui_root.add_child(back_btn)


# =================================================================== game over / vitória
func _clear_overlays() -> void:
	for ref in [_tutorial_panel, _dialogue_panel, _pause_panel, _settings_panel, _challenges_panel, _hall_panel, _info_panel, _inventory_panel, _quests_panel, _world_map_panel]:
		if ref != null and is_instance_valid(ref):
			ref.queue_free()
	_tutorial_panel = null
	_dialogue_panel = null
	_pause_panel = null
	_settings_panel = null
	_challenges_panel = null
	_hall_panel = null
	_hall_team_label = null
	_info_panel = null
	_inventory_panel = null
	_quests_panel = null
	_world_map_panel = null


func _on_player_died() -> void:
	if state != "game":
		return
	state = "game_over"
	get_tree().paused = true
	_clear_overlays()
	if hud_layer != null and is_instance_valid(hud_layer):
		hud_layer.visible = false
	var res := _make_overlay_panel()
	var overlay: Control = res[0]
	var v: VBoxContainer = res[1]
	_over_panel = overlay
	var t := _label(Loc.t("game_over"), 34, Color(0.95, 0.45, 0.4), true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var stats := ""
	if world != null and is_instance_valid(world):
		stats = "%s %d  |  %s %d  |  %s %d  |  %s %s" % [
			Loc.t("level"), world.player.level, Loc.t("kills"), world.kills,
			Loc.t("gold"), world.player.gold, Loc.t("time"), _fmt_time(world.clock),
		]
	var sl := _label(stats, 15, Color(0.9, 0.88, 0.82))
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sl.custom_minimum_size = Vector2(520, 0)
	v.add_child(sl)
	v.add_child(_button(Loc.t("retry"), _on_retry, Vector2(340, 46)))
	v.add_child(_button(Loc.t("main_menu"), show_menu, Vector2(340, 46)))


func _on_retry() -> void:
	start_game(last_char_id)


func _on_victory() -> void:
	if state != "game":
		return
	state = "victory"
	get_tree().paused = true
	_clear_overlays()
	if hud_layer != null and is_instance_valid(hud_layer):
		hud_layer.visible = false
	var time := 0.0
	var lv := 1
	var kills := 0
	var gold := 0
	if world != null and is_instance_valid(world):
		time = world.clock
		lv = world.player.level
		kills = world.kills
		gold = world.player.gold
	SaveManager.register_victory(time, lv)
	SaveManager.unlock("ach_boss")
	SaveManager.delete_save()
	AudioManager.stop_music()
	AudioManager.play_sfx("victory")
	if world != null and is_instance_valid(world) and world.player != null:
		world.player.play_victory()
	var res := _make_overlay_panel()
	var overlay: Control = res[0]
	var v: VBoxContainer = res[1]
	_victory_panel = overlay
	var t := _label(Loc.t("victory"), 38, Color(0.97, 0.83, 0.45), true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sub := _label(Loc.t("victory_sub"), 17, Color(0.92, 0.89, 0.82))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var stats := "%s %d  |  %s %d  |  %s %d  |  %s %s" % [
		Loc.t("level"), lv, Loc.t("kills"), kills, Loc.t("gold"), gold, Loc.t("time"), _fmt_time(time),
	]
	var sl := _label(stats, 15, Color(0.9, 0.88, 0.82))
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sl.custom_minimum_size = Vector2(520, 0)
	v.add_child(sl)
	v.add_child(_button(Loc.t("new_game"), _on_play_again, Vector2(340, 46)))
	v.add_child(_button(Loc.t("main_menu"), show_menu, Vector2(340, 46)))


func _on_play_again() -> void:
	show_char_select()
