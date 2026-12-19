class_name SkillVfx
extends Node2D
## Efeito visual de uma habilidade (one-shot). Desenha em _draw() com formas
## próprias por elemento/estilo, parte do perfil de VfxLibrary, aplica o efeito
## de jogo no instante do impacto (on_impact) e liberta-se no fim.
## Sem texturas: baixo uso de memória e nenhum draw call de imagem.

const PRE_EMIT_STYLES := ["shield", "heal", "aura", "dash", "summon"]

var profile: Dictionary = {}
var origin_pos := Vector2.ZERO
var on_impact: Callable
var host: Node = null
var t := 0.0
var duration := 0.7
var impact_time := 0.25
var impacted := false
var finished := false

var _tf := Vector2.ZERO
var _facing := Vector2.DOWN
var _rng := RandomNumberGenerator.new()
var _parts: Array = []
var _zig: Array = []
var _col := Color.WHITE
var _col2 := Color.WHITE
var _R := 100.0
var _sz := 1.0
var _count := 4
var _variant := 0
var _spin := 200.0
var _shape := "burst"
var _style := "cast"


func setup(prof: Dictionary, _origin: Vector2, target: Vector2, facing: Vector2, callback: Callable) -> void:
	profile = prof
	on_impact = callback
	_rng.seed = int(prof.get("seed", 1))
	_col = prof.get("color", Color(0.9, 0.9, 1.0))
	_col2 = prof.get("color2", Color(1, 1, 1))
	_R = float(prof.get("radius", 100.0))
	_sz = float(prof.get("size", 1.0))
	_count = int(prof.get("count", 4))
	_variant = int(prof.get("variant", 0))
	_spin = float(prof.get("spin", 200.0))
	duration = maxf(0.25, float(prof.get("duration", 0.7)))
	impact_time = clampf(float(prof.get("impact_time", duration * 0.35)), 0.05, duration - 0.05)
	_shape = str(prof.get("shape", "burst"))
	_style = str(prof.get("style", "cast"))
	_tf = target - origin_pos
	var fl := facing.normalized() if facing.length() > 0.1 else Vector2.DOWN
	_facing = fl
	_build_zig()
	if PRE_EMIT_STYLES.has(_shape):
		_emit(9)
	queue_redraw()


func force_impact() -> void:
	## Usado quando o limite de VFX simultâneos é atingido: aplica já o efeito.
	if not impacted:
		_do_impact()
	finished = true


func _do_impact() -> void:
	impacted = true
	t = maxf(t, impact_time)
	if not PRE_EMIT_STYLES.has(_shape):
		_emit(12 if _style == "cast" else 9)
	if profile.has("sound"):
		AudioManager.play_sfx(str(profile.sound), float(profile.get("pitch", 1.0)))
	if on_impact.is_valid():
		var cb := on_impact
		on_impact = Callable()
		cb.call()


func _process(delta: float) -> void:
	if finished:
		return
	t += delta
	if not impacted and t >= impact_time:
		_do_impact()
	for p in _parts:
		p["life"] = float(p["life"]) - delta
		p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
		p["vel"] = (p["vel"] as Vector2) * 0.94
	var keep: Array = []
	for p in _parts:
		if float(p["life"]) > 0.0:
			keep.append(p)
	_parts = keep
	if t >= duration:
		finished = true
		queue_free()
		return
	queue_redraw()


func _a(c: Color, alpha: float) -> Color:
	return Color(c.r, c.g, c.b, clampf(alpha, 0.0, 1.0))


func _is_dano() -> bool:
	return _style == "cast" and str(profile.get("tipo", "")) == "Dano"


func _focus() -> Vector2:
	if _is_dano() and not ["whirl", "runes", "domain"].has(_shape):
		return _tf if _tf.length() > 1.0 else _facing * minf(90.0, _R * 0.8)
	return Vector2.ZERO


func _build_zig() -> void:
	# deslocamentos perpendiculares para os raios (bolts): determinísticos
	for i in 7:
		_zig.append(_rng.randf_range(-1.0, 1.0))


func _emit(amount: int) -> void:
	_emit_at(_focus(), amount)


