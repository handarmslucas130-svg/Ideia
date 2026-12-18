extends CharacterBody2D

var move_input := Vector2.ZERO
var speed := 120.0
var animation_timer := 0.0

# Combat variables
var hp := 100.0
var max_hp := 100.0
var gold := 0
var experience := 0
var level := 1
var xp_to_next_level := 100

# Interaction
var interaction_area: Area2D
var sprite: Sprite2D
var _textures: Dictionary = {}
var _idle_key := "down"

# Skill system
var skill_points := 0
var available_skills := []

func _ready() -> void:
	interaction_area = Area2D.new()
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 48.0
	shape.shape = circle
	interaction_area.add_child(shape)
	add_child(interaction_area)
	
	# sprite with 8-dir frames (4 cardinal + diagonals reuse)
	sprite = Sprite2D.new()
	sprite.scale = Vector2.ONE * 0.5
	add_child(sprite)
	_textures = {
		"down": load("res://assets/generated/knight_down.png"),
		"up": load("res://assets/generated/knight_up.png"),
		"left": load("res://assets/generated/knight_left.png"),
		"right": load("res://assets/generated/knight_right.png"),
		"down_left": load("res://assets/generated/knight_down_left.png"),
		"down_right": load("res://assets/generated/knight_down_right.png"),
		"up_left": load("res://assets/generated/knight_up_left.png"),
		"up_right": load("res://assets/generated/knight_up_right.png"),
	}
	_idle_key = "down"
	sprite.texture = _textures[_idle_key]

# === GAME LOOP - Physics Process ===
func _physics_process(delta: float) -> void:
	# Movement
	velocity = move_input.normalized() * speed if move_input.length() > 0.01 else Vector2.ZERO
	move_and_slide()
	_update_sprite_dir(velocity)
	
	# Animation timer
	animation_timer += delta
	if animation_timer > 0.15:
		animation_timer = 0.0
		_update_animation_frame()

# === COMBAT & PROGRESSION ===
func take_damage(amount: float) -> void:
	hp -= amount
	hp = max(hp, 0)
	if hp <= 0:
		die()

func die() -> void:
	print("Player defeated...")
	get_tree().change_scene_to_file("res://scenes/UI/game_over.tscn")

func heal(amount: float) -> void:
	hp += amount
	hp = min(hp, max_hp)
	print("Healed for", amount, "HP")

func gain_experience(amount: int) -> void:
	experience += amount
	check_level_up()

func check_level_up() -> void:
	while experience >= xp_to_next_level:
		experience -= xp_to_next_level
		level += 1
		xp_to_next_level = int(xp_to_next_level * 1.5)
		skill_points += 1
		print("Level up! Now level", level, "- Skill points:", skill_points)
		# Could grant new abilities here

func add_gold(amount: int) -> void:
	gold += amount
	print("Gained", amount, "gold. Total:", gold)

func can_use_skill(skill_name: String) -> bool:
	return skill_points > 0 and skill_name in available_skills

func use_skill(skill_name: String) -> void:
	if can_use_skill(skill_name):
		skill_points -= 1
		print("Used skill:", skill_name)
		# Execute skill effect
		return
	print("Cannot use skill:", skill_name)

# === INPUT & INTERACTION ===
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and not is_ui_overridden():
		interact()

func set_move_input(direction: Vector2) -> void:
	move_input = direction

func interact() -> void:
	if interaction_area == null:
		return
	for area in interaction_area.get_overlapping_areas():
		if area.has_method("interact"):
			area.interact()
			return
		if area.is_in_group("interactable"):
			print("Interacted with", area.name)
			var hud = get_tree().get_first_node_in_group("hud")
			if hud and hud.has_method("add_xp"):
				hud.add_xp(50)
				print("Reward: +50 XP")
			return

# === SPRITE ANIMATION ===
func _update_sprite_dir(vel: Vector2) -> void:
	if vel.length() < 0.01:
		if sprite and _textures.has(_idle_key):
			sprite.texture = _textures[_idle_key]
		return
	var dir := "down"
	if abs(vel.y) >= abs(vel.x) and abs(vel.x) < 0.3 * abs(vel.y):
		dir = "down" if vel.y > 0 else "up"
	elif abs(vel.x) >= abs(vel.y) and abs(vel.y) < 0.3 * abs(vel.x):
		dir = "right" if vel.x > 0 else "left"
	else:
		if vel.y > 0:
			dir = "down_right" if vel.x > 0 else "down_left"
		else:
			dir = "up_right" if vel.x > 0 else "up_left"
	if _textures.has(dir) and sprite:
		sprite.texture = _textures[dir]
		_idle_key = dir

func _update_animation_frame() -> void:
	# Simple animation update - can be expanded
	pass

func attack() -> void:
	# Basic attack - deals damage in front of player
	var attack_area = Area2D.new()
	attack_area.position = global_position + Vector2(0, -50) # Above player
	var collision := CollisionShape2D.new()
	collision.shape = CircleShape2D.new()
	collision.shape.radius = 60.0
	attack_area.add_child(collision)
	get_tree().root.add_child(attack_area)
	
	# Detect enemies in range
	var enemies = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		if enemy.global_position.distance_to(attack_area.global_position) < 60.0:
			enemy.take_damage(20.0)
			gain_experience(10)
	
	# Remove attack area after short time
	get_tree().create_timer(0.5).connect(() -> attack_area.queue_free())

func jump() -> void:
	# Placeholder - could add jump mechanics
	pass

func start_mining() -> void:
	interact() # Mining uses interact

func stop_mining() -> void:
	pass

func use_potion() -> void:
	if hp < max_hp:
		heal(30)
		print("Used potion")
	else:
		print("HP full")

func start_defending() -> void:
	# Reduce damage taken temporarily
	pass

func stop_defending() -> void:
	pass