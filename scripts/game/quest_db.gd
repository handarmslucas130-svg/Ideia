extends RefCounted
## Banco de missões: principais, secundárias, exploração, caça, coleta, escolta,
## masmorra, personagem, diárias e semanais. Dados puros (use por preload).
##
## event: kill | kill_char | kill_region | collect | explore | shrine | chest |
##        dungeon | boss | cave | ruin | temple | escort | craft | equip
## filter: valor comparado com o filtro do evento (int/string; null = qualquer)
## repeat: segundos de recarga para missões repetíveis (0 = única)

const DAILY_SECONDS := 86400
const WEEKLY_SECONDS := 604800

const QUESTS := [
	{
		"id": "main_forest", "type": "main", "event": "explore", "filter": 1, "target": 1, "requires": "",
		"title": {"pt": "O Chamado da Floresta", "en": "The Forest Calls"},
		"desc": {"pt": "Atravesse o portal sul da praça e entre na Floresta Sombria.", "en": "Cross the southern plaza portal and enter the Dark Forest."},
		"reward": {"gold": 80, "xp": 120, "items": {"herb1": 2}},
	},
	{
		"id": "main_plains", "type": "main", "event": "explore", "filter": 2, "target": 1, "requires": "main_forest",
		"title": {"pt": "Planícies Abertas", "en": "Open Plains"},
		"desc": {"pt": "Chegue às Planícies de Aethelgard pelo portal leste.", "en": "Reach the Plains of Aethelgard through the eastern portal."},
		"reward": {"gold": 120, "xp": 180, "items": {"elixir": 1}},
	},
	{
		"id": "main_mountains", "type": "main", "event": "explore", "filter": 3, "target": 1, "requires": "main_plains",
		"title": {"pt": "O Coração de Ferro", "en": "The Iron Heart"},
		"desc": {"pt": "Explore as Montanhas de Ferro, ao sul do mapa.", "en": "Explore the Iron Mountains in the south."},
		"reward": {"gold": 180, "xp": 260, "items": {"iron_ore": 3}},
	},
	{
		"id": "side_temples", "type": "side", "event": "temple", "filter": null, "target": 2, "requires": "",
		"title": {"pt": "Luz dos Templos", "en": "Light of the Temples"},
		"desc": {"pt": "Ative 2 templos nas regiões para liberar viagens rápidas.", "en": "Activate 2 regional temples to unlock fast travel."},
		"reward": {"gold": 150, "xp": 220, "items": {"elixir": 1}},
	},
	{
		"id": "side_shrines", "type": "side", "event": "shrine", "filter": null, "target": 3, "requires": "",
		"title": {"pt": "Os Três Santuários", "en": "The Three Shrines"},
		"desc": {"pt": "Descubra os 3 santuários do Pátio do Castelo.", "en": "Discover the 3 shrines of the Castle Courtyard."},
		"reward": {"gold": 150, "xp": 200, "items": {"herb_charm": 1}},
	},
	{
		"id": "explore_caves", "type": "exploration", "event": "cave", "filter": null, "target": 2, "requires": "",
		"title": {"pt": "Ecos das Cavernas", "en": "Cave Echoes"},
		"desc": {"pt": "Entre em 2 cavernas e enfrente seus guardiões.", "en": "Enter 2 caves and face their guardians."},
		"reward": {"gold": 120, "xp": 170, "items": {"stone": 2}},
	},
	{
		"id": "explore_ruins", "type": "exploration", "event": "ruin", "filter": null, "target": 1, "requires": "",
		"title": {"pt": "Ruínas Esquecidas", "en": "Forgotten Ruins"},
		"desc": {"pt": "Saqueie 1 ruína antiga em qualquer região.", "en": "Loot 1 ancient ruin in any region."},
		"reward": {"gold": 100, "xp": 150, "items": {"herb3": 2}},
	},
	{
		"id": "hunt_forest", "type": "hunt", "event": "kill_region", "filter": 1, "target": 6, "requires": "",
		"title": {"pt": "Caça na Floresta", "en": "Forest Hunt"},
		"desc": {"pt": "Derrote 6 inimigos na Floresta Sombria.", "en": "Defeat 6 enemies in the Dark Forest."},
		"reward": {"gold": 90, "xp": 130, "items": {"wood": 2}},
	},
	{
		"id": "hunt_swamp", "type": "hunt", "event": "kill_region", "filter": 6, "target": 8, "requires": "",
		"title": {"pt": "Caça no Pântano", "en": "Swamp Hunt"},
		"desc": {"pt": "Derrote 8 inimigos no Pântano da Veneno.", "en": "Defeat 8 enemies in the Venom Swamp."},
		"reward": {"gold": 160, "xp": 230, "items": {"herb5": 2}},
	},
	{
		"id": "collect_herbs", "type": "collect", "event": "collect", "filter": "herb1", "target": 3, "requires": "",
		"title": {"pt": "Colheita de Ervas", "en": "Herb Harvest"},
		"desc": {"pt": "Colete 3 Ervas Curativas nas regiões.", "en": "Gather 3 Healing Herbs in the regions."},
		"reward": {"gold": 70, "xp": 90, "items": {"elixir": 1}},
	},
	{
		"id": "collect_ores", "type": "collect", "event": "collect", "filter": "iron_ore", "target": 3, "requires": "",
		"title": {"pt": "Ferro Bruto", "en": "Raw Iron"},
		"desc": {"pt": "Colete 3 Minérios de Ferro nas Montanhas.", "en": "Gather 3 Iron Ores in the Mountains."},
		"reward": {"gold": 110, "xp": 140, "items": {"stone": 1}},
	},
	{
		"id": "escort_merchant", "type": "escort", "event": "escort", "filter": null, "target": 1, "requires": "main_forest",
		"title": {"pt": "Escolta do Viajante", "en": "Traveler Escort"},
		"desc": {"pt": "Encontre o viajante perdido em uma região e leve-o até o portal.", "en": "Find the lost traveler in a region and lead them to the portal."},
		"reward": {"gold": 140, "xp": 190, "items": {"swift_boots": 1}},
	},
	{
		"id": "dungeon_first", "type": "dungeon", "event": "dungeon", "filter": null, "target": 1, "requires": "",
		"title": {"pt": "Primeira Masmorra", "en": "First Dungeon"},
		"desc": {"pt": "Conclua 1 masmorra pelo Portal das Dungeons.", "en": "Clear 1 dungeon through the Dungeon Portal."},
		"reward": {"gold": 160, "xp": 260, "items": {"elixir": 1, "herb1": 2}},
	},
	{
		"id": "dungeon_three", "type": "dungeon", "event": "dungeon", "filter": null, "target": 3, "requires": "dungeon_first",
		"title": {"pt": "Mestre das Masmorras", "en": "Dungeon Master"},
		"desc": {"pt": "Conclua 3 masmorras.", "en": "Clear 3 dungeons."},
		"reward": {"gold": 260, "xp": 420, "items": {"steel_blade": 1}},
	},
	{
		"id": "char_knight", "type": "character", "event": "kill_char", "filter": 1, "target": 8, "requires": "",
		"title": {"pt": "Jornada do Cavaleiro", "en": "Knight's Journey"},
		"desc": {"pt": "Com o herói 1 ativo, derrote 8 inimigos.", "en": "With hero 1 active, defeat 8 enemies."},
		"reward": {"gold": 100, "xp": 160, "items": {"iron_sword": 1}},
	},
	{
		"id": "daily_hunt", "type": "daily", "event": "kill", "filter": null, "target": 5, "requires": "", "repeat": DAILY_SECONDS,
		"title": {"pt": "Caça Diária", "en": "Daily Hunt"},
		"desc": {"pt": "Derrote 5 inimigos. Volta a ficar disponível a cada 24 horas.", "en": "Defeat 5 enemies. Available again every 24 hours."},
		"reward": {"gold": 90, "xp": 110, "items": {"herb1": 1}},
	},
	{
		"id": "weekly_dungeon", "type": "weekly", "event": "dungeon", "filter": null, "target": 2, "requires": "", "repeat": WEEKLY_SECONDS,
		"title": {"pt": "Desafio Semanal", "en": "Weekly Challenge"},
		"desc": {"pt": "Conclua 2 masmorras. Volta a ficar disponível a cada 7 dias.", "en": "Clear 2 dungeons. Available again every 7 days."},
		"reward": {"gold": 320, "xp": 520, "items": {"evolve_stone": 1}},
	},
]