func _emit_at(center: Vector2, amount: int) -> void:
	var total := mini(amount, 10)
	var speed := _R * 1.6
	for i in total:
		var ang := _rng.randf_range(0.0, TAU)
		var dist := _R * _rng.randf_range(0.08, 0.42)
		var vel := Vector2.RIGHT.rotated(ang) * speed * _rng.randf_range(0.35, 1.0)
		var kind := 0
		if _style == "heal":
			kind = 2
			vel = Vector2(_rng.randf_range(-24.0, 24.0), -_rng.randf_range(70.0, 150.0))
			dist = _R * _rng.randf_range(0.1, 0.55)
		elif _variant == 1:
			kind = 1
		elif _variant == 2 and i % 3 == 0:
			kind = 2
		_parts.append({
			"pos": center + Vector2.RIGHT.rotated(ang) * dist,
			"vel": vel,
			"life": _rng.randf_range(0.28, 0.55),
			"max": 0.55,
			"size": _rng.randf_range(1.6, 3.6) * _sz,
			"color": _col2 if i % 2 == 0 else _col,
			"kind": kind,
		})


func _draw() -> void:
	if profile.is_empty():
		return
	var k := clampf(t / duration, 0.0, 1.0)
	var pre := clampf(t / impact_time, 0.0, 1.0)
	var since := clampf((t - impact_time) / maxf(0.01, duration - impact_time), 0.0, 1.0)
	var fade := 1.0 - smoothstep(0.55, 1.0, k)
	match _shape:
		"slash": _draw_slash(pre, since, fade)
		"thrust": _draw_thrust(pre, since, fade)
		"whirl": _draw_whirl(k, pre, since, fade)
		"wave": _draw_wave(pre, since, fade)
		"ring": _draw_ring(pre, since, fade)
		"burst": _draw_burst(pre, since, fade)
		"pillar": _draw_pillar(pre, since, fade)
		"projectile": _draw_projectile(pre, since, fade)
		"bolts": _draw_bolts(pre, since, fade)
		"shards": _draw_shards(pre, since, fade)
		"meteor": _draw_meteor(pre, since, fade)
		"runes": _draw_runes(k, pre, since, fade)
		"rays": _draw_rays(pre, since, fade)
		"vines": _draw_vines(pre, since, fade)
		"heal": _draw_heal(k, pre, since, fade)
		"aura": _draw_aura(k, pre, since, fade)
		"shield": _draw_shield(k, pre, since, fade)
		"dash": _draw_dash(pre, since, fade)
		"summon": _draw_summon(k, pre, since, fade)
		"drain": _draw_drain(pre, since, fade)
		"domain": _draw_domain(k, pre, since, fade)
		"beam": _draw_beam(pre, since, fade)
		_: _draw_burst(pre, since, fade)
	_draw_particles(fade)


func _draw_particles(fade: float) -> void:
	for p in _parts:
		var life := float(p["life"])
		var max_life := float(p["max"])
		var alpha := clampf(life / max_life, 0.0, 1.0) * fade
		var c: Color = p["color"]
		var pos: Vector2 = p["pos"]
		var s := float(p["size"])
		var kind := int(p["kind"])
		if kind == 1:
			var v: Vector2 = p["vel"]
			draw_line(pos, pos - v.normalized() * s * 5.0, _a(c, alpha), 2.0)
		elif kind == 2:
			draw_line(pos + Vector2(-s * 1.6, 0), pos + Vector2(s * 1.6, 0), _a(c, alpha), 2.0)
			draw_line(pos + Vector2(0, -s * 1.6), pos + Vector2(0, s * 1.6), _a(c, alpha), 2.0)
		else:
			draw_circle(pos, s, _a(c, alpha))


# ------------------------------------------------------------------ formas
func _draw_slash(pre: float, since: float, fade: float) -> void:
	var f := _focus()
	if f == Vector2.ZERO:
		f = _facing * _R * 0.45
	var base_ang := (_facing if _focus() == Vector2.ZERO else (f.normalized())).angle()
	for i in _count:
		var off := (float(i) - float(_count - 1) * 0.5) * 0.24
		var prog := clampf(pre * 1.2 - absf(off) * 0.5, 0.0, 1.0)
		if prog <= 0.0:
			continue
		var rad := _R * (0.42 + 0.13 * float(i % 3)) * _sz
		var c := _col2 if i % 2 == 0 else _col
		var w := (3.0 + 2.5 * (1.0 - prog)) * _sz * fade
		draw_arc(f * 0.5, rad, base_ang - 0.85 + off, base_ang - 0.85 + off + 1.7 * prog, 18, _a(c, 0.9 * fade), w)
	if since > 0.0 and since < 0.5:
		draw_arc(f, _R * 0.22 * (1.0 + since * 2.0), 0.0, TAU, 16, _a(_col2, (0.6 - since) * 1.4), 3.0 * _sz)


