extends Node
## Salva e carrega progresso, configurações, conquistas e recordes.

const SAVE_PATH := "user://save.json"
const SETTINGS_PATH := "user://settings.cfg"
const RECORDS_PATH := "user://records.json"

var settings := {
	"music": 0.7,
	"sfx": 0.8,
	"lang": "pt",
	"shake": true,
	"damage_numbers": true,
	"seen_tutorial": false,
	"bindings": {},
}
var records := {"best_time": 0.0, "best_level": 1, "victories": 0}
var achievements: Dictionary = {}


func _ready() -> void:
	load_settings()
	load_records()


# ---------------------------------------------------------------- settings
func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		for k in settings.keys():
			settings[k] = cfg.get_value("settings", k, settings[k])
	if not settings.has("bindings") or typeof(settings["bindings"]) != TYPE_DICTIONARY:
		settings["bindings"] = {}
	Loc.set_lang(str(settings.get("lang", "pt")))
	if has_node("/root/GameInput"):
		GameInput.apply_bindings(settings["bindings"])
	if has_node("/root/AudioManager"):
		AudioManager.set_music_volume(float(settings["music"]))
		AudioManager.set_sfx_volume(float(settings["sfx"]))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in settings.keys():
		cfg.set_value("settings", k, settings[k])
	cfg.save(SETTINGS_PATH)


# ---------------------------------------------------------------- run save
func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game(state: Dictionary) -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("Não foi possível salvar o jogo")
		return
	f.store_string(JSON.stringify(state))
	f.close()


func load_game() -> Dictionary:
	if not has_save():
		return {}
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


# ---------------------------------------------------------------- records
func save_records() -> void:
	var f := FileAccess.open(RECORDS_PATH, FileAccess.WRITE)
	if f == null:
		return
	var out := {"records": records, "achievements": achievements}
	f.store_string(JSON.stringify(out))
	f.close()


func load_records() -> void:
	if FileAccess.file_exists(RECORDS_PATH):
		var f := FileAccess.open(RECORDS_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				if parsed.has("records") and typeof(parsed["records"]) == TYPE_DICTIONARY:
					for k in records.keys():
						if parsed["records"].has(k):
							records[k] = parsed["records"][k]
				if parsed.has("achievements") and typeof(parsed["achievements"]) == TYPE_DICTIONARY:
					achievements = parsed["achievements"]
				# formato antigo (chaves diretas de recordes)
				for k in records.keys():
					if parsed.has(k):
						records[k] = parsed[k]


func register_victory(time_seconds: float, level: int) -> void:
	records["victories"] = int(records.get("victories", 0)) + 1
	records["best_level"] = maxi(int(records.get("best_level", 1)), level)
	var best := float(records.get("best_time", 0.0))
	if best <= 0.0 or time_seconds < best:
		records["best_time"] = time_seconds
	save_records()


func register_level(level: int) -> void:
	if level > int(records.get("best_level", 1)):
		records["best_level"] = level
		save_records()


# ---------------------------------------------------------------- achievements
func unlock(id: String) -> bool:
	if achievements.get(id, false):
		return false
	achievements[id] = true
	save_records()
	return true


func is_unlocked(id: String) -> bool:
	return bool(achievements.get(id, false))