const ORDER := ["main_forest", "main_plains", "main_mountains", "side_temples", "side_shrines", "explore_caves", "explore_ruins", "hunt_forest", "hunt_swamp", "collect_herbs", "collect_ores", "escort_merchant", "dungeon_first", "dungeon_three", "char_knight", "daily_hunt", "weekly_dungeon"]

const TYPE_KEYS := {
	"main": "quest_type_main",
	"side": "quest_type_side",
	"exploration": "quest_type_exploration",
	"hunt": "quest_type_hunt",
	"collect": "quest_type_collect",
	"escort": "quest_type_escort",
	"dungeon": "quest_type_dungeon",
	"character": "quest_type_character",
	"daily": "quest_type_daily",
	"weekly": "quest_type_weekly",
}


static func has_quest(id: String) -> bool:
	for q in QUESTS:
		if str(q["id"]) == id:
			return true
	return false


static func get_quest(id: String) -> Dictionary:
	for q in QUESTS:
		if str(q["id"]) == id:
			return q
	return {}


static func title(id: String, lang: String = "pt") -> String:
	var q := get_quest(id)
	if q.is_empty():
		return id
	var t: Dictionary = q.get("title", {})
	return str(t.get(lang, t.get("pt", id)))


static func describe(id: String, lang: String = "pt") -> String:
	var q := get_quest(id)
	if q.is_empty():
		return ""
	var d: Dictionary = q.get("desc", {})
	return str(d.get(lang, d.get("pt", "")))


static func repeat_seconds(id: String) -> int:
	return int(get_quest(id).get("repeat", 0))


static func type_key(id: String) -> String:
	return str(TYPE_KEYS.get(str(get_quest(id).get("type", "side")), "quest_type_side"))