func _draw_thrust(pre: float, since: float, fade: float) -> void:
	var f := _focus()
	var dir := (f.normalized() if f.length() > 1.0 else _facing)
	var perp := dir.orthogonal()
	var tip := f * minf(1.0, pre * 1.15)
	for i in _count:
		var off := (float(i) - float(_count - 1) * 0.5) * 0.16 * _R * _sz
		var start := perp * off * 0.4
		var end := tip + perp * off
		draw_line(start, end, _a(_col if i % 2 == 0 else _col2, 0.85 * fade), (5.0 - 2.0 * (i % 2)) * _sz)
	# ponta em losango
	var tipw := 7.0 * _sz * fade
	draw_colored_polygon(PackedVector2Array([tip + dir * tipw * 1.8, tip + perp * tipw, tip - perp * tipw]), _a(_col2, 0.9 * fade))
	if since > 0.0:
		draw_arc(f, _R * 0.16 + since * _R * 0.3, 0.0, TAU, 14, _a(_col2, 0.6 * fade), 2.5 * _sz)


func _draw_whirl(k: float, pre: float, since: float, fade: float) -> void:
	var rot := deg_to_rad(t * _spin)
	for i in _count:
		var a0 := rot + float(i) * TAU / float(_count)
		var rad := _R * (0.42 + 0.09 * float(i % 3)) * (0.45 + 0.55 * pre)
		draw_arc(Vector2.ZERO, rad, a0, a0 + 1.5, 14, _a(_col if i % 2 == 0 else _col2, 0.85 * fade), (5.0 - float(i % 2)) * _sz)
	draw_arc(Vector2.ZERO, _R * 0.11 * _sz, 0.0, TAU, 12, _a(_col2, 0.8 * fade), 3.0 * _sz)
	if _variant >= 1:
		draw_arc(Vector2.ZERO, _R * 0.16 * _sz + 3.0 * sin(t * 14.0), rot * 0.5, rot * 0.5 + TAU * 0.7, 20, _a(_col, 0.55 * fade), 2.0 * _sz)


func _draw_wave(pre: float, since: float, fade: float) -> void:
	var f := _focus()
	var dir := (f.normalized() if f.length() > 1.0 else _facing)
	var base := dir.angle()
	for i in 3:
		var prog := clampf(pre * 1.25 - float(i) * 0.18, 0.0, 1.0)
		if prog <= 0.0:
			continue
		var rad := _R * (0.18 + 0.3 * float(i) + 0.42 * prog) * _sz
		var c := _col if i % 2 == 0 else _col2
		draw_arc(f * 0.5, rad, base - 0.8, base + 0.8, 20, _a(c, (0.9 - 0.18 * float(i)) * fade), (6.0 - 1.5 * float(i)) * _sz)
	if since > 0.0:
		draw_arc(f, _R * 0.2 + since * _R * 0.35, 0.0, TAU, 18, _a(_col2, 0.5 * fade), 2.0 * _sz)


func _draw_ring(pre: float, since: float, fade: float) -> void:
	var f := _focus()
	var grow := _R * (0.2 + 0.8 * clampf(pre * 0.7 + since * 0.3, 0.0, 1.0))
	draw_arc(f, grow, 0.0, TAU, 44, _a(_col, 0.9 * fade), 5.0 * _sz)
	draw_arc(f, grow * 0.66, 0.0, TAU, 36, _a(_col2, 0.65 * fade), 2.5 * _sz)
	if _variant >= 1:
		draw_arc(f, grow * 0.33, 0.0, TAU, 28, _a(_col2, 0.5 * fade), 2.0 * _sz)
	if _variant == 2:
		for i in _count:
			var ang := float(i) * TAU / float(_count) + deg_to_rad(t * _spin * 0.4)
			var p := f + Vector2.RIGHT.rotated(ang) * grow
			draw_circle(p, 4.0 * _sz * fade, _a(_col2, 0.85 * fade))
	if since > 0.0 and since < 0.6:
		draw_arc(f, _R * 0.1 + since * _R * 0.22, 0.0, TAU, 20, _a(_col2, (0.6 - since) * fade), 3.0 * _sz)


