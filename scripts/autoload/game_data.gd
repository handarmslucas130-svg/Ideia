extends Node
## Dados do jogo: 50 personagens, 400 habilidades e estatísticas base.

const CHARACTERS_PATH := "res://data/characters.json"
const MAX_LEVEL := 20

## Estatísticas base por categoria de classe.
const BASE_STATS := {
	"Combate Físico": {"hp": 150, "sp": 100, "mp": 50, "atk": 20, "def": 14, "mag": 6, "intel": 6, "sor": 10, "crit": 12.0, "speed": 175.0},
	"Agilidade e Furtividade": {"hp": 110, "sp": 100, "mp": 60, "atk": 18, "def": 8, "mag": 8, "intel": 8, "sor": 18, "crit": 18.0, "speed": 215.0},
	"Mágicas": {"hp": 95, "sp": 60, "mp": 120, "atk": 10, "def": 6, "mag": 22, "intel": 20, "sor": 12, "crit": 8.0, "speed": 160.0},
	"Suporte e Restauração": {"hp": 105, "sp": 70, "mp": 120, "atk": 10, "def": 8, "mag": 18, "intel": 18, "sor": 12, "crit": 7.0, "speed": 155.0},
	"Invocação e Controle": {"hp": 100, "sp": 70, "mp": 120, "atk": 10, "def": 7, "mag": 19, "intel": 19, "sor": 14, "crit": 8.0, "speed": 160.0},
	"Especiais e Híbridas": {"hp": 125, "sp": 90, "mp": 90, "atk": 18, "def": 10, "mag": 14, "intel": 14, "sor": 14, "crit": 10.0, "speed": 178.0},
}

## Crescimento por nível.
const GROWTH := {"hp": 14, "sp": 5, "mp": 5, "atk": 2, "def": 1, "mag": 2, "intel": 2, "sor": 1, "crit": 0.5, "speed": 1.0}

var characters: Array = []
var by_id: Dictionary = {}
var _loaded := false
var _profile_card_cache: Dictionary = {}


func _ready() -> void:
	load_data()


func load_data() -> void:
	_loaded = true
	characters.clear()
	by_id.clear()
	_profile_card_cache.clear()
	if not FileAccess.file_exists(CHARACTERS_PATH):
		push_error("Arquivo não encontrado: " + CHARACTERS_PATH)
		return
	var f := FileAccess.open(CHARACTERS_PATH, FileAccess.READ)
	if f == null:
		push_error("Não foi possível abrir " + CHARACTERS_PATH)
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_ARRAY:
		push_error("characters.json inválido")
		return
	characters = parsed
	for c in characters:
		by_id[int(c["id"])] = c


func ensure_loaded() -> void:
	if not _loaded or characters.is_empty() and FileAccess.file_exists(CHARACTERS_PATH):
		load_data()


func get_character(id: int) -> Dictionary:
	ensure_loaded()
	return by_id.get(id, {})


func all_characters() -> Array:
	ensure_loaded()
	return characters


func base_stats_for(char_data: Dictionary) -> Dictionary:
	var cat := str(char_data.get("categoria", "Combate Físico"))
	var src: Dictionary = BASE_STATS.get(cat, BASE_STATS["Combate Físico"])
	var s: Dictionary = src.duplicate()
	s["level"] = 1
	s["xp"] = 0
	s["gold"] = 0
	return s


func stats_for_level(char_data: Dictionary, level: int) -> Dictionary:
	var s := base_stats_for(char_data)
	var lv := maxi(1, level) - 1
	for k in ["hp", "sp", "mp", "atk", "def", "mag", "intel", "sor", "speed"]:
		s[k] = int(s[k]) + int(GROWTH[k]) * lv
	s["crit"] = float(s["crit"]) + float(GROWTH["crit"]) * lv
	s["level"] = maxi(1, level)
	return s


func skill_icon_path(char_id: int, slot: int) -> String:
	return "res://assets/icons/skills/%02d_%d.png" % [char_id, slot]


func skill_icon_texture(char_id: int, slot: int) -> Texture2D:
	var path := skill_icon_path(char_id, slot)
	if ResourceLoader.exists(path):
		return load(path)
	return null


func profile_card_path(char_id: int) -> String:
	var c := get_character(char_id)
	return str(c.get("profile_card", "")) if not c.is_empty() else ""


func profile_card_texture(char_id: int) -> Texture2D:
	## Carrega o card de perfil uma vez por personagem e reutiliza do cache.
	if _profile_card_cache.has(char_id):
		return _profile_card_cache[char_id]
	var path := profile_card_path(char_id)
	var tex: Texture2D = load(path) if path != "" and ResourceLoader.exists(path) else null
	_profile_card_cache[char_id] = tex
	return tex
