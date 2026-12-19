class_name SpriteAnim
extends RefCounted
## Monta SpriteFrames (AnimatedSprite2D) a partir das folhas geradas por
## tools/visual/build_visual_assets.py: 6 colunas por linha.
## Linhas dos heróis (16): HERO_ROWS.
## Linhas dos monstros (10): MONSTER_ROWS; chefes (16): BOSS_ROWS.

const COLS := 6
## Nomes antigos (compatibilidade).
const ROW_NAMES := ["idle", "walk", "attack", "death"]
const HERO_ROWS := ["idle", "walk", "run", "attack", "attack_combo", "skill_1", "skill_2", "skill_3",
	"ultimate", "hit", "block", "dodge", "jump", "death", "victory", "special"]
const MONSTER_ROWS := ["idle", "walk", "run", "attack", "special_attack", "hit", "stun", "death", "spawn", "skill"]
const BOSS_ROWS := ["idle", "walk", "run", "attack", "special_attack", "hit", "stun", "death", "spawn", "skill",
	"intro", "windup", "special_a", "phase", "fury", "special_death"]
const LOOPING := ["idle", "walk", "run", "victory", "fury", "phase"]
const DEFAULT_FPS := {"idle": 6.0, "walk": 10.0, "attack": 16.0, "death": 8.0}
const ROW_FPS := {
	"idle": 6.0, "walk": 10.0, "run": 14.0, "attack": 16.0, "attack_combo": 18.0,
	"skill_1": 16.0, "skill_2": 16.0, "skill_3": 16.0, "ultimate": 12.0, "hit": 16.0,
	"block": 10.0, "dodge": 18.0, "jump": 12.0, "death": 8.0, "victory": 6.0, "special": 10.0,
	"special_attack": 14.0, "stun": 8.0, "spawn": 12.0, "skill": 14.0,
	"intro": 10.0, "windup": 10.0, "special_a": 12.0, "phase": 8.0, "fury": 10.0, "special_death": 6.0,
}


static func build_sheet_frames(tex: Texture2D, cell: Vector2i, fps: Dictionary = {}, rows: Array = ROW_NAMES) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	if tex == null:
		return frames
	var max_rows := int(tex.get_height() / cell.y)
	for row in range(mini(rows.size(), max_rows)):
		var anim_name := str(rows[row])
		frames.add_animation(anim_name)
		var speed := float(fps.get(anim_name, ROW_FPS.get(anim_name, 10.0)))
		frames.set_animation_speed(anim_name, speed)
		frames.set_animation_loop(anim_name, LOOPING.has(anim_name))
		for col in range(COLS):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(col * cell.x, row * cell.y, cell.x, cell.y)
			frames.add_frame(anim_name, at)
	return frames


static func build_static_frames(tex: Texture2D) -> SpriteFrames:
	## Fallback sem folha: um único quadro parado em "idle".
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	frames.add_animation("idle")
	frames.set_animation_loop("idle", true)
	if tex != null:
		frames.add_frame("idle", tex)
	return frames