func _draw_burst(pre: float, since: float, fade: float) -> void:
	var f := _focus()
	if not impacted:
		# carga: círculo a contrair
		var cr := _R * 0.14 * (1.4 - pre) * _sz
		draw_circle(f, cr, _a(_col, 0.7))
		draw_arc(f, cr * 1.8, 0.0, TAU, 18, _a(_col2, 0.9), 2.5 * _sz)
		return
	var s := clampf(since * 2.2, 0.0, 1.0)
	var r := _R * (0.16 + 0.34 * s) * _sz
	draw_circle(f, r * 0.55 * (1.0 - since * 0.6), _a(_col, 0.55 * fade))
	for i in _count:
		var ang := float(i) * TAU / float(_count) + float(_variant) * 0.4 + deg_to_rad(t * _spin * 0.15)
		var p1 := f + Vector2.RIGHT.rotated(ang) * r
		var p2 := f + Vector2.RIGHT.rotated(ang) * r * 1.9
		var perp := Vector2.RIGHT.rotated(ang).orthogonal()
		draw_colored_polygon(PackedVector2Array([p1 + perp * 5.5 * _sz, p2, p1 - perp * 5.5 * _sz]), _a(_col2 if i % 2 == 0 else _col, 0.9 * fade))
	draw_arc(f, r * 1.35, 0.0, TAU, 32, _a(_col, 0.8 * fade), 4.0 * _sz)


func _draw_pillar(pre: float, since: float, fade: float) -> void:
	var f := _focus()
	var rise := clampf(pre, 0.0, 1.0)
	var w := _R * 0.16 * _sz * (1.0 - 0.4 * since)
	var h := _R * 0.95 * _sz * (0.35 + 0.65 * rise)
	var top := f.y - h
	draw_rect(Rect2(f.x - w, top, w * 2.0, h), _a(_col, 0.32 * fade))
	draw_rect(Rect2(f.x - w * 0.45, top, w * 0.9, h), _a(_col2, 0.75 * fade))
	draw_line(Vector2(f.x - w * 1.3, f.y), Vector2(f.x + w * 1.3, f.y), _a(_col2, 0.8 * fade), 3.0 * _sz)
	for i in _count:
		var ox := (float(i) - float(_count - 1) * 0.5) * w * 0.9
		var rh := h * _rng.randf_range(0.25, 0.8) * (0.5 + 0.5 * rise)
		draw_line(Vector2(f.x + ox, f.y), Vector2(f.x + ox, f.y - rh), _a(_col2, 0.55 * fade), 2.0 * _sz)
	draw_ellipse_ring(f, w * 2.4, 0.28, _a(_col2, 0.7 * fade), 3.0, 0.0, TAU)


func _draw_projectile(pre: float, since: float, fade: float) -> void:
	var f := _focus()
	var dir := (f.normalized() if f.length() > 1.0 else _facing)
	if not impacted:
		var p := Vector2.ZERO.lerp(f, pre)
		var tail := p - dir * _R * 0.32 * _sz * clampf(pre * 1.6, 0.25, 1.0)
		draw_line(tail, p, _a(_col, 0.55), 6.0 * _sz)
		draw_line(tail.lerp(p, 0.4), p, _a(_col2, 0.8), 3.0 * _sz)
		draw_circle(p, _R * 0.085 * _sz, _a(_col, 0.95))
		draw_circle(p, _R * 0.045 * _sz, _a(_col2, 1.0))
	else:
		var r := _R * (0.1 + 0.24 * since) * _sz
		draw_arc(f, r, 0.0, TAU, 22, _a(_col, 0.85 * fade), 4.0 * _sz)
		draw_circle(f, r * 0.5, _a(_col2, 0.5 * fade))


