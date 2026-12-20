class_name Player
extends CharacterBody2D
## Jogador: movimento, atributos, recursos (vida/vigor/mana), habilidades e progressão.

signal stats_changed
signal died

const ItemDB = preload("res://scripts/game/item_db.gd")
const MAX_LEVEL := 20

var world = null
var data: Dictionary = {}
var skills: Array = []
var cooldowns: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]

var level := 1
var xp := 0
var gold := 0
var max_hp := 100
var hp := 100
var max_sp := 100
var sp := 100
var max_mp := 100
var mp := 100
var atk := 10
var defense := 5
var mag := 5
var intel := 5
var sor := 5
var crit := 5.0
var move_speed := 170.0

var touch_move := Vector2.ZERO
var facing := Vector2.DOWN
var attack_cd := 0.0
var shield_hp := 0.0
var shield_t := 0.0
var buff_t := 0.0
var invuln_t := 0.0
var potions := 3
var upgrades := {"atk": 0, "def": 0}
## Mochila (id do item -> quantidade) e itens equipados (slot -> id).
var inventory: Dictionary = {}
var equipment: Dictionary = {"weapon": "", "armor": "", "accessory": ""}
var dead := false

var sprite: AnimatedSprite2D
var _step_t := 0.0
var _attack_anim_t := 0.0
var _combo_window := 0.0
var rng := RandomNumberGenerator.new()


func setup(char_data: Dictionary, saved: Dictionary = {}) -> void:
	data = char_data
	skills = (data.get("habilidades", []) as Array).duplicate(true)
	var up: Dictionary = saved.get("upgrades", {})
	upgrades["atk"] = int(up.get("atk", 0))
	upgrades["def"] = int(up.get("def", 0))
	# mochila e equipamentos salvos (antes de calcular os atributos)
	inventory = {}
	var saved_inv = saved.get("inventory", {})
	if typeof(saved_inv) == TYPE_DICTIONARY:
		for k in saved_inv:
			var item_id := str(k)
			var cnt := int(saved_inv[k])
			if cnt > 0 and ItemDB.has_item(item_id):
				inventory[item_id] = cnt
	equipment = {"weapon": "", "armor": "", "accessory": ""}
	var saved_eq = saved.get("equipment", {})
	if typeof(saved_eq) == TYPE_DICTIONARY:
		for slot in ItemDB.SLOTS:
			var eid := str(saved_eq.get(slot, ""))
			if eid != "" and ItemDB.equip_slot(eid) == slot:
				equipment[slot] = eid
	_apply_base(int(saved.get("level", 1)))
	xp = int(saved.get("xp", 0))
	gold = int(saved.get("gold", 0))
	potions = int(saved.get("potions", 3))
	hp = clampi(int(saved.get("hp", max_hp)), 1, max_hp)
	sp = clampi(int(saved.get("sp", max_sp)), 0, max_sp)
	mp = clampi(int(saved.get("mp", max_mp)), 0, max_mp)

	# animações quadro a quadro (idle, walk, attack, death) geradas a partir do perfil
	if sprite == null:
		_build_sprite()

	# colisão do jogador
	if get_node_or_null("CollisionShape2D") == null:
		var col := CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var shape := CircleShape2D.new()
		shape.radius = 16.0
		col.shape = shape
		add_child(col)


func _build_sprite() -> void:
	var sheet_path := "res://assets/animations/heroes/hero_%02d.png" % int(data.get("id", 1))
	var frames: SpriteFrames
	if ResourceLoader.exists(sheet_path):
		# folha 6x13 (13 animações), célula 96x96, escala 0.72 -> herói com ~69 px
		frames = SpriteAnim.build_sheet_frames(load(sheet_path), Vector2i(96, 96), {}, SpriteAnim.HERO_ROWS)
	else:
		var perfil := str(data.get("perfil", ""))
		frames = SpriteAnim.build_static_frames(load(perfil) if ResourceLoader.exists(perfil) else null)
	sprite = AnimatedSprite2D.new()
	sprite.name = "Anim"
	sprite.sprite_frames = frames
	sprite.animation = "idle"
	sprite.scale = Vector2(0.72, 0.72)
	sprite.play("idle")
	add_child(sprite)


func _play_anim(anim_name: String, restart: bool = false) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if not sprite.sprite_frames.has_animation(anim_name):
		return
	# a morte é final: não volta para idle/walk
	if anim_name != "death" and sprite.animation == "death":
		return
	if restart:
		sprite.play(anim_name)
		sprite.frame = 0
	elif sprite.animation != anim_name or not sprite.is_playing():
		sprite.play(anim_name)


func play_victory() -> void:
	## Toca a animação de vitória em loop, mesmo com a árvore pausada (ecrã de vitória).
	if sprite == null or sprite.sprite_frames == null:
		return
	if not sprite.sprite_frames.has_animation("victory"):
		return
	sprite.process_mode = Node.PROCESS_MODE_ALWAYS
	sprite.play("victory")
	sprite.frame = 0


