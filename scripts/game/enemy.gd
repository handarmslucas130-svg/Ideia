class_name Enemy
extends Node2D
## Inimigo com IA simples (vagar, perseguir, atacar por contato) e animações
## (idle, walk, run, attack, special_attack, hit, stun, death, spawn;
## chefes/dragão têm 15 linhas com intro, windup, special_a, phase, fury, special_death).

## Célula da folha de animação (6 colunas) por tipo.
const ANIM_CELL := {
	"slime": 96, "wolf": 96, "skeleton": 96, "goblin": 96, "orc": 96, "zombie": 96,
	"spider": 96, "wraith": 96, "corrupted_knight": 96,
	"troll": 160, "golem": 160, "demon": 160, "dragon": 160,
	"ice_elemental": 160, "fire_elemental": 160, "boss": 160,
}
const ANIM_FPS := {"idle": 5.0, "walk": 10.0, "attack": 14.0, "death": 9.0}
const DEATH_TIME := 0.62
## Tipos que usam a folha de chefe (15 linhas).
const BOSS_SHEET_KINDS := ["boss", "dragon"]
## Tipos com ataque especial: multiplicador de dano do golpe especial.
const SPECIAL_MULT := {
	"boss": 1.7, "dragon": 1.8, "troll": 1.6, "golem": 1.6, "demon": 1.6,
	"spider": 1.4, "orc": 1.5, "corrupted_knight": 1.5, "ice_elemental": 1.5, "fire_elemental": 1.5,
}
## Tipos que usam a linha "run" ao perseguir (mais rápidos).
const RUN_KINDS := ["wolf", "spider", "demon", "wraith", "fire_elemental"]
## Tint de paleta por bioma para monstros repetidos em varios biomas
## (mesma folha, cor diferente). Chave: tipo -> bioma -> cor multiplicada.
const BIOME_TINTS := {
	"slime": {
		"plains": Color(1.14, 1.00, 0.84),
		"swamp": Color(1.16, 1.14, 0.46),
	},
	"wolf": {
		"plains": Color(1.14, 1.00, 0.84),
		"forest": Color(0.58, 1.28, 0.72),
		"frozen": Color(0.64, 1.08, 1.32),
	},
	"goblin": {
		"plains": Color(1.14, 1.00, 0.84),
		"forest": Color(0.58, 1.28, 0.72),
		"cave": Color(0.68, 0.86, 1.30),
	},
	"spider": {
		"forest": Color(0.58, 1.28, 0.72),
		"cave": Color(0.68, 0.86, 1.30),
		"swamp": Color(1.16, 1.14, 0.46),
	},
	"skeleton": {
		"dungeon": Color(0.72, 1.02, 1.22),
		"graveyard": Color(0.78, 1.26, 0.86),
		"ruins": Color(1.28, 0.96, 0.60),
		"castle": Color(1.36, 0.78, 0.88),
	},
	"zombie": {
		"dungeon": Color(0.72, 1.02, 1.22),
		"graveyard": Color(0.78, 1.26, 0.86),
		"swamp": Color(1.16, 1.14, 0.46),
	},
	"corrupted_knight": {
		"dungeon": Color(0.72, 1.02, 1.22),
		"ruins": Color(1.28, 0.96, 0.60),
		"castle": Color(1.36, 0.78, 0.88),
		"shadow": Color(0.94, 0.72, 1.36),
	},
	"wraith": {
		"graveyard": Color(0.78, 1.26, 0.86),
		"shadow": Color(0.94, 0.72, 1.36),
	},
	"golem": {
		"cave": Color(0.68, 0.86, 1.30),
		"ruins": Color(1.28, 0.96, 0.60),
	},
	"troll": {
		"frozen": Color(0.64, 1.08, 1.32),
		"boss": Color(1.30, 0.74, 1.12),
	},
	"demon": {
		"volcanic": Color(1.36, 0.94, 0.55),
		"shadow": Color(0.94, 0.72, 1.36),
	},
	"dragon": {
		"volcanic": Color(1.36, 0.94, 0.55),
		"boss": Color(1.30, 0.74, 1.12),
	},
}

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
var rarity := "normal"  # normal | elite | rare (mais vida, ataque e recompensa)
var enemy_level := 1
var sprite: AnimatedSprite2D
var _boss_sheet := false
var _special_cd := 0.0
var _special_lock_t := 0.0
var _phase_done := false
var _attack_anim_t := 0.0
var _spawn_anim_t := 0.0
var _flash := 0.0
var _tint := Color.WHITE
var _wander_dir := Vector2.ZERO
var _wander_t := 0.0
var _rng := RandomNumberGenerator.new()
var _bar_w := 34.0
var _bar_y := -34.0