func _draw_bolts(pre: float, since: float, fade: float) -> void:
	var f := _focus()
	var dir := (f.normalized() if f.length() > 1.0 else _facing)
	var perp := dir.orthogonal()
	var total := _count
	for b in total:
		var off := 0.0 if total <= 1 else (float(b) - float(total - 1) * 0.5) * _R * 0.22
		var end := f + perp * off
		var prog := clampf(pre * 1.25 - float(b) * 0.08, 0.0, 1.0)
		if prog <= 0.0:
			continue
		var pts := PackedVector2Array()
		var segs := 7
		var flicker := int(t * 24.0) % 2
		for s in segs + 1:
			var u := float(s) / float(segs) * prog
			var base := Vector2.ZERO.lerp(end, u)
			var amp := _R * 0.14 * sin(u * PI) * _sz
			var jitter := float(_zig[(s + b + flicker) % _zig.size()])
			pts.append(base + perp * off * u + perp * jitter * amp)
		var lw := (4.5 if b == 0 else 2.5) * _sz * fade
		draw_polyline(pts, _a(_col2 if b == 0 else _col, 0.9 * fade), lw)
	if since > 0.0:
		var r := _R * (0.08 + 0.22 * since) * _sz
		draw_arc(f, r, 0.0, TAU, 16, _a(_col2, 0.7 * fade), 3.0 * _sz)


func _draw_shards(pre: float, since: float, fade: float) -> void:
	var f := _focus()
	var amount := _count + 2
	for i in amount:
		var ang := float(i) * TAU / float(amount) + float(_variant) * 0.3
		var d := Vector2.RIGHT.rotated(ang)
		var perp := d.orthogonal()
		if not impacted:
			var p := f + d * _R * 0.6 * pre
			var ln := 11.0 * _sz * clampf(pre * 1.5, 0.2, 1.0)
			draw_colored_polygon(PackedVector2Array([p + d * ln, p + perp * ln * 0.42, p - d * ln * 0.8, p - perp * ln * 0.42]), _a(_col if i % 2 == 0 else _col2, 0.9))
		else:
			var p2 := f + d * _R * (0.16 + 0.32 * since) * _sz
			var ln2 := 13.0 * _sz * (1.0 - since * 0.7)
			draw_colored_polygon(PackedVector2Array([p2 + d * ln2, p2 + perp * ln2 * 0.42, p2 - d * ln2 * 0.8, p2 - perp * ln2 * 0.42]), _a(_col if i % 2 == 0 else _col2, 0.85 * fade))
	draw_circle(f, _R * 0.07 * _sz, _a(_col2, 0.8 * fade))


func _draw_meteor(pre: float, since: float, fade: float) -> void:
	var f := _focus()
	if not impacted:
		var start := f + Vector2(-_R * 0.55, -_R * 1.25)
		var p := start.lerp(f, pre * pre * 0.85 + pre * 0.15)
		var dir := (f - start).normalized()
		draw_line(p - dir * _R * 0.55 * _sz, p, _a(_col, 0.55), 8.0 * _sz)
		draw_line(p - dir * _R * 0.3 * _sz, p, _a(_col2, 0.8), 4.0 * _sz)
		draw_circle(p, _R * 0.12 * _sz, _a(_col, 0.95))
		draw_circle(p, _R * 0.065 * _sz, _a(_col2, 1.0))
	else:
		var r := _R * (0.2 + 0.35 * since) * _sz
		draw_circle(f, r * 0.5 * (1.0 - since * 0.5), _a(_col, 0.5 * fade))
		draw_arc(f, r, 0.0, TAU, 30, _a(_col, 0.9 * fade), 5.0 * _sz)
		draw_arc(f, r * 1.45, 0.0, TAU, 30, _a(_col2, 0.7 * fade), 3.0 * _sz)
		for i in _count:
			var ang := float(i) * TAU / float(_count)
			draw_line(f + Vector2.RIGHT.rotated(ang) * r * 0.5, f + Vector2.RIGHT.rotated(ang) * r * 1.15, _a(_col2, 0.8 * fade), 3.0 * _sz)