func _apply_base(lv: int) -> void:
	var s := GameData.stats_for_level(data, lv)
	level = int(s["level"])
	max_hp = int(s["hp"])
	max_sp = int(s["sp"])
	max_mp = int(s["mp"])
	atk = int(s["atk"])
	defense = int(s["def"])
	mag = int(s["mag"])
	intel = int(s["intel"])
	sor = int(s["sor"])
	crit = float(s["crit"])
	move_speed = float(s["speed"])
	# melhorias da loja e equipamentos entram sempre no cálculo (não se perdem ao subir de nível)
	atk += int(upgrades.get("atk", 0))
	defense += int(upgrades.get("def", 0))
	_apply_equipment_bonuses()
	hp = max_hp
	sp = max_sp
	mp = max_mp


func _apply_equipment_bonuses() -> void:
	for slot in ItemDB.SLOTS:
		var eid := str(equipment.get(slot, ""))
		if eid == "":
			continue
		var bonus: Dictionary = ItemDB.equip_bonus(eid)
		for stat_key in bonus:
			var v = bonus[stat_key]
			match str(stat_key):
				"atk":
					atk += int(v)
				"def":
					defense += int(v)
				"hp":
					max_hp += int(v)
				"sp":
					max_sp += int(v)
				"mp":
					max_mp += int(v)
				"mag":
					mag += int(v)
				"intel":
					intel += int(v)
				"sor":
					sor += int(v)
				"crit":
					crit += float(v)
				"speed":
					move_speed += float(v)


func refresh_stats() -> void:
	## Recalcula atributos mantendo a proporção atual de vida, vigor e mana.
	var hp_r := float(hp) / float(maxi(1, max_hp))
	var sp_r := float(sp) / float(maxi(1, max_sp))
	var mp_r := float(mp) / float(maxi(1, max_mp))
	_apply_base(level)
	if not dead:
		hp = clampi(int(round(float(max_hp) * hp_r)), 1, max_hp)
	sp = clampi(int(round(float(max_sp) * sp_r)), 0, max_sp)
	mp = clampi(int(round(float(max_mp) * mp_r)), 0, max_mp)
	stats_changed.emit()


func item_count(id: String) -> int:
	return int(inventory.get(id, 0))


func add_item(id: String, count: int = 1) -> bool:
	if count <= 0 or not ItemDB.has_item(id):
		return false
	inventory[id] = item_count(id) + count
	return true


func remove_item(id: String, count: int = 1) -> bool:
	if count <= 0 or item_count(id) < count:
		return false
	var left := item_count(id) - count
	if left <= 0:
		inventory.erase(id)
	else:
		inventory[id] = left
	return true


func equip_item(id: String) -> bool:
	## Equipa um item da mochila; o item antigo do slot volta para a mochila.
	var slot := ItemDB.equip_slot(id)
	if slot == "" or item_count(id) < 1:
		return false
	remove_item(id, 1)
	var old := str(equipment.get(slot, ""))
	if old != "":
		add_item(old, 1)
	equipment[slot] = id
	refresh_stats()
	return true


func unequip_slot(slot: String) -> bool:
	if not equipment.has(slot) or str(equipment[slot]) == "":
		return false
	var old := str(equipment[slot])
	equipment[slot] = ""
	add_item(old, 1)
	refresh_stats()
	return true


func equipped_count() -> int:
	var n := 0
	for slot in ItemDB.SLOTS:
		if str(equipment.get(slot, "")) != "":
			n += 1
	return n


func can_use_consumable(id: String) -> bool:
	return is_consumable(id) and item_count(id) > 0 and hp < max_hp


func is_consumable(id: String) -> bool:
	return str(ItemDB.get_item(id).get("type", "")) == "potion"


func use_consumable(id: String) -> bool:
	if not is_consumable(id) or item_count(id) < 1:
		return false
	if id == "elixir":
		if hp >= max_hp:
			return false
		remove_item(id, 1)
		heal(max_hp)
		return true
	return false


func get_stats() -> Dictionary:
	return {
		"level": level, "atk": atk, "def": defense, "mag": mag,
		"intel": intel, "sor": sor, "crit": crit,
	}


