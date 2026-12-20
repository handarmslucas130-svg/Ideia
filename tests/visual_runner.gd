extends Node
## Verificação dos assets visuais, das animações e dos VFX de habilidades.
## Uso: godot --headless --path . res://tests/visual_runner.tscn
## (também funciona com display; os pixels são lidos direto do PNG).
##
## Comprova:
##   1. 50 miniaturas 1024x1024 + versões UI 256/96, RGBA com transparência real,
##      nenhuma duplicada, todas com conteúdo.
##   2. 50 sprite sheets de heróis (6x13) com dimensões certas, 13 linhas com
##      conteúdo e quadros diferentes entre si (sem linhas paradas).
##   3. 16 sprite sheets de monstros + 16 stills 1024x1024, linhas/células certas.
##   4. 400 perfis de VFX únicos (um por habilidade), com som existente.
##   5. 12 SFX de elemento em WAV válido.
##   6. Em jogo: cast cria SkillVfx, impacto aplica dano, VFX é libertado no fim,
##      limite de 10 VFX simultâneos respeitado, 12 biomas usam monstros válidos.

var failures: Array = []
var main: Node = null
var world: World = null
var player: Player = null

const HERO_ROWS := 13
const MONSTER_CELLS := {
	"slime": [96, 9], "wolf": [96, 9], "skeleton": [96, 9], "goblin": [96, 9],
	"orc": [96, 9], "zombie": [96, 9], "spider": [96, 9], "wraith": [96, 9],
	"corrupted_knight": [96, 9], "troll": [160, 9], "golem": [160, 9],
	"demon": [160, 9], "ice_elemental": [160, 9], "fire_elemental": [160, 9],
	"dragon": [160, 15], "boss": [160, 15],
}
## Linhas em que o 1.º quadro pode ser vazio (fade-in a partir de alpha 0).
const FADE_IN_ROWS := ["spawn", "intro"]
## Mínimo de quadros diferentes numa linha para a animação não ser considerada parada.
const MIN_DISTINCT_FRAMES := 4
## Fração mínima de pixels visíveis (alpha >= 0.02) para a célula não ser vazia.
## Cobre quadros legítimos pequenos: poça da morte do slime (~0.9%), spawn do lobo (~1%),
## brasas finais do elemental de fogo (~1.9%).
const MIN_VISIBLE := 0.004


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _load_img(res_path: String) -> Image:
	var abs_path := ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(abs_path):
		return null
	var img := Image.new()
	if img.load(abs_path) != OK:
		return null
	return img