func setup(kind_name: String, lvl: int, biome_name: String = "", rarity_name: String = "normal") -> void:
	kind = kind_name
	enemy_level = maxi(1, lvl)
	is_boss = kind == "boss"
	_boss_sheet = BOSS_SHEET_KINDS.has(kind)
	rarity = rarity_name if rarity_name in ["elite", "rare"] else "normal"
	_tint = _biome_tint(biome_name)
	if rarity == "elite":
		_tint = _tint * Color(1.22, 1.08, 0.78)
	elif rarity == "rare":
		_tint = _tint * Color(1.12, 0.88, 1.35)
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
		"goblin":
			display_name = "Goblin"
			max_hp = 28.0 + 7.0 * enemy_level
			atk = 6.0 + 1.4 * enemy_level
			move_speed = 78.0 + enemy_level * 2.0
			xp_reward = 12 + 2 * enemy_level
			gold_reward = 3 + enemy_level
			attack_interval = 0.95
		"orc":
			display_name = "Orc"
			max_hp = 68.0 + 13.0 * enemy_level
			atk = 13.0 + 2.2 * enemy_level
			move_speed = 74.0 + enemy_level * 2.0
			xp_reward = 30 + 4 * enemy_level
			gold_reward = 9 + enemy_level
			attack_interval = 1.25
			aggro = 380.0
		"zombie":
			display_name = "Zumbi"
			max_hp = 78.0 + 12.0 * enemy_level
			atk = 11.0 + 1.8 * enemy_level
			move_speed = 46.0 + enemy_level * 1.5
			xp_reward = 26 + 3 * enemy_level
			gold_reward = 6 + enemy_level
			attack_interval = 1.35
			aggro = 300.0
		"spider":
			display_name = "Aranha Gigante"
			max_hp = 40.0 + 8.0 * enemy_level
			atk = 9.0 + 1.7 * enemy_level
			move_speed = 124.0 + enemy_level * 2.5
			xp_reward = 24 + 3 * enemy_level
			gold_reward = 6 + enemy_level
			attack_interval = 0.9
			aggro = 380.0
		"troll":
			display_name = "Troll"
			max_hp = 140.0 + 22.0 * enemy_level
			atk = 20.0 + 3.0 * enemy_level
			move_speed = 66.0 + enemy_level * 1.5
			xp_reward = 60 + 6 * enemy_level
			gold_reward = 18 + enemy_level * 2
			attack_interval = 1.5
			aggro = 360.0
			attack_range = 58.0
		"golem":
			display_name = "Golem de Pedra"
			max_hp = 160.0 + 26.0 * enemy_level
			atk = 18.0 + 2.8 * enemy_level
			move_speed = 50.0 + enemy_level * 1.2
			xp_reward = 70 + 7 * enemy_level
			gold_reward = 22 + enemy_level * 2
			attack_interval = 1.6
			aggro = 320.0
			attack_range = 56.0
		"demon":
			display_name = "Demônio"
			max_hp = 110.0 + 18.0 * enemy_level
			atk = 19.0 + 2.8 * enemy_level
			move_speed = 92.0 + enemy_level * 2.0
			xp_reward = 58 + 6 * enemy_level
			gold_reward = 18 + enemy_level * 2
			attack_interval = 1.15
			aggro = 420.0
			attack_range = 52.0
		"dragon":
			display_name = "Dragão Jovem"
			max_hp = 420.0 + 40.0 * enemy_level
			atk = 30.0 + 3.2 * enemy_level
			move_speed = 88.0
			xp_reward = 180 + 15 * enemy_level
			gold_reward = 90 + enemy_level * 6
			attack_interval = 1.3
			aggro = 520.0
			attack_range = 78.0
			_bar_w = 104.0
			_bar_y = -92.0
		"ice_elemental":
			display_name = "Elemental do Gelo"
			max_hp = 70.0 + 12.0 * enemy_level
			atk = 13.0 + 2.2 * enemy_level
			move_speed = 64.0 + enemy_level * 1.6
			xp_reward = 34 + 4 * enemy_level
			gold_reward = 9 + enemy_level
			attack_interval = 1.3
			aggro = 360.0
			attack_range = 52.0
		"fire_elemental":
			display_name = "Elemental do Fogo"
			max_hp = 62.0 + 11.0 * enemy_level
			atk = 15.0 + 2.4 * enemy_level
			move_speed = 86.0 + enemy_level * 2.0
			xp_reward = 34 + 4 * enemy_level
			gold_reward = 9 + enemy_level
			attack_interval = 1.1
			aggro = 380.0
			attack_range = 50.0
		"wraith":
			display_name = "Espectro"
			max_hp = 56.0 + 9.0 * enemy_level
			atk = 14.0 + 2.3 * enemy_level
			move_speed = 104.0 + enemy_level * 2.0
			xp_reward = 32 + 4 * enemy_level
			gold_reward = 8 + enemy_level
			attack_interval = 1.05
			aggro = 400.0
		"corrupted_knight":
			display_name = "Cavaleiro Corrompido"
			max_hp = 96.0 + 16.0 * enemy_level
			atk = 17.0 + 2.6 * enemy_level
			move_speed = 82.0 + enemy_level * 1.8
			xp_reward = 48 + 5 * enemy_level
			gold_reward = 14 + enemy_level * 2
			attack_interval = 1.2
			aggro = 380.0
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
	# raridade: inimigos elite e raros são mais fortes e dão mais recompensa
	if rarity == "elite":
		max_hp *= 1.5
		atk *= 1.25
		xp_reward = int(round(float(xp_reward) * 1.6))
		gold_reward = int(round(float(gold_reward) * 1.8))
	elif rarity == "rare":
		max_hp *= 2.2
		atk *= 1.5
		xp_reward = int(round(float(xp_reward) * 2.2))
		gold_reward = int(round(float(gold_reward) * 2.5))
	hp = max_hp
	_special_cd = attack_interval * 2.5 if SPECIAL_MULT.has(kind) else 0.0

	if sprite == null:
		var sheet_path := "res://assets/animations/enemies/%s.png" % kind
		var frames: SpriteFrames
		if ResourceLoader.exists(sheet_path):
			var cell := int(ANIM_CELL.get(kind, 96))
			var rows: Array = SpriteAnim.BOSS_ROWS if _boss_sheet else SpriteAnim.MONSTER_ROWS
			frames = SpriteAnim.build_sheet_frames(load(sheet_path), Vector2i(cell, cell), ANIM_FPS, rows)
		else:
			var tex_path := "res://assets/sprites/enemies/%s.png" % kind
			frames = SpriteAnim.build_static_frames(load(tex_path) if ResourceLoader.exists(tex_path) else null)
		sprite = AnimatedSprite2D.new()
		sprite.name = "Anim"
		sprite.sprite_frames = frames
		if _boss_sheet and frames.has_animation("intro"):
			sprite.animation = "intro"
			sprite.play("intro")
			_spawn_anim_t = 0.7
			_special_lock_t = 0.65
		elif frames.has_animation("spawn"):
			sprite.animation = "spawn"
			sprite.play("spawn")
			_spawn_anim_t = 0.4
		else:
			sprite.animation = "idle"
			sprite.play("idle")
		if is_boss and not ResourceLoader.exists(sheet_path):
			sprite.scale = Vector2(1.6, 1.6)
		if rarity == "elite" and not _boss_sheet:
			sprite.scale *= 1.18
		elif rarity == "rare" and not _boss_sheet:
			sprite.scale *= 1.32
		add_child(sprite)
	if sprite != null:
		sprite.modulate = _tint
	z_index = 1
	queue_redraw()


