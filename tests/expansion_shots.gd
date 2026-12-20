extends Node
## Captura telas das novidades (inventário, missões, mapa do mundo, desafios,
## região e dungeon) para revisão visual. Uso:
##   godot --path . res://tests/expansion_shots.tscn -- --out=/tmp/exp_shots

var out_dir := "/tmp/exp_shots"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	SaveManager.delete_save()
	SaveManager.settings["seen_tutorial"] = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames(3)
	main.start_game(1)
	await _frames(3)
	var w: World = main.world
	for id in ["iron_sword", "steel_blade", "leather_armor", "iron_armor", "swift_boots", "elixir", "herb1", "iron_ore", "wood", "stone", "copper_ore", "monster_fang"]:
		w.add_item(id, 2 if id != "elixir" else 1)
	w.player.gold = 500
	w.equip_item("iron_sword")
	w.equip_item("leather_armor")
	w.accept_new_quest("main_forest")
	w.accept_new_quest("collect_herbs")
	w.quests["collect_herbs"]["progress"] = 1
	w.region_kills[1] = 3
	w.unlock_region(2)
	w.fast_travel[1] = true
	w.fast_travel[2] = true
	w.landmarks_used[2] = ["temple"]

	main._pause_game()
	await _frames(2)
	await _shot("01_pause")
	main._show_inventory()
	await _frames(2)
	await _shot("02_inventory")
	main._back_from_sub_panel()
	await _frames(2)
	main._show_quests()
	await _frames(2)
	await _shot("03_quests")
	main._back_from_sub_panel()
	await _frames(2)
	main._show_world_map()
	await _frames(2)
	await _shot("04_world_map")
	main._back_from_sub_panel()
	await _frames(2)
	main._show_challenges("all", "pause")
	await _frames(2)
	await _shot("05_challenges_all")
	main._show_challenges("tower", "pause")
	await _frames(2)
	await _shot("06_challenges_tower")
	main._resume_game()
	await _frames(2)

	w.player.global_position = w.cell_center(32.0, 29.0)
	w.enter_region(1)
	await _frames(4)
	main._update_hud()
	w.spawn_enemy("wolf", 3, w.player.global_position + Vector2(-140, -60), "forest", "elite")
	w.spawn_enemy("wolf", 4, w.player.global_position + Vector2(120, -90), "forest", "rare")
	w.spawn_enemy("wolf", 2, w.player.global_position + Vector2(0, -160), "forest", "normal")
	await _frames(4)
	main._update_hud()
	await _shot("07_region_forest")
	main._pause_game()
	await _frames(1)
	main._show_challenges("all", "pause")
	await _frames(2)
	await _shot("08_challenges_after_postgame_check")
	main._resume_game()
	await _frames(2)

	w.exit_region()
	w.start_post_game()
	w.unlock_dungeon(0)
	w.enter_dungeon(0)
	await _frames(4)
	main._update_hud()
	await _shot("09_dungeon")
	w.abandon_active_mode()
	await _frames(2)
	main.queue_free()
	await _frames(1)
	SaveManager.delete_save()
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("SHOT ", name)
