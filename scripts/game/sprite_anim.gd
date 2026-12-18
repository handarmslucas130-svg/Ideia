class_name SpriteAnim
extends RefCounted
## Monta um SpriteFrames (AnimatedSprite2D) a partir de uma folha de animação
## gerada por tools/gen_animations.py: 6 colunas × 4 linhas.
## Linhas (de cima para baixo): idle, walk, attack, death.

const COLS := 6
const ROW_NAMES := ["idle", "walk", "attack", "death"]
const LOOPING := ["idle", "walk"]
const DEFAULT_FPS := {"idle": 6.0, "walk": 10.0, "attack": 16.0, "death": 8.0}


static func build_sheet_frames(tex: Texture2D, cell: Vector2i, fps: Dictionary = DEFAULT_FPS) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	for row in range(ROW_NAMES.size()):
		var anim_name: String = ROW_NAMES[row]
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, float(fps.get(anim_name, 10.0)))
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
