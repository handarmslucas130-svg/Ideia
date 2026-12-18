extends Node
## Mede FPS e memória com o jogo rodando de verdade (precisa de display).
## Uso: godot --path . --rendering-driver opengl3 res://tests/perf_runner.tscn [-- --seconds=12]
##
## Roda uma partida real (jogador nível 12 no pátio do castelo, chefe + 12
## inimigos ao redor, movimento e habilidades sendo usados) por N segundos,
## descarta os 2 s iniciais (aquecimento) e imprime:
##   PERF RESULT: frames=... segundos=... fps_medio=... fps_min=... fps_1pct_baixo=...
##                fps_max=... mem_estatica_mb=... mem_pico_mb=... rss_mb=... rss_pico_mb=...
##                nos=... objetos=... nos_orfaos=...
## Valores de memória: OS.get_static_memory_usage (alocador do Godot),
## OS.get_static_memory_peak_usage (pico) e VmRSS/VmHWM de /proc/self/status.

var seconds := 12.0
var warmup := 2.0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seconds="):
			seconds = maxf(3.0, float(arg.substr("--seconds=".length())))
	_run()


func _rss_kb(key: String) -> float:
	# /proc/self/status tem tamanho 0 para o FileAccess.get_file_as_string;
	# por isso lemos linha a linha.
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	if f == null:
		return 0.0
	while not f.eof_reached():
		var line := f.get_line()
		if line.begins_with(key + ":"):
			var parts := line.replace(key + ":", "").strip_edges().split(" ")
			if parts.size() > 0:
				return float(parts[0])
	return 0.0


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.3).timeout
	SaveManager.settings["seen_tutorial"] = false
	main.start_game(1)
	await get_tree().create_timer(0.1).timeout
	main._close_tutorial()
	await get_tree().create_timer(0.1).timeout
	var world: World = main.world
	var p: Player = world.player
	p._apply_base(12)
	p.hp = p.max_hp
	p.sp = p.max_sp
	p.mp = p.max_mp
	p.global_position = world.cell_center(51.2, 10.4)
	world.camera.reset_smoothing()
	# chefe + 12 inimigos comuns ao redor (carga de combate)
	var boss: Enemy = world.boss
	if boss != null and is_instance_valid(boss):
		boss.global_position = world.cell_center(53.2, 10.2)
	for i in range(12):
		var ang := TAU * float(i) / 12.0
		var pos := p.global_position + Vector2(cos(ang), sin(ang)) * (140.0 + 20.0 * (i % 3))
		world.spawn_enemy(["slime", "wolf", "skeleton"][i % 3], 3, pos)

	var frame_times: Array = []
	var t := 0.0
	var skill_t := 0.0
	var dir_t := 0.0
	var dir := Vector2.RIGHT
	var last_usec := Time.get_ticks_usec()
	while t < seconds:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var dt := float(now - last_usec) / 1000000.0
		last_usec = now
		t += dt
		# mantém o jogador vivo e em movimento durante a medição
		p.hp = p.max_hp
		p.sp = p.max_sp
		p.mp = p.max_mp
		dir_t -= dt
		if dir_t <= 0.0:
			dir_t = 1.2
			dir = Vector2.RIGHT.rotated(randf_range(0.0, TAU))
		p.touch_move = dir
		skill_t -= dt
		if skill_t <= 0.0:
			skill_t = 0.45
			for idx in range(8):
				p.cooldowns[idx] = 0.0
			p.cast_skill(randi() % 8)
		if t > warmup:
			frame_times.append(dt)

	var n := frame_times.size()
	var total := 0.0
	var fps_list: Array = []
	for dt in frame_times:
		total += dt
		fps_list.append(1.0 / maxf(dt, 0.000001))
	fps_list.sort()
	var avg_fps := float(n) / maxf(total, 0.0001)
	var min_fps: float = fps_list[0] if n > 0 else 0.0
	var max_fps: float = fps_list[n - 1] if n > 0 else 0.0
	var low_idx := clampi(int(float(n) * 0.01), 0, maxi(0, n - 1))
	var low1_fps: float = fps_list[low_idx] if n > 0 else 0.0
	var static_mb := float(OS.get_static_memory_usage()) / 1048576.0
	var peak_mb := float(OS.get_static_memory_peak_usage()) / 1048576.0
	var rss_mb := _rss_kb("VmRSS") / 1024.0
	var hwm_mb := _rss_kb("VmHWM") / 1024.0
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var objects := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var renderer := str(RenderingServer.get_video_adapter_name())
	print("PERF RESULT: frames=%d segundos=%.2f fps_medio=%.1f fps_min=%.1f fps_1pct_baixo=%.1f fps_max=%.1f mem_estatica_mb=%.1f mem_pico_mb=%.1f rss_mb=%.1f rss_pico_mb=%.1f nos=%d objetos=%d nos_orfaos=%d" % [
		n, total, avg_fps, min_fps, low1_fps, max_fps, static_mb, peak_mb, rss_mb, hwm_mb, nodes, objects, orphans])
	print("PERF GPU: %s | janela=%s" % [renderer, str(DisplayServer.window_get_size())])
	SaveManager.delete_save()
	if n > 0 and avg_fps > 0.0:
		print("PERF OK")
		get_tree().quit(0)
	else:
		print("PERF FALHOU: nenhum quadro medido")
		get_tree().quit(1)