func _biome_tint(biome_name: String) -> Color:
	if biome_name.is_empty():
		return Color.WHITE
	var kind_tints: Dictionary = BIOME_TINTS.get(kind, {})
	var c = kind_tints.get(biome_name, Color.WHITE)
	return c if c is Color else Color.WHITE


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
			sprite.modulate = _tint * Color(2.2, 1.4, 1.4) if _flash > 0.0 else _tint
	_attack_anim_t = maxf(0.0, _attack_anim_t - delta)
	_spawn_anim_t = maxf(0.0, _spawn_anim_t - delta)
	_special_cd = maxf(0.0, _special_cd - delta)
	if _special_lock_t > 0.0:
		_special_lock_t -= delta
		return
	if stun_t > 0.0:
		stun_t -= delta
		if _attack_anim_t <= 0.0:
			_play_anim("stun")
		return
	var p: Player = world.player
	if p == null or p.dead:
		if _attack_anim_t <= 0.0:
			_play_anim("spawn" if _spawn_anim_t > 0.0 else "idle")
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
				if _spawn_anim_t > 0.0:
					_play_anim("spawn")
				elif RUN_KINDS.has(kind):
					_play_anim("run")
				else:
					_play_anim("walk")
		elif _special_cd <= 0.0 and SPECIAL_MULT.has(kind):
			# golpe especial: mais lento, alcance maior e dano ampliado
			_special_cd = attack_interval * 4.0
			attack_t = maxf(attack_t, attack_interval * 1.15)
			_attack_anim_t = 0.55
			_special_lock_t = 0.42
			_play_anim("special_a" if _boss_sheet else "special_attack", true)
			if world != null:
				world.start_shake(3.0, 0.14)
			p.take_damage(atk * float(SPECIAL_MULT.get(kind, 1.5)))
			if _spawn_anim_t > 0.0:
				_spawn_anim_t = 0.0
		elif attack_t <= 0.0:
			attack_t = attack_interval
			_attack_anim_t = 0.35
			_play_anim("attack", true)
			p.take_damage(atk)
			if _spawn_anim_t > 0.0:
				_spawn_anim_t = 0.0
		elif _attack_anim_t <= 0.0:
			_play_anim("spawn" if _spawn_anim_t > 0.0 else "idle")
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
			_play_anim("spawn" if _spawn_anim_t > 0.0 else "walk")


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
		# animação de receber dano (não interrompe stun nem ataque especial em curso)
		if stun_t <= 0.0 and _special_lock_t <= 0.0:
			_attack_anim_t = maxf(_attack_anim_t, 0.16)
			_play_anim("hit", true)
		# chefe: ao chegar a 50% da vida, entra em fúria (mudança de fase)
		if is_boss and not _phase_done and hp <= max_hp * 0.5:
			_phase_done = true
			atk *= 1.25
			move_speed *= 1.2
			aggro *= 1.4
			_special_cd = 0.0
			_special_lock_t = 0.7
			_attack_anim_t = 0.7
			_play_anim("fury", true)
			if world != null:
				world.start_shake(6.0, 0.3)
				world._spawn_fx_ring(global_position, 160.0, Color(0.72, 0.32, 0.95, 0.9), 0.45)
				world.spawn_particles(global_position, 22, Color(0.72, 0.32, 0.95), 190.0, 0.5)
		queue_redraw()
	return dmg


func stun(seconds: float) -> void:
	stun_t = maxf(stun_t, seconds)
	if alive and sprite != null:
		_attack_anim_t = 0.0
		_play_anim("stun", true)


func die() -> void:
	if not alive:
		return
	alive = false
	stun_t = 0.0
	_attack_anim_t = 0.0
	_special_lock_t = 0.0
	# toca a animação de morte (tomba/achata e some) antes de sair da cena
	if _boss_sheet and sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation("special_death"):
		_play_anim("special_death", true)
	else:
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