func _draw_runes(k: float, pre: float, since: float, fade: float) -> void:
	var f := _focus()
	var r := _R * (0.34 if _is_dano() else 0.48) * _sz * (0.5 + 0.5 * pre)
	var rot := deg_to_rad(t * _spin)
	draw_arc(f, r, 0.0, TAU, 40, _a(_col, 0.85 * fade), 3.5 * _sz)
	draw_arc(f, r * 0.78, rot, rot + TAU * 0.86, 32, _a(_col2, 0.75 * fade), 2.5 * _sz)
	draw_arc(f, r * 0.45, -rot * 0.7, -rot * 0.7 + TAU * 0.7, 24, _a(_col2, 0.6 * fade), 2.0 * _sz)
	for i in _count + 3:
		var ang := float(i) * TAU / float(_count + 3) + rot
		var d := Vector2.RIGHT.rotated(ang)
		var p := f + d * r * 0.88
		if i % 2 == 0:
			draw_polyline(PackedVector2Array([p - d * 5.0 * _sz + d.orthogonal() * 4.0 * _sz, p + d * 5.0 * _sz, p - d * 5.0 * _sz - d.orthogonal() * 4.0 * _sz]), _a(_col2, 0.9 * fade), 2.0 * _sz)
		else:
			draw_circle(p, 2.8 * _sz, _a(_col2, 0.9 * fade))
	if since > 0.0:
		draw_arc(f, r * (1.0 + since * 0.3), 0.0, TAU, 36, _a(_col2, 0.5 * fade), 2.0 * _sz)


func _draw_rays(pre: float, since: float, fade: float) -> void:
	var f := _focus()
	var total := _count + 1
	for i in total:
		var ang := float(i) * TAU / float(total) + float(_variant) * 0.5
		var off := Vector2.RIGHT.rotated(ang) * _R * 0.55 * _sz * (0.35 + 0.65 * pre)
		var bottom := f + off
		var top := bottom + Vector2(0.0, -_R * 0.95 * _sz * clampf(pre * 1.1, 0.15, 1.0))
		var c := _col2 if i % 2 == 0 else _col
		draw_line(top, bottom, _a(c, 0.35 * fade), 9.0 * _sz)
		draw_line(top, bottom, _a(c, 0.9 * fade), 3.5 * _sz)
	draw_arc(f, _R * 0.42 * _sz, 0.0, TAU, 34, _a(_col2, 0.8 * fade), 4.0 * _sz)
	draw_circle(f, _R * 0.18 * _sz, _a(_col, 0.35 * fade))


func _draw_vines(pre: float, since: float, fade: float) -> void:
	var f := _focus()
	var total := _count + 1
	for i in total:
		var ang := float(i) * TAU / float(total) + float(_variant) * 0.6
		var base := f + Vector2.RIGHT.rotated(ang) * _R * 0.22 * _sz
		var pts := PackedVector2Array()
		var segs := 8
		var h := _R * 0.62 * _sz * (0.3 + 0.7 * pre)
		var side := Vector2.RIGHT.rotated(ang)
		for s in segs + 1:
			var u := float(s) / float(segs)
			pts.append(base + Vector2(side.x * sin(u * 5.0 + float(i)) * _R * 0.12, -h * u))
		draw_polyline(pts, _a(_col, 0.9 * fade), 4.0 * _sz)
		var tip := pts[pts.size() - 1]
		draw_circle(tip, 5.0 * _sz, _a(_col2, 0.9 * fade))
		draw_circle(pts[segs / 2] + side * 5.0 * _sz, 3.5 * _sz, _a(_col2, 0.75 * fade))
	draw_ellipse_ring(f, _R * 0.3 * _sz, 0.35, _a(_col2, 0.75 * fade), 3.0, 0.0, TAU)
	if since > 0.0 and since < 0.6:
		draw_ellipse_ring(f, _R * (0.3 + 0.25 * since) * _sz, 0.35, _a(_col2, (0.6 - since) * fade), 2.5, 0.0, TAU)


func _draw_heal(k: float, pre: float, since: float, fade: float) -> void:
	var pulse := 0.5 + 0.5 * sin(t * 9.0)
	draw_ellipse_ring(Vector2(0, -10), _R * (0.42 + 0.08 * pulse) * _sz, 0.4, _a(_col, 0.85 * fade), 4.0, 0.0, TAU)
	draw_ellipse_ring(Vector2(0, -10), _R * (0.28 + 0.05 * pulse) * _sz, 0.4, _a(_col2, 0.75 * fade), 2.5, 0.0, TAU)
	draw_circle(Vector2(0, -_R * 0.35 * _sz), _R * 0.11 * _sz, _a(_col2, 0.22 * fade))
	# cruz central
	var c := Vector2(0, -_R * 0.55 * _sz)
	var s := 7.0 * _sz * (1.0 + 0.15 * pulse) * fade
	draw_rect(Rect2(c.x - s * 0.35, c.y - s, s * 0.7, s * 2.0), _a(_col2, 0.85 * fade))
	draw_rect(Rect2(c.x - s, c.y - s * 0.35, s * 2.0, s * 0.7), _a(_col2, 0.85 * fade))