func _sha(data: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(data)
	return ctx.finish().hex_encode()


## Conta (transparente, opaco, semi) por amostragem; devolve proporções.
func _alpha_stats(img: Image, x0: int = 0, y0: int = 0, w: int = -1, h: int = -1, step: int = 6) -> Dictionary:
	if w < 0:
		w = img.get_width() - x0
	if h < 0:
		h = img.get_height() - y0
	var total := 0
	var transp := 0
	var opaque := 0
	var semi := 0
	var ys := y0
	while ys < y0 + h:
		var xs := x0
		while xs < x0 + w:
			var a := img.get_pixel(xs, ys).a
			total += 1
			if a < 0.02:
				transp += 1
			elif a > 0.98:
				opaque += 1
			else:
				semi += 1
			xs += step
		ys += step
	if total == 0:
		return {"transp": 0.0, "opaque": 0.0, "semi": 0.0}
	return {"transp": float(transp) / total, "opaque": float(opaque) / total, "semi": float(semi) / total}


func _ready() -> void:
	_run()


func _run() -> void:
	_test_miniatures()
	_test_hero_sheets()
	_test_monster_sheets()
	_test_vfx_profiles()
	_test_sfx()
	await _test_runtime()

	SaveManager.delete_save()
	var total := 0
	for f in failures:
		total += 1
		print("  FALHA: " + f)
	if failures.is_empty():
		print("VISUAL TESTS: OK")
	else:
		print("VISUAL TESTS: %d falhas" % total)
	# exit code != 0 em falha (o runner antigo não define código; aqui ajuda o CI)
	get_tree().quit(0 if failures.is_empty() else 1)


# ------------------------------------------------------------------ 1. miniaturas
func _test_miniatures() -> void:
	var hashes := {}
	var dup := 0
	var ok_count := 0
	for cid in range(1, 51):
		var path := "res://assets/characters/miniatures/char_%02d.png" % cid
		var img := _load_img(path)
		if img == null:
			check(false, "miniatura ausente/corrompida: " + path)
			continue
		if img.get_width() != 1024 or img.get_height() != 1024:
			check(false, "miniatura %02d com tamanho errado: %dx%d" % [cid, img.get_width(), img.get_height()])
		if not img.detect_alpha():
			check(false, "miniatura %02d sem canal alfa" % cid)
		var st := _alpha_stats(img, 0, 0, -1, -1, 8)
		if float(st["transp"]) < 0.05:
			check(false, "miniatura %02d sem fundo transparente (transp=%.3f)" % [cid, float(st["transp"])])
		if float(st["opaque"]) < 0.03:
			check(false, "miniatura %02d vazia (opaco=%.3f)" % [cid, float(st["opaque"])])
		# bordas suaves: há pixels semi-transparentes no contorno
		if float(st["semi"]) < 0.002:
			check(false, "miniatura %02d sem contorno suavizado (semi=%.4f)" % [cid, float(st["semi"])])
		var h := _sha(img.get_data())
		if hashes.has(h):
			dup += 1
			check(false, "miniatura %02d duplicada de %d" % [cid, int(hashes[h])])
		else:
			hashes[h] = cid
		for size in [256, 96]:
			var up := "res://assets/characters/miniatures/ui/char_%02d_%d.png" % [cid, size]
			var uimg := _load_img(up)
			if uimg == null:
				check(false, "miniatura UI ausente: " + up)
				continue
			if uimg.get_width() != size or uimg.get_height() != size:
				check(false, "miniatura UI %s com tamanho errado: %dx%d" % [up, uimg.get_width(), uimg.get_height()])
			if not uimg.detect_alpha():
				check(false, "miniatura UI sem alfa: " + up)
		ok_count += 1
	print("MINIATURAS: %d/50 validas, %d duplicadas, hashes unicos=%d" % [ok_count, dup, hashes.size()])


# ------------------------------------------------------------------ 2. heróis
func _test_hero_sheets() -> void:
	var ok_count := 0
	var static_rows := 0
	var missing_frames := 0
	for cid in range(1, 51):
		var path := "res://assets/animations/heroes/hero_%02d.png" % cid
		var img := _load_img(path)
		if img == null:
			check(false, "folha de heroi ausente: " + path)
			continue
		if img.get_width() != 576 or img.get_height() != 96 * HERO_ROWS:
			check(false, "heroi %02d: folha deveria ser 576x%d (6x%d de 96), e %dx%d" % [cid, 96 * HERO_ROWS, HERO_ROWS, img.get_width(), img.get_height()])
			continue
		for row in range(HERO_ROWS):
			# conteúdo na linha: visível = pixels com alpha >= 0.02 (inclui fade/semi)
			var distinct := {}
			for col in range(6):
				var st := _alpha_stats(img, col * 96, row * 96, 96, 96, 4)
				if 1.0 - float(st["transp"]) < MIN_VISIBLE:
					missing_frames += 1
					check(false, "heroi %02d linha %d (%s) celula %d vazia" % [cid, row, SpriteAnim.HERO_ROWS[row], col])
				var fraw := img.get_region(Rect2i(col * 96, row * 96, 96, 96)).get_data()
				distinct[_sha(fraw)] = true
			# animação real: pelo menos MIN_DISTINCT_FRAMES quadros diferentes
			if distinct.size() < MIN_DISTINCT_FRAMES:
				static_rows += 1
				check(false, "heroi %02d linha %d (%s) tem so %d quadros diferentes (minimo %d)" % [cid, row, SpriteAnim.HERO_ROWS[row], distinct.size(), MIN_DISTINCT_FRAMES])
		ok_count += 1
	print("HEROIS: %d/50 folhas 6x%d, celulas vazias=%d, linhas paradas=%d" % [ok_count, HERO_ROWS, missing_frames, static_rows])


# ------------------------------------------------------------------ 3. monstros
func _test_monster_sheets() -> void:
	var ok_count := 0
	var static_rows := 0
	for kind in MONSTER_CELLS.keys():
		var cell: int = int(MONSTER_CELLS[kind][0])
		var rows: int = int(MONSTER_CELLS[kind][1])
		var path := "res://assets/animations/enemies/%s.png" % kind
		var img := _load_img(path)
		if img == null:
			check(false, "folha de monstro ausente: " + path)
			continue
		if img.get_width() != cell * 6 or img.get_height() != cell * rows:
			check(false, "monstro %s: folha deveria ser %dx%d, e %dx%d" % [kind, cell * 6, cell * rows, img.get_width(), img.get_height()])
			continue
		for row in range(rows):
			var row_name: String = SpriteAnim.BOSS_ROWS[row] if rows == SpriteAnim.BOSS_ROWS.size() else SpriteAnim.MONSTER_ROWS[row]
			var distinct := {}
			for col in range(6):
				var st := _alpha_stats(img, col * cell, row * cell, cell, cell, 4)
				if 1.0 - float(st["transp"]) < MIN_VISIBLE and not (col == 0 and FADE_IN_ROWS.has(row_name)):
					check(false, "monstro %s linha %d (%s) celula %d vazia" % [kind, row, row_name, col])
				var fraw := img.get_region(Rect2i(col * cell, row * cell, cell, cell)).get_data()
				distinct[_sha(fraw)] = true
			if distinct.size() < MIN_DISTINCT_FRAMES:
				static_rows += 1
				check(false, "monstro %s linha %d (%s) tem so %d quadros diferentes (minimo %d)" % [kind, row, row_name, distinct.size(), MIN_DISTINCT_FRAMES])
		var still := _load_img("res://assets/sprites/enemies/%s.png" % kind)
		if still == null:
			check(false, "still 1024 ausente: " + kind)
		else:
			if still.get_width() != 1024 or still.get_height() != 1024:
				check(false, "still de %s deveria ser 1024x1024" % kind)
			var sst := _alpha_stats(still, 0, 0, -1, -1, 8)
			if float(sst["transp"]) < 0.05 or float(sst["opaque"]) < 0.03:
				check(false, "still de %s sem transparencia real ou vazio (transp=%.3f opaco=%.3f)" % [kind, float(sst["transp"]), float(sst["opaque"])])
		ok_count += 1
	print("MONSTROS: %d/16 folhas + stills validos, linhas paradas=%d" % [ok_count, static_rows])


# ------------------------------------------------------------------ 4. VFX
func _test_vfx_profiles() -> void:
	var abs_path := ProjectSettings.globalize_path("res://data/habilidades.json")
	var raw := FileAccess.get_file_as_string(abs_path)
	var parsed = JSON.parse_string(raw)
	check(parsed is Array, "data/habilidades.json legivel")
	if not (parsed is Array):
		return
	var sigs := {}
	var total := 0
	var per_char := 0
	var bad_sound := 0
	var bad_elem := 0
	var bad_shape := 0
	for entry in parsed:
		var cid := int(entry.get("id", 0))
		var cls := str(entry.get("classe", ""))
		var skills: Array = entry.get("habilidades", [])
		per_char = 0
		for i in skills.size():
			var prof := VfxLibrary.profile(skills[i], cls, cid, i)
			total += 1
			per_char += 1
			var sig := VfxLibrary.signature(prof)
			if sigs.has(sig):
				check(false, "VFX repetido: personagem %d slot %d igual a %s" % [cid, i + 1, str(sigs[sig])])
			sigs[sig] = "char %d slot %d" % [cid, i + 1]
			if not VfxLibrary.ELEMENTS.has(str(prof.get("element", ""))):
				bad_elem += 1
			if str(prof.get("shape", "")) == "":
				bad_shape += 1
			var sfx_path := "res://assets/audio/sfx/%s.wav" % str(prof.get("sound", ""))
			if not ResourceLoader.exists(sfx_path) and not FileAccess.file_exists(ProjectSettings.globalize_path(sfx_path)):
				bad_sound += 1
			if float(prof.get("duration", 0.0)) <= 0.0 or float(prof.get("impact_time", 0.0)) <= 0.0:
				check(false, "VFX sem duracao/impacto: char %d slot %d" % [cid, i + 1])
		if per_char != 8:
			check(false, "personagem %d deveria ter 8 habilidades (tem %d)" % [cid, per_char])
	print("VFX: %d perfis, %d assinaturas unicas, elementos invalidos=%d, formas vazias=%d, sons ausentes=%d" % [total, sigs.size(), bad_elem, bad_shape, bad_sound])
	check(total == 400, "deveria haver 400 habilidades (ha %d)" % total)
	check(sigs.size() == 400, "deveria haver 400 VFX unicos (ha %d)" % sigs.size())
	check(bad_elem == 0 and bad_shape == 0 and bad_sound == 0, "perfis de VFX com elemento/forma/som invalido")


# ------------------------------------------------------------------ 5. SFX
func _test_sfx() -> void:
	var ok_count := 0
	for el in VfxLibrary.ELEMENTS:
		var path := "res://assets/audio/sfx/vfx_%s.wav" % el
		var abs_path := ProjectSettings.globalize_path(path)
		if not FileAccess.file_exists(abs_path):
			check(false, "SFX ausente: " + path)
			continue
		var bytes := FileAccess.get_file_as_bytes(abs_path)
		if bytes.size() < 1000 or bytes.slice(0, 4).get_string_from_ascii() != "RIFF":
			check(false, "SFX invalido: " + path)
			continue
		ok_count += 1
	print("SFX: %d/12 WAV de elemento validos" % ok_count)


# ------------------------------------------------------------------ 6. em jogo
func _test_runtime() -> void:
	# 12 biomas: todos usam monstros existentes e cobrem as famílias
	var covered := {}
	for biome in World.BIOME_ORDER:
		check(World.BIOME_POOLS.has(biome), "bioma sem pool: " + biome)
		var pool: Array = World.BIOME_POOLS.get(biome, [])
		for w in pool:
			var kind := str(w[0])
			check(MONSTER_CELLS.has(kind), "bioma %s usa monstro invalido: %s" % [biome, kind])
			covered[kind] = true
		var pick := world_pick(biome)
		check(MONSTER_CELLS.has(pick), "bioma %s sorteou monstro invalido: %s" % [biome, pick])
	check(World.BIOME_ORDER.size() == 12, "deveria haver 12 biomas")
	var missing: Array = []
	for kind in MONSTER_CELLS.keys():
		if not covered.has(kind):
			missing.append(kind)
	print("BIOMAS: %d biomas, %d tipos cobertos, fora dos pools=%s" % [World.BIOME_ORDER.size(), covered.size(), str(missing)])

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
	if world == null or player == null:
		return

	# tipos sorteados por nível são sempre monstros válidos
	for lvl in [1, 3, 6, 10]:
		for i in 20:
			var k: String = world.get_enemy_for_level(lvl)
			check(MONSTER_CELLS.has(k), "get_enemy_for_level(%d) devolveu tipo invalido: %s" % [lvl, k])

	var skills: Array = player.skills
	check(skills.size() == 8, "jogador deveria ter 8 habilidades")
	var dano_idx := -1
	for i in skills.size():
		if str(skills[i].get("tipo", "")) == "Dano":
			dano_idx = i
			break
	check(dano_idx >= 0, "personagem 1 sem habilidade de Dano")

	# --- cast cria VFX e o impacto aplica dano no momento certo
	var slime: Enemy = world.spawn_enemy("slime", 1, player.global_position + Vector2(48.0, 0.0))
	await _wait(0.05)
	var hp_before := slime.hp
	var before_total: int = world.vfx_spawned_total
	var prof := VfxLibrary.profile(skills[dano_idx], str(player.data.get("classe", "")), int(player.data.get("id", 1)), dano_idx)
	world.execute_skill(skills[dano_idx], dano_idx)
	var vfx_count: int = world.active_vfx_count()
	check(vfx_count == 1, "cast deveria criar 1 SkillVfx (ativo=%d)" % vfx_count)
	check(world.vfx_spawned_total == before_total + 1, "contador de VFX nao subiu")
	var node := _find_vfx()
	check(node != null, "nenhum no SkillVfx filho do mundo apos o cast")
	check(float(prof.get("impact_time", 0.0)) >= 0.05, "impact_time invalido")
	var wait_impact := float(prof.get("impact_time", 0.2))
	await _wait(wait_impact * 0.4)
	check(is_instance_valid(slime) and slime.hp >= hp_before, "dano aplicado antes do impacto (hp=%.0f/%.0f)" % [slime.hp if is_instance_valid(slime) else -1.0, hp_before])
	await _wait(wait_impact * 0.6 + 0.2)
	check(not is_instance_valid(slime) or not slime.alive or slime.hp < hp_before, "impacto do VFX nao aplicou dano (hp=%.0f/%.0f)" % [slime.hp if is_instance_valid(slime) else -1.0, hp_before])
	await _wait(maxf(0.2, float(prof.get("duration", 0.6)) - wait_impact * 0.4 - wait_impact * 0.6 + 0.45))
	check(world.active_vfx_count() == 0, "SkillVfx nao foi libertado no fim (ativos=%d)" % world.active_vfx_count())
	check(_find_vfx() == null, "no SkillVfx ficou preso na cena")

	# --- limite de 10 VFX simultaneos + efeitos aplicados mesmo com overflow
	var total0: int = world.vfx_spawned_total
	for i in range(15):
		var idx := i % skills.size()
		world.execute_skill(skills[idx], idx)
	check(world.vfx_spawned_total == total0 + 15, "15 casts deveriam registar 15 VFX (novos=%d)" % (world.vfx_spawned_total - total0))
	var live: int = world.active_vfx_count()
	check(live <= World.MAX_VFX, "limite de VFX excedido: %d ativos (max %d)" % [live, World.MAX_VFX])
	check(live == World.MAX_VFX, "esperados %d VFX ativos apos 15 casts seguidos (ativos=%d)" % [World.MAX_VFX, live])
	await _wait(2.2)
	check(world.active_vfx_count() == 0, "VFX do teste de limite nao foram libertados (ativos=%d)" % world.active_vfx_count())
	check(_find_vfx() == null, "sobrou no SkillVfx na cena depois do teste de limite")
	print("VFX EM JOGO: cast=%s, impacto=+%.2fs, dano aplicado, limite=%d, nodes presos=0" % [str(skills[dano_idx].get("nome", "")), wait_impact, World.MAX_VFX])


func world_pick(biome: String) -> String:
	var total := 0.0
	var pool: Array = World.BIOME_POOLS.get(biome, [])
	for w in pool:
		total += float(w[1])
	check(total > 0.0, "bioma %s com pool vazio" % biome)
	return str(pool[0][0]) if pool.size() > 0 else ""


func _find_vfx() -> Node:
	for ch in world.get_children():
		if ch is SkillVfx:
			return ch
	return null
