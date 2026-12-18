class_name Enemy
extends Node2D
## Inimigo com IA simples (vagar, perseguir, atacar por contato).

## Célula da folha de animação (6x4: idle, walk, attack, death) por tipo.
const ANIM_CELL := {"slime": 96, "wolf": 96, "skeleton": 96, "boss": 160}
const ANIM_FPS := {"idle": 5.0, "walk": 10.0, "attack": 14.0, "death": 9.0}
const DEATH_TIME := 0.62

var world = null
var kind := "slime"
var display_name := ""
var hp := 30.0
var max_hp := 30.0
var atk := 8.0
var move_speed := 70.0
var xp_reward := 15
var gold_reward := 5
var aggro := 340.0
var attack_range := 44.0
var attack_interval := 1.1
var attack_t := 0.0
var stun_t := 0.0
var alive := true
var is_boss := false
var enemy_level := 1
var sprite: AnimatedSprite2D
var _attack_anim_t := 0.0
var _flash := 0.0
var _wander_dir := Vector2.ZERO
var _wander_t := 0.0
var _rng := RandomNumberGenerator.new()
var _bar_w := 34.0
var _bar_y := -34.0


func setup(kind_name: String, lvl: int) -> void:
	kind = kind_name
	enemy_level = maxi(1, lvl)
	is_boss = kind == "boss"
	_rng.seed = hash(kind) + lvl * 7919
	match kind:
		"slime":
			display_name = "Slime"
			max_hp = 34.0 + 8.0 * enemy_level
			atk = 7.0 + 1.5 * enemy_level
			move_speed = 62.0 + enemy_level * 2.0
			xp_reward = 14 + 2 * enemy_level
			gold_reward = 4 + enemy_level
			attack_interval = 1.2
		"wolf":
			display_name = "Lobo"
			max_hp = 48.0 + 10.0 * enemy_level
			atk = 10.0 + 1.8 * enemy_level
			move_speed = 118.0 + enemy_level * 2.0
			xp_reward = 22 + 3 * enemy_level
			gold_reward = 7 + enemy_level
			attack_interval = 1.0
		"skeleton":
			display_name = "Esqueleto"
			max_hp = 70.0 + 14.0 * enemy_level
			atk = 14.0 + 2.0 * enemy_level
			move_speed = 84.0 + enemy_level * 2.0
			xp_reward = 34 + 4 * enemy_level
			gold_reward = 10 + enemy_level
			attack_interval = 1.15
		"boss":
			display_name = "Cavaleiro das Sombras"
			max_hp = 900.0
			atk = 26.0
			move_speed = 95.0
			xp_reward = 400
			gold_reward = 250
			aggro = 620.0
			attack_range = 72.0
			attack_interval = 1.0
			_bar_w = 90.0
			_bar_y = -88.0
		_:
			display_name = "Inimigo"
	hp = max_hp

	if sprite == null:
		var sheet_path := "res://assets/animations/enemies/%s.png" % kind
		var frames: SpriteFrames
		if ResourceLoader.exists(sheet_path):
			var cell := int(ANIM_CELL.get(kind, 96))
			frames = SpriteAnim.build_sheet_frames(load(sheet_path), Vector2i(cell, cell), ANIM_FPS)
		else:
			var tex_path := "res://assets/sprites/enemies/%s.png" % kind
			frames = SpriteAnim.build_static_frames(load(tex_path) if ResourceLoader.exists(tex_path) else null)
		sprite = AnimatedSprite2D.new()
		sprite.name = "Anim"
		sprite.sprite_frames = frames
		sprite.animation = "idle"
		sprite.play("idle")
		if is_boss and not ResourceLoader.exists(sheet_path):
			sprite.scale = Vector2(1.6, 1.6)
		add_child(sprite)
	z_index = 1
	queue_redraw()


func _play_anim(anim_name: String, restart: bool = false) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if not sprite.sprite_frames.has_animation(anim_name):
		return
	if anim_name != "death" and sprite.animation == "death":
		return
	if restart:
		sprite.play(anim_name)
		sprite.frame = 0
	elif sprite.animation != anim_name or not sprite.is_playing():
		sprite.play(anim_name)


func _process(delta: float) -> void:
	if not alive or world == null:
		return
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta)
		if sprite != null:
			sprite.modulate = Color(2.2, 1.4, 1.4) if _flash > 0.0 else Color.WHITE
	_attack_anim_t = maxf(0.0, _attack_anim_t - delta)
	if stun_t > 0.0:
		stun_t -= delta
		if _attack_anim_t <= 0.0:
			_play_anim("idle")
		return
	var p: Player = world.player
	if p == null or p.dead:
		if _attack_anim_t <= 0.0:
			_play_anim("idle")
		return
	attack_t = maxf(0.0, attack_t - delta)
	var to_player: Vector2 = p.global_position - global_position
	var dist := to_player.length()

	if dist < aggro:
		if dist > attack_range * 0.9:
			global_position += to_player.normalized() * move_speed * delta
			if sprite != null:
				sprite.flip_h = to_player.x < 0.0
			if world != null:
				world.clamp_enemy(self)
			if _attack_anim_t <= 0.0:
				_play_anim("walk")
		elif attack_t <= 0.0:
			attack_t = attack_interval
			_attack_anim_t = 0.35
			_play_anim("attack", true)
			p.take_damage(atk)
		elif _attack_anim_t <= 0.0:
			_play_anim("idle")
	else:
		_wander_t -= delta
		if _wander_t <= 0.0:
			_wander_t = _rng.randf_range(1.5, 3.5)
			_wander_dir = Vector2.RIGHT.rotated(_rng.randf_range(0.0, TAU))
		global_position += _wander_dir * move_speed * 0.35 * delta
		world.clamp_enemy(self)
		if sprite != null and absf(_wander_dir.x) > 0.05:
			sprite.flip_h = _wander_dir.x < 0.0
		if _attack_anim_t <= 0.0:
			_play_anim("walk")


func take_damage(amount: int, is_crit: bool = false) -> int:
	if not alive:
		return 0
	var dmg := maxi(1, amount)
	hp -= dmg
	_flash = 0.16
	if world != null:
		world.spawn_damage_number(global_position + Vector2(0.0, -36.0), dmg, is_crit)
	if hp <= 0.0:
		die()
	else:
		queue_redraw()
	return dmg


func stun(seconds: float) -> void:
	stun_t = maxf(stun_t, seconds)


func die() -> void:
	if not alive:
		return
	alive = false
	stun_t = 0.0
	_attack_anim_t = 0.0
	# toca a animação de morte (tomba/achata e some) antes de sair da cena
	_play_anim("death", true)
	queue_redraw()
	if world != null:
		world.on_enemy_killed(self)
	var tw := create_tween()
	tw.tween_interval(DEATH_TIME)
	tw.tween_callback(queue_free)


func _draw() -> void:
	if not alive:
		return
	if is_boss or hp < max_hp:
		draw_rect(Rect2(-_bar_w * 0.5 - 1.0, _bar_y - 1.0, _bar_w + 2.0, 7.0), Color(0.0, 0.0, 0.0, 0.7))
		var ratio := clampf(hp / max_hp, 0.0, 1.0)
		draw_rect(Rect2(-_bar_w * 0.5, _bar_y, _bar_w * ratio, 5.0), Color(0.85, 0.2, 0.2))