func _physics_process(delta: float) -> void:
	if dead:
		return
	attack_cd = maxf(0.0, attack_cd - delta)
	_combo_window = maxf(0.0, _combo_window - delta)
	for i in range(cooldowns.size()):
		if cooldowns[i] > 0.0:
			cooldowns[i] = maxf(0.0, cooldowns[i] - delta)
	if shield_t > 0.0:
		shield_t = maxf(0.0, shield_t - delta)
		if shield_t <= 0.0:
			shield_hp = 0.0
	buff_t = maxf(0.0, buff_t - delta)
	invuln_t = maxf(0.0, invuln_t - delta)

	# regeneração de vigor e mana
	sp = minf(max_sp, sp + (5.0 + level * 0.5) * delta)
	mp = minf(max_mp, mp + (5.0 + level * 0.5) * delta)

	# entrada: teclado + gamepad (eixo analógico/D-pad) + joystick virtual de toque
	# Input.get_vector aplica a deadzone (0.25) e devolve magnitude analógica (0..1).
	var raw := Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.25)
	raw += touch_move
	var moving := raw.length() > 0.05
	var strength := clampf(raw.length(), 0.0, 1.0)
	var dir := raw.normalized() if moving else Vector2.ZERO
	if moving:
		facing = dir

	# animação: ataque tem prioridade; depois andar/idle
	_attack_anim_t = maxf(0.0, _attack_anim_t - delta)
	if _attack_anim_t > 0.0:
		pass
	elif moving:
		# com bônus de velocidade o herói corre (linha "run")
		_play_anim("run" if buff_t > 0.0 else "walk")
	else:
		_play_anim("idle")

	var spd := move_speed * (1.25 if buff_t > 0.0 else 1.0)
	velocity = dir * spd * strength
	move_and_slide()

	if world != null:
		global_position.x = clampf(global_position.x, 24.0, world.world_px.x - 24.0)
		global_position.y = clampf(global_position.y, 24.0, world.world_px.y - 24.0)

	if sprite != null:
		sprite.flip_h = facing.x < -0.1

	if dir != Vector2.ZERO:
		_step_t -= delta
		if _step_t <= 0.0:
			_step_t = 0.32
			AudioManager.play_sfx("step")


func gain_xp(amount: int) -> void:
	if dead or amount <= 0:
		return
	xp += amount
	var leveled := false
	while level < MAX_LEVEL and xp >= Combat.xp_to_next(level):
		xp -= Combat.xp_to_next(level)
		level += 1
		_apply_base(level)
		leveled = true
	if leveled and world != null:
		world.on_player_level_up()
		stats_changed.emit()


func heal(amount: int) -> void:
	hp = clampi(hp + amount, 0, max_hp)
	stats_changed.emit()


func take_damage(amount: float) -> int:
	if dead or invuln_t > 0.0:
		return 0
	var dmg := Combat.damage_after_defense(amount, float(defense))
	if shield_hp > 0.0:
		var absorbed := minf(shield_hp, float(dmg))
		shield_hp -= absorbed
		dmg = int(round(float(dmg) - absorbed))
	if dmg <= 0:
		return 0
	hp = maxi(0, hp - dmg)
	stats_changed.emit()
	if world != null:
		world.on_player_hurt(dmg)
	if hp <= 0:
		dead = true
		velocity = Vector2.ZERO
		_play_anim("death", true)
		died.emit()
	elif _attack_anim_t <= 0.0:
		# reação curta de dano (linha "hit")
		_attack_anim_t = 0.18
		_play_anim("hit", true)
	return dmg


func is_unlocked(idx: int) -> bool:
	if idx < 0 or idx >= skills.size():
		return false
	return level >= Combat.skill_unlock_level(skills[idx])


func cast_skill(idx: int) -> bool:
	if dead or world == null:
		return false
	if idx < 0 or idx >= skills.size():
		return false
	var skill: Dictionary = skills[idx]
	if not is_unlocked(idx):
		world.toast_loc("skill_locked")
		AudioManager.play_sfx("ui")
		return false
	if cooldowns[idx] > 0.0:
		return false
	var cost := int(skill.get("custo", 0))
	var tipo := str(skill.get("custo_tipo", "SP"))
	if tipo == "MP":
		if mp < cost:
			world.toast_loc("no_resource")
			AudioManager.play_sfx("ui")
			return false
		mp -= cost
	else:
		if sp < cost:
			world.toast_loc("no_resource")
			AudioManager.play_sfx("ui")
			return false
		sp -= cost
	cooldowns[idx] = Combat.skill_cooldown(skill)
	# animação própria por tipo de habilidade: skill_1..3, ultimate, special
	var slot := int(skill.get("slot", idx + 1))
	var row := "special"
	if slot >= 1 and slot <= 3:
		row = "skill_%d" % slot
	elif slot == 8 or str(skill.get("tipo", "")) == "Ultimate":
		row = "ultimate"
	_attack_anim_t = 0.42 if row == "ultimate" else 0.32
	_play_anim(row, true)
	world.execute_skill(skill, idx)
	stats_changed.emit()
	return true


func basic_attack() -> void:
	if dead or world == null or attack_cd > 0.0:
		return
	attack_cd = 0.40
	_attack_anim_t = 0.40
	# ataque repetido dentro da janela de combo usa a linha "attack_combo"
	_play_anim("attack_combo" if _combo_window > 0.0 else "attack", true)
	_combo_window = 0.45
	var dmg := Combat.basic_damage(get_stats())
	var is_crit := Combat.roll_crit(crit, rng.randf())
	if is_crit:
		dmg = int(round(dmg * Combat.CRIT_MULTIPLIER))
	world.player_basic_attack(dmg, is_crit)


func use_potion() -> void:
	if dead:
		return
	if potions <= 0:
		world.toast_loc("no_potion")
		AudioManager.play_sfx("ui")
		return
	potions -= 1
	heal(int(round(max_hp * 0.45)))
	world.toast_loc("potion_used")
	AudioManager.play_sfx("coin")
	stats_changed.emit()