func _draw_aura(k: float, pre: float, since: float, fade: float) -> void:
	var pulse := 0.5 + 0.5 * sin(t * 8.0)
	for i in 2:
		var rr := _R * (0.32 + 0.1 * float(i) + 0.06 * pulse) * _sz
		draw_ellipse_ring(Vector2(0, -12), rr, 0.42, _a(_col if i == 0 else _col2, 0.8 * fade), 3.5 - float(i), 0.0, TAU)
	if _variant >= 1:
		for i in 3:
			var ang := t * 3.0 + float(i) * TAU / 3.0
			var p := Vector2(cos(ang) * _R * 0.3 * _sz, -30.0 - 14.0 * sin(t * 5.0 + float(i)))
			draw_circle(p, 4.0 * _sz, _a(_col2, 0.85 * fade))
	draw_circle(Vector2(0, -46), _R * 0.2 * _sz, _a(_col, 0.12 * fade))


func _draw_shield(k: float, pre: float, since: float, fade: float) -> void:
	var pulse := 0.5 + 0.5 * sin(t * 7.0)
	var r := _R * 0.46 * _sz * (0.5 + 0.5 * pre) + 2.5 * pulse
	var center := Vector2(0, -40)
	var pts := PackedVector2Array()
	for i in 6:
		pts.append(center + Vector2.RIGHT.rotated(float(i) * TAU / 6.0 + PI / 6.0) * r)
	pts.append(pts[0])
	var fill := pts.duplicate()
	fill.resize(6)
	draw_colored_polygon(fill, _a(_col, 0.16 * fade))
	draw_polyline(pts, _a(_col2, 0.9 * fade), 3.5 * _sz)
	draw_polyline(pts, _a(_col, 0.5 * fade), 7.0 * _sz)
	draw_arc(center, r * 0.55, 0.0, TAU, 20, _a(_col2, 0.55 * fade), 2.0 * _sz)
	if _variant == 2:
		draw_arc(center, r * 0.3, t * 2.0, t * 2.0 + TAU * 0.75, 16, _a(_col2, 0.7 * fade), 2.0 * _sz)


func _draw_dash(pre: float, since: float, fade: float) -> void:
	var dir := _facing
	var perp := dir.orthogonal()
	for i in _count + 2:
		var off := (float(i) - float(_count + 1) * 0.5) * 7.0 * _sz
		var front := _R * 0.9 * _sz * pre
		var tail := -_R * 0.5 * _sz * (1.0 - pre * 0.5)
		var base := dir * 18.0 + perp * off
		draw_line(base + dir * tail, base + dir * front, _a(_col if i % 2 == 0 else _col2, (0.75 - 0.05 * float(i % 3)) * fade), (3.5 - float(i % 2)) * _sz)
	if since > 0.0:
		var gp := dir * _R * 0.9 * _sz
		draw_arc(gp, _R * 0.3 * _sz * (0.6 + since * 0.5), 0.0, TAU, 18, _a(_col2, 0.5 * fade), 2.5 * _sz)


func _draw_summon(k: float, pre: float, since: float, fade: float) -> void:
	var r := _R * 0.32 * _sz
	var rot := deg_to_rad(t * _spin * 0.6)
	draw_ellipse_ring(Vector2.ZERO, r, 0.42, _a(_col, 0.9 * fade), 4.0, 0.0, TAU)
	draw_ellipse_ring(Vector2.ZERO, r * 0.66, 0.42, _a(_col2, 0.8 * fade), 2.5, 0.0, TAU)
	for i in _count + 2:
		var ang := float(i) * TAU / float(_count + 2) + rot
		var d := Vector2(cos(ang) * r * 0.86, sin(ang) * r * 0.86 * 0.42)
		draw_circle(d, 3.2 * _sz, _a(_col2, 0.9 * fade))
	# pilares de luz verticais
	for i in 3:
		var ox := (float(i) - 1.0) * r * 0.55
		var h := _R * 0.5 * _sz * (0.4 + 0.6 * pre) * (0.7 + 0.3 * sin(k * PI + float(i)))
		draw_line(Vector2(ox, 0), Vector2(ox, -h), _a(_col2 if i == 1 else _col, 0.75 * fade), (4.0 if i == 1 else 2.5) * _sz)


