extends Node
## Verificação de recursos em execução real (precisa de display: Xvfb + Mesa).
## Uso: godot --path . --rendering-driver opengl3 res://tests/feature_runner.tscn
##
## Comprova, com o jogo rodando de verdade:
##   1. Gamepad: eixos analógicos (InputEventJoypadMotion via Input.parse_input_event)
##      movem o jogador com velocidade proporcional à inclinação; botões
##      (InputEventJoypadButton) disparam ataque, habilidade, poção, interação e pausa.
##   2. Parallax: 3 camadas Parallax2D com scroll_scale diferentes; ao mover a câmera,
##      o deslocamento de tela de cada camada muda em proporção diferente (medido).
##   3. Animações quadro a quadro: idle/walk/attack/death com 6 quadros cada no
##      jogador e nos inimigos; o quadro avança com o tempo e o estado muda com a ação.
##   4. Chefe: existe, tem animação e barra de vida, e a luta troca a música para "boss".

var failures: Array = []
var main: Node = null
var world: World = null
var player: Player = null


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _pad_motion(axis: int, value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.device = 0
	ev.axis = axis
	ev.axis_value = value
	Input.parse_input_event(ev)


func _pad_button(button: int, pressed: bool = true) -> void:
	var ev := InputEventJoypadButton.new()
	ev.device = 0
	ev.button_index = button
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _ready() -> void:
	_run()


func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(0.2)
	SaveManager.settings["seen_tutorial"] = false
	main.start_game(1)
	await _wait(0.1)
	main._close_tutorial()
	await _wait(0.1)
	world = main.world
	player = world.player
	check(world != null and player != null, "mundo e jogador criados")

	await _test_gamepad()
	await _test_animations()
	await _test_parallax()
	await _test_boss()

	SaveManager.delete_save()
	if failures.is_empty():
		print("FEATURE TESTS: OK")
		get_tree().quit(0)
	else:
		print("FEATURE TESTS FAILED:")
		for f in failures:
			print(" - ", f)
		get_tree().quit(1)


# ------------------------------------------------------------------ gamepad
func _test_gamepad() -> void:
	# 1) ações existem e têm eventos de teclado + gamepad
	for action_name in ["move_left", "move_right", "move_up", "move_down", "attack", "interact", "potion", "pause",
			"skill_1", "skill_2", "skill_3", "skill_4", "skill_5", "skill_6", "skill_7", "skill_8"]:
		check(InputMap.has_action(action_name), "acao ausente no InputMap: " + action_name)
	var has_axis := false
	var has_button := false
	for ev in InputMap.action_get_events("move_right"):
		if ev is InputEventJoypadMotion and ev.axis == JOY_AXIS_LEFT_X and ev.axis_value > 0.0:
			has_axis = true
		if ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_DPAD_RIGHT:
			has_button = true
	check(has_axis, "move_right sem eixo analogico do gamepad")
	check(has_button, "move_right sem D-pad")
	var atk_pad := false
	for ev in InputMap.action_get_events("attack"):
		if ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_A:
			atk_pad = true
	check(atk_pad, "attack sem botao A do gamepad")
	var pause_pad := false
	for ev in InputMap.action_get_events("pause"):
		if ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_START:
			pause_pad = true
	check(pause_pad, "pause sem botao Start do gamepad")
	var trig := false
	for ev in InputMap.action_get_events("skill_4"):
		if ev is InputEventJoypadMotion and ev.axis == JOY_AXIS_TRIGGER_LEFT:
			trig = true
	check(trig, "skill_4 sem gatilho LT")

	# 2) eixo analógico: meia inclinação = ~metade da velocidade; inclinação total = velocidade cheia
	player.global_position = world.cell_center(32, 30)
	player.touch_move = Vector2.ZERO
	player.facing = Vector2.DOWN
	await _wait(0.1)
	var x0 := player.global_position.x
	_pad_motion(JOY_AXIS_LEFT_X, 0.625)  # deadzone 0.25 -> força (0.625-0.25)/0.75 = 0.5
	await _wait(0.5)
	var half_speed := (player.global_position.x - x0) / 0.5
	check(player.global_position.x > x0 + 10.0, "analogico direito nao moveu o jogador (dx=%.1f)" % (player.global_position.x - x0))
	check(player.sprite.animation == "walk", "animacao deveria ser walk ao andar com analogico (atual=%s)" % player.sprite.animation)
	_pad_motion(JOY_AXIS_LEFT_X, 1.0)
	var x1 := player.global_position.x
	await _wait(0.5)
	var full_speed := (player.global_position.x - x1) / 0.5
	check(full_speed > half_speed * 1.5, "analogico nao e proporcional: meia=%.1f px/s cheia=%.1f px/s" % [half_speed, full_speed])
	check(absf(full_speed - player.move_speed) < player.move_speed * 0.25, "velocidade cheia fora do esperado: %.1f (move_speed=%.1f)" % [full_speed, player.move_speed])
	_pad_motion(JOY_AXIS_LEFT_X, 0.0)
	await _wait(0.15)
	check(player.sprite.animation == "idle", "animacao deveria voltar para idle (atual=%s)" % player.sprite.animation)
	print("GAMEPAD analogico: meia=%.1f px/s cheia=%.1f px/s (move_speed=%.1f)" % [half_speed, full_speed, player.move_speed])

	# 3) botões: A ataca, X usa habilidade 1, Y bebe poção, B interage, Start pausa e B retoma
	player.attack_cd = 0.0
	_pad_button(JOY_BUTTON_A, true)
	await _wait(0.05)
	_pad_button(JOY_BUTTON_A, false)
	check(player.attack_cd > 0.0, "botao A nao disparou o ataque")
	check(player.sprite.animation == "attack", "animacao deveria ser attack apos botao A (atual=%s)" % player.sprite.animation)

	player.cooldowns[0] = 0.0
	player.sp = player.max_sp
	_pad_button(JOY_BUTTON_X, true)
	await _wait(0.05)
	_pad_button(JOY_BUTTON_X, false)
	check(player.cooldowns[0] > 0.0, "botao X nao usou a habilidade 1")

	player.hp = int(player.max_hp * 0.5)
	var pots := player.potions
	_pad_button(JOY_BUTTON_Y, true)
	await _wait(0.05)
	_pad_button(JOY_BUTTON_Y, false)
	check(player.potions == pots - 1 and player.hp > int(player.max_hp * 0.5), "botao Y nao usou a pocao")

	# interagir: coloca o jogador ao lado do Ancião e aperta B -> abre o diálogo
	player.global_position = world.cell_center(29.5, 27.3)
	await _wait(0.1)
	_pad_button(JOY_BUTTON_B, true)
	await _wait(0.05)
	_pad_button(JOY_BUTTON_B, false)
	check(main._dialogue_panel != null and get_tree().paused, "botao B nao interagiu com o Anciao")
	_pad_button(JOY_BUTTON_B, true)
	await _wait(0.05)
	_pad_button(JOY_BUTTON_B, false)
	check(main._dialogue_panel == null and not get_tree().paused, "botao B nao fechou o dialogo")

	_pad_button(JOY_BUTTON_START, true)
	await _wait(0.05)
	_pad_button(JOY_BUTTON_START, false)
	check(get_tree().paused and main._pause_panel != null, "botao Start nao pausou")
	_pad_button(JOY_BUTTON_B, true)
	await _wait(0.05)
	_pad_button(JOY_BUTTON_B, false)
	check(not get_tree().paused and main._pause_panel == null, "botao B nao retomou da pausa")

	# 4) teclado continua funcionando (ação "attack" via tecla Espaço)
	player.attack_cd = 0.0
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.keycode = KEY_SPACE
	key.pressed = true
	Input.parse_input_event(key)
	await _wait(0.05)
	var key_up := InputEventKey.new()
	key_up.physical_keycode = KEY_SPACE
	key_up.keycode = KEY_SPACE
	key_up.pressed = false
	Input.parse_input_event(key_up)
	check(player.attack_cd > 0.0, "tecla Espaco nao disparou o ataque")
	print("GAMEPAD botoes: A/X/Y/B/Start OK; teclado OK")


# ------------------------------------------------------------------ animações
func _test_animations() -> void:
	var anim: AnimatedSprite2D = player.sprite
	check(anim != null and anim.sprite_frames != null, "jogador sem AnimatedSprite2D")
	for anim_name in ["idle", "walk", "attack", "death"]:
		check(anim.sprite_frames.has_animation(anim_name), "jogador sem animacao " + anim_name)
		if anim.sprite_frames.has_animation(anim_name):
			check(anim.sprite_frames.get_frame_count(anim_name) == 6, "jogador: %s deveria ter 6 quadros" % anim_name)
	# idle: o quadro avança com o tempo
	player.touch_move = Vector2.ZERO
	player._attack_anim_t = 0.0
	await _wait(0.25)
	check(anim.animation == "idle", "jogador deveria estar em idle (atual=%s)" % anim.animation)
	var f0 := anim.frame
	await _wait(0.45)
	check(anim.frame != f0 or not anim.is_playing(), "quadro do idle nao avancou (frame=%d)" % anim.frame)
	# andar
	player.touch_move = Vector2(1.0, 0.0)
	await _wait(0.2)
	check(anim.animation == "walk", "jogador deveria estar em walk (atual=%s)" % anim.animation)
	var wf := anim.frame
	await _wait(0.25)
	check(anim.frame != wf, "quadro do walk nao avancou")
	player.touch_move = Vector2.ZERO
	await _wait(0.1)
	# ataque
	player.attack_cd = 0.0
	player.basic_attack()
	await _wait(0.05)
	check(anim.animation == "attack", "jogador deveria estar em attack (atual=%s)" % anim.animation)
	await _wait(0.5)
	check(anim.animation == "idle", "jogador deveria voltar para idle depois do ataque (atual=%s)" % anim.animation)

	# inimigos: slime, lobo, esqueleto e chefe têm as 4 animações com 6 quadros
	for kind in ["slime", "wolf", "skeleton", "boss"]:
		var e: Enemy = world.spawn_enemy(kind, 1, world.cell_center(30, 30))
		await _wait(0.05)
		var es: AnimatedSprite2D = e.sprite
		check(es != null and es.sprite_frames != null, "inimigo %s sem AnimatedSprite2D" % kind)
		for anim_name in ["idle", "walk", "attack", "death"]:
			check(es.sprite_frames.has_animation(anim_name), "inimigo %s sem animacao %s" % [kind, anim_name])
			if es.sprite_frames.has_animation(anim_name):
				check(es.sprite_frames.get_frame_count(anim_name) == 6, "inimigo %s: %s deveria ter 6 quadros" % [kind, anim_name])
		# morte: toca a animação de morte e só depois sai da cena
		e.take_damage(999999)
		await _wait(0.05)
		check(not e.alive, "inimigo %s deveria estar morto" % kind)
		var want_death := "special_death" if kind == "boss" else "death"
		check(es.animation == want_death, "inimigo %s deveria tocar %s (atual=%s)" % [kind, want_death, es.animation])
		check(is_instance_valid(e), "inimigo %s sumiu antes da animacao de morte" % kind)
		await _wait(0.8)
		check(not is_instance_valid(e), "inimigo %s nao foi removido depois da animacao de morte" % kind)

	# morte do jogador toca "death"
	player.invuln_t = 0.0
	player.shield_hp = 0.0
	player.take_damage(999999.0)
	await _wait(0.1)
	check(anim.animation == "death", "jogador deveria tocar death (atual=%s)" % anim.animation)
	await _wait(0.2)
	main._on_retry()
	await _wait(0.15)
	world = main.world
	player = world.player
	check(player != null and player.sprite != null and player.sprite.animation == "idle", "jogador recriado deveria iniciar em idle")
	print("ANIMACOES: heroi e inimigos com idle/walk/attack/death (6 quadros cada), ativas em jogo")


# ------------------------------------------------------------------ parallax
func _test_parallax() -> void:
	check(world.parallax_layers.size() == 3, "esperado 3 camadas de parallax, obtido %d" % world.parallax_layers.size())
	var scales: Array = []
	for layer in world.parallax_layers:
		check(layer is Parallax2D, "camada de parallax nao e Parallax2D")
		scales.append(layer.scroll_scale.x)
		check(layer.get_node_or_null("Layer") != null and layer.get_node("Layer").texture != null, "camada sem textura")
		check(layer.z_index > world.tiles.z_index and layer.z_index < 1, "camada deveria ficar entre o tilemap e as entidades")
	check(scales.size() == 3 and scales[0] < scales[1] and scales[1] < scales[2], "scroll_scale deveria ser crescente: %s" % str(scales))

	# mede o deslocamento real de cada camada quando a câmera se move.
	# O Parallax2D reposiciona o nó em (1 - scroll_scale) x movimento da câmera.
	player.global_position = world.cell_center(32, 30)
	world.camera.reset_smoothing()
	await _wait(0.25)
	var before: Array = []
	for layer in world.parallax_layers:
		before.append(layer.position)
	var cam0: Vector2 = world.camera.get_screen_center_position()
	player.global_position = world.cell_center(38, 30)  # 6 tiles = 384 px para a direita
	world.camera.reset_smoothing()
	await _wait(0.25)
	var cam1: Vector2 = world.camera.get_screen_center_position()
	var cam_dx := cam1.x - cam0.x
	check(cam_dx > 300.0, "camera nao acompanhou o jogador (dx=%.1f)" % cam_dx)
	var moved: Array = []
	for i in range(world.parallax_layers.size()):
		var layer: Parallax2D = world.parallax_layers[i]
		var d: Vector2 = layer.position - before[i]
		moved.append(d.x)
		# o conteúdo anda (1 - scroll_scale) * deslocamento da câmera
		var expected: float = (1.0 - layer.scroll_scale.x) * cam_dx
		check(absf(d.x - expected) < 12.0, "camada %s: deslocamento %.1f difere do esperado %.1f" % [layer.name, d.x, expected])
	check(moved[0] > moved[1] and moved[1] > moved[2] and moved[2] > 1.0,
		"camadas deveriam andar em velocidades diferentes: %s" % str(moved))
	print("PARALLAX camera dx=%.1f -> camadas deslocaram %s px (scroll_scale %s)" % [cam_dx, str(moved), str(scales)])


# ------------------------------------------------------------------ chefe
func _test_boss() -> void:
	var boss: Enemy = world.boss
	check(boss != null and is_instance_valid(boss) and boss.is_boss, "chefe ausente no mundo")
	if boss == null or not is_instance_valid(boss):
		return
	check(boss.sprite != null and boss.sprite.sprite_frames.has_animation("attack"), "chefe sem animacoes")
	player._apply_base(12)
	player.hp = player.max_hp
	player.global_position = world.cell_center(51.2, 10.4)
	boss.global_position = world.cell_center(53.2, 10.2)
	world.camera.reset_smoothing()
	await _wait(0.6)
	check(AudioManager.music_name == "boss", "musica do chefe nao foi ativada (atual=%s)" % AudioManager.music_name)
	var hp0 := boss.hp
	boss.take_damage(120, false)
	check(boss.hp < hp0, "chefe nao recebeu dano")
	await _wait(0.4)
	check(boss.sprite.animation in ["idle", "walk", "attack"], "animacao do chefe invalida: %s" % boss.sprite.animation)
	print("CHEFE: %s hp=%.0f/%.0f anim=%s musica=%s" % [boss.display_name, boss.hp, boss.max_hp, boss.sprite.animation, AudioManager.music_name])
