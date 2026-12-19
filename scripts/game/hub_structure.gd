class_name HubStructure
extends Node2D
## Estrutura interativa da praça central (torre, arena, portal, salões, etc.).
## Componente reutilizável: arte, colisão, placa, animação e indicador de interação.

var structure_id := ""
var title := ""
var description := ""
var interact_pos := Vector2.ZERO
var interact_radius := 104.0
var art_size := Vector2.ZERO
var footprint := Rect2()
var is_near := false

var _body: StaticBody2D = null
var _prompt: Node2D = null
var _prompt_panel: PanelContainer = null
var _prompt_title: Label = null
var _prompt_desc: Label = null
var _animated: Array = []
var _t := 0.0
var _prompt_alpha := 0.0
var _prompt_base_y := 0.0


func configure(def: Dictionary, world_pos: Vector2) -> void:
	structure_id = str(def.get("id", ""))
	title = str(def.get("title", ""))
	description = str(def.get("desc", ""))
	position = world_pos
	z_index = 1
	interact_radius = float(def.get("interact_radius", 104.0))

	var tex_path := str(def.get("texture", ""))
	var spr := Sprite2D.new()
	spr.name = "StructureSprite"
	if ResourceLoader.exists(tex_path):
		spr.texture = load(tex_path)
	art_size = spr.texture.get_size() if spr.texture != null else Vector2(96, 96)
	spr.position = Vector2.ZERO
	add_child(spr)

	# corpo físico na base da construção
	var hit_offset: Vector2 = def.get("hit_offset", Vector2(0, 60))
	var hit_radius := float(def.get("hit_radius", 44.0))
	_body = StaticBody2D.new()
	_body.name = "StructureCollision"
	_body.position = hit_offset
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = hit_radius
	col.shape = shape
	_body.add_child(col)
	add_child(_body)

	interact_pos = world_pos + (def.get("interact_offset", Vector2(0, 84)) as Vector2)
	var body_rect := Rect2(hit_offset - Vector2(hit_radius, hit_radius), Vector2(hit_radius * 2.0, hit_radius * 2.0))
	footprint = Rect2(world_pos + body_rect.position, body_rect.size)

	# placa de identificação (asset próprio por estrutura)
	var sign_id := str(def.get("sign", structure_id))
	var sign_path := "res://assets/sprites/structures/sign_%s.png" % sign_id
	var sign_off: Vector2 = def.get("sign_offset", Vector2(86, 92))
	if ResourceLoader.exists(sign_path):
		var sign_spr := Sprite2D.new()
		sign_spr.name = "Sign"
		sign_spr.texture = load(sign_path)
		sign_spr.position = sign_off
		add_child(sign_spr)
	# nome visível junto à placa
	var lbl := Label.new()
	lbl.name = "NameLabel"
	lbl.text = title
	lbl.position = sign_off + Vector2(-84.0, 28.0)
	lbl.size = Vector2(168.0, 20.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03))
	lbl.add_theme_constant_override("outline_size", 5)
	add_child(lbl)

	# portal mágico: orbe animada + partículas de energia
	if bool(def.get("portal", false)):
		var orb := Sprite2D.new()
		orb.name = "PortalEnergy"
		var orb_path := "res://assets/sprites/structures/portal_energy.png"
		if ResourceLoader.exists(orb_path):
			orb.texture = load(orb_path)
		orb.position = Vector2(0, -24)
		orb.z_index = 2
		add_child(orb)
		_animated.append({"node": orb, "kind": "portal", "base_scale": 0.92, "base_pos": orb.position})
		_add_particles(Vector2(0, -24), Color(0.72, 0.92, 1.0, 0.95), 18, 48.0, 1.9, 10.0, 34.0)
	# braseiro do pós-jogo: chama e fagulhas violetas
	if bool(def.get("flame", false)):
		_add_particles(Vector2(0, -46), Color(0.82, 0.55, 1.0, 0.95), 14, 26.0, 1.5, 14.0, 42.0)
	# cristais do portal ou da oficina: pulso suave
	if bool(def.get("pulse", false)):
		var glow := Sprite2D.new()
		glow.name = "MagicPulse"
		var orb_path := "res://assets/sprites/structures/portal_spark.png"
		if ResourceLoader.exists(orb_path):
			glow.texture = load(orb_path)
		glow.position = Vector2(0, -12)
		glow.modulate = Color(0.75, 0.95, 1.0, 0.9)
		add_child(glow)
		_animated.append({"node": glow, "kind": "pulse", "base_scale": 0.55, "base_pos": glow.position})

	_build_prompt(def)