func _draw_drain(pre: float, since: float, fade: float) -> void:
	var f := _focus()
	var total := _count
	for i in total:
		var pts := PackedVector2Array()
		var segs := 8
		var side := (f.normalized() if f.length() > 1.0 else _facing).orthogonal()
		var phase := float(i) * 1.3 + float(_variant)
		for s in segs + 1:
			var u := float(s) / float(segs)
			# fluxo do alvo para o conjurador
			var flow := fposmod(u - t * 0.9 + float(i) * 0.17, 1.0)
			flow = 1.0 - flow
			var base := f * flow
			pts.append(base + side * sin(u * 7.0 + phase + t * 6.0) * _R * 0.11 * _sz * sin(u * PI))
		draw_polyline(pts, _a(_col if i % 2 == 0 else _col2, 0.8 * fade * clampf(pre * 1.3, 0.0, 1.0)), 2.8 * _sz)
	draw_circle(Vector2.ZERO, _R * 0.1 * _sz * (0.6 + 0.4 * pre), _a(_col2, 0.55 * fade))
	if since > 0.0:
		draw_arc(f, _R * 0.16 + since * _R * 0.2, 0.0, TAU, 18, _a(_col, 0.6 * fade), 2.5 * _sz)


func _draw_domain(k: float, pre: float, since: float, fade: float) -> void:
	var f := _focus()
	var r := _R * 0.92 * _sz * (0.35 + 0.65 * pre)
	var rot := deg_to_rad(t * _spin * 0.35)
	draw_circle(f, r, _a(_col, 0.12 * fade))
	draw_ellipse_ring(f, r, 0.94, _a(_col, 0.9 * fade), 5.0, 0.0, TAU)
	draw_ellipse_ring(f, r * 0.8, 0.94, _a(_col2, 0.75 * fade), 3.0, rot, TAU * 0.65)
	draw_ellipse_ring(f, r * 0.55, 0.94, _a(_col2, 0.6 * fade), 2.5, -rot * 1.4, TAU * 0.5)
	for i in _count + 4:
		var ang := float(i) * TAU / float(_count + 4) + rot * 0.5
		var d := Vector2(cos(ang) * r * 0.9, sin(ang) * r * 0.9 * 0.94)
		draw_circle(f + d, 3.6 * _sz * (0.7 + 0.3 * sin(t * 8.0 + float(i))), _a(_col2, 0.85 * fade))
	# símbolo central
	var s := r * 0.2
	draw_polyline(PackedVector2Array([f + Vector2(0, -s), f + Vector2(s * 0.9, s * 0.7), f + Vector2(-s * 0.9, s * 0.7), f + Vector2(0, -s)]), _a(_col2, 0.8 * fade), 2.5 * _sz)


func _draw_beam(pre: float, since: float, fade: float) -> void:
	var f := _focus()
	var dir := (f.normalized() if f.length() > 1.0 else _facing)
	var perp := dir.orthogonal()
	var end := f * minf(1.0, pre * 1.15)
	var w := _R * 0.09 * _sz * (0.7 + 0.3 * sin(t * 30.0))
	draw_line(Vector2.ZERO, end, _a(_col, 0.35 * fade), w * 2.2)
	draw_line(Vector2.ZERO, end, _a(_col, 0.8 * fade), w)
	draw_line(Vector2.ZERO + perp * w * 0.5, end + perp * w * 0.5, _a(_col2, 0.9 * fade), 2.5 * _sz)
	draw_line(Vector2.ZERO - perp * w * 0.5, end - perp * w * 0.5, _a(_col2, 0.9 * fade), 2.5 * _sz)
	if since > 0.0:
		draw_arc(f, _R * (0.1 + 0.25 * since) * _sz, 0.0, TAU, 22, _a(_col2, 0.7 * fade), 3.0 * _sz)


func draw_ellipse_ring(center: Vector2, rx: float, ry_ratio: float, color: Color, width: float, start_ang: float, end_ang: float) -> void:
	## Anel elíptico (perspetiva de chão) desenhado como polilinha.
	if rx <= 0.5:
		return
	var pts := PackedVector2Array()
	var segs := 40
	for i in segs + 1:
		var a := start_ang + (end_ang - start_ang) * float(i) / float(segs)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * rx * ry_ratio))
	draw_polyline(pts, color, width)