func _add_particles(pos: Vector2, color: Color, amount: int, spread_radius: float, lifetime: float, vmin: float, vmax: float) -> void:
	var spark_path := "res://assets/sprites/structures/portal_spark.png"
	if not ResourceLoader.exists(spark_path):
		return
	var p := CPUParticles2D.new()
	p.name = "MagicParticles"
	p.texture = load(spark_path)
	p.position = pos
	p.z_index = 3
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = lifetime
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = spread_radius
	p.direction = Vector2(0, -1)
	p.spread = 55.0
	p.gravity = Vector2(0, -14)
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.62
	p.color = color
	add_child(p)


func _build_prompt(def: Dictionary) -> void:
	_prompt = Node2D.new()
	_prompt.name = "InteractPrompt"
	_prompt.z_index = 30
	_prompt.z_as_relative = false
	var prompt_off: Vector2 = def.get("prompt_offset", Vector2(0, -24))
	_prompt_base_y = prompt_off.y
	_prompt.position = prompt_off
	add_child(_prompt)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.name = "PromptPanel"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.06, 0.05, 0.94)
	sb.border_color = Color(0.95, 0.78, 0.4, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(8)
	_prompt_panel.add_theme_stylebox_override("panel", sb)
	_prompt_panel.custom_minimum_size = Vector2(228, 0)
	_prompt_panel.position = Vector2(-114, -52)
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.add_child(_prompt_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_child(v)

	_prompt_title = Label.new()
	_prompt_title.name = "PromptTitle"
	_prompt_title.text = "[E] " + title
	_prompt_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_title.add_theme_font_size_override("font_size", 15)
	_prompt_title.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	_prompt_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_prompt_title)

	_prompt_desc = Label.new()
	_prompt_desc.name = "PromptDescription"
	_prompt_desc.text = description
	_prompt_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt_desc.custom_minimum_size = Vector2(212, 0)
	_prompt_desc.add_theme_font_size_override("font_size", 11)
	_prompt_desc.add_theme_color_override("font_color", Color(0.9, 0.88, 0.82))
	_prompt_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_prompt_desc)

	_prompt_panel.modulate.a = 0.0
	_prompt.visible = false


func set_near(near: bool) -> void:
	if is_near == near:
		return
	is_near = near
	if near:
		_prompt.visible = true


func is_animating() -> bool:
	return not _animated.is_empty()


func _process(delta: float) -> void:
	_t += delta
	for item in _animated:
		var node = item.get("node")
		if node == null or not is_instance_valid(node):
			continue
		var kind := str(item.get("kind", ""))
		var base_scale := float(item.get("base_scale", 1.0))
		if kind == "portal":
			node.rotation += delta * 1.15
			var s := base_scale * (1.0 + 0.07 * sin(_t * 3.2))
			node.scale = Vector2(s, s)
			node.modulate.a = 0.88 + 0.12 * sin(_t * 4.0)
		elif kind == "pulse":
			var s2 := base_scale * (1.0 + 0.35 * sin(_t * 2.6))
			node.scale = Vector2(s2, s2)
			node.modulate.a = 0.65 + 0.3 * sin(_t * 2.6)
	# indicador de interação: aparece ao aproximar e flutua de leve
	var target_alpha := 1.0 if is_near and _prompt.visible else 0.0
	_prompt_alpha = move_toward(_prompt_alpha, target_alpha, delta * 6.0)
	if _prompt_panel != null:
		_prompt_panel.modulate.a = _prompt_alpha
		_prompt.position.y = _prompt_base_y + sin(_t * 3.0) * 3.0
	if _prompt.visible and _prompt_alpha <= 0.001 and not is_near:
		_prompt.visible = false
